// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_chrono/gen/database/tables.g.dart';
import 'package:fiber_chrono/src/common/change_feed.dart';
import 'package:fiber_chrono/src/model/call_tree.dart';
import 'package:fiber_chrono/src/model/method_timing.dart';
import 'package:fiber_chrono/src/model/service_call.dart';
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/query/call_order.dart';
import 'package:fiber_chrono/src/query/call_query.dart';
import 'package:fiber_chrono/src/recorder/pending_call.dart';
import 'package:fiber_chrono/src/store/call_filter.dart';
import 'package:fiber_chrono/src/store/table/call_row.dart';

/// The table of the timed calls, `chrono_calls`: what is written to it, how
/// it is read, and what tells the reads it changed.
final class ChronoStore {
  /// How many calls one transaction writes at most, so that a long write
  /// never holds a frame.
  static const int writeChunk = 256;

  final ChronoTables _tables;

  /// What tells the reads of each write.
  final ChangeFeed feed = ChangeFeed();

  /// The store of [_tables].
  ChronoStore(this._tables);

  /// Writes [calls], at most [writeChunk] per transaction.
  void insert(List<PendingCall> calls) {
    if (calls.isEmpty) return;
    for (var start = 0; start < calls.length; start += writeChunk) {
      final end = start + writeChunk < calls.length ? start + writeChunk : calls.length;
      _tables.transaction(() {
        for (final call in calls.sublist(start, end)) {
          _tables.calls.insert(_draftOf(call)).orThrow();
        }
      });
    }
    feed.changed();
  }

  /// The calls [query] selects, in its order and up to its limit.
  List<ServiceCall> select(CallQuery query) {
    final filtered = _tables.calls.where(callFilter(query));
    final ordered = switch (query.order) {
      CallOrder.latestFirst =>
        filtered.order(column: (o) => o.startedAt, isDescending: true).order(column: (o) => o.id, isDescending: true),
      CallOrder.oldestFirst => filtered.order(column: (o) => o.startedAt).order(column: (o) => o.id),
      CallOrder.slowestFirst =>
        filtered.order(column: (o) => o.duration, isDescending: true).order(column: (o) => o.id, isDescending: true),
    };
    final limit = query.limit;
    return [for (final row in (limit == null ? ordered : ordered.limit(limit)).get()) _callOf(row)];
  }

  /// How many calls [query] selects, whatever its limit.
  int count(CallQuery query) => _tables.calls.where(callFilter(query)).count();

  /// The timings of each member over the calls [query] selects, whatever
  /// its order and limit, the slowest p95 first.
  List<MethodTiming> timings(CallQuery query) {
    final rows = _tables.calls
        .where(callFilter(query))
        .select3(first: (o) => o.service, second: (o) => o.method, third: (o) => o.duration)
        .get();
    final failed = _tables.calls
        .where((o) => callFilter(query)(o)..errorType.isNotNull())
        .select2(first: (o) => o.service, second: (o) => o.method)
        .get();
    final durations = <String, Map<String, List<Duration>>>{};
    for (final row in rows) {
      ((durations[row.first] ??= {})[row.second] ??= []).add(row.third);
    }
    final failures = <String, Map<String, int>>{};
    for (final row in failed) {
      final methods = failures[row.first] ??= {};
      methods[row.second] = (methods[row.second] ?? 0) + 1;
    }
    final timings = [
      for (final MapEntry(key: service, value: methods) in durations.entries)
        for (final MapEntry(key: method, value: values) in methods.entries)
          _timingOf(service: service, method: method, durations: values, failures: failures[service]?[method] ?? 0),
    ]..sort((a, b) => b.p95.compareTo(a.p95));
    return timings;
  }

  /// Deletes the calls [query] selects, whatever its order and limit, and
  /// answers how many it deleted.
  int delete(CallQuery query) {
    final deleted = _tables.calls.where(callFilter(query)).delete().orThrow();
    if (deleted > 0) feed.changed();
    return deleted;
  }

  /// The call [id], `null` when none is kept.
  ServiceCall? byId(ServiceCallId id) {
    final row = _tables.calls.where((o) => o.run.eq(id.run)..sequence.eq(id.sequence)).first();
    return row == null ? null : _callOf(row);
  }

  /// The call [id] with every call it made, nested, `null` when it is not
  /// kept.
  CallTree? tree(ServiceCallId id) {
    final top = _tables.calls.where((o) => o.run.eq(id.run)..sequence.eq(id.sequence)).first();
    if (top == null) return null;
    final rows = _tables.calls
        .where(
          (o) => o.run.eq(id.run)
            ..root.eq(top.root)
            ..sequence.gte(top.sequence),
        )
        .order(column: (o) => o.sequence)
        .get();
    final children = <int, List<CallRow>>{};
    for (final row in rows) {
      if (row.parent case final parent?) (children[parent] ??= []).add(row);
    }
    CallTree build(CallRow row) => CallTree(
      call: _callOf(row),
      children: [for (final child in children[row.sequence] ?? const <CallRow>[]) build(child)],
    );
    return build(top);
  }

  /// Deletes the calls that started before [before], then the oldest ones
  /// past the newest [max], and answers how many it deleted.
  int trim({required DateTime before, required int max}) {
    final deleted = _tables.calls.where((o) => o.startedAt.lt(before.toUtc())).delete().orThrow();
    if (deleted > 0) feed.changed();
    return deleted + cap(max);
  }

  /// Deletes the oldest calls past the newest [max], and answers how many
  /// it deleted.
  int cap(int max) {
    final last = _tables.calls.all
        .order(column: (o) => o.id, isDescending: true)
        .offset(max)
        .limit(1)
        .select((o) => o.id)
        .get()
        .firstOrNull;
    if (last == null) return 0;
    final deleted = _tables.calls.where((o) => o.id.lte(last)).delete().orThrow();
    if (deleted > 0) feed.changed();
    return deleted;
  }

  /// Closes the table and ends the reads that follow it.
  Future<void> close() async {
    await feed.close();
    _tables.close();
  }

  static CallRowDraft _draftOf(PendingCall call) => CallRowDraft(
    run: call.run,
    sequence: call.sequence,
    parent: call.parent,
    root: call.root,
    service: call.member.service,
    method: call.member.method,
    startedAt: DateTime.fromMicrosecondsSinceEpoch(call.startedAtMicros, isUtc: true),
    duration: Duration(microseconds: call.durationMicros),
    errorType: call.errorType,
    origin: call.origin,
    job: call.job,
    context: call.context,
  );

  static ServiceCall _callOf(CallRow row) => ServiceCall(
    id: ServiceCallId(run: row.run, sequence: row.sequence),
    parent: switch (row.parent) {
      final parent? => ServiceCallId(run: row.run, sequence: parent),
      null => null,
    },
    service: row.service,
    method: row.method,
    startedAt: row.startedAt,
    duration: row.duration,
    errorType: row.errorType,
    origin: row.origin,
    job: row.job,
    context: row.context,
  );

  static MethodTiming _timingOf({
    required String service,
    required String method,
    required List<Duration> durations,
    required int failures,
  }) {
    durations.sort();
    Duration at(double share) => durations[((durations.length - 1) * share).round()];
    return MethodTiming(
      service: service,
      method: method,
      calls: durations.length,
      failures: failures,
      p50: at(0.5),
      p95: at(0.95),
      p99: at(0.99),
      max: durations.last,
      total: durations.fold(Duration.zero, (sum, duration) => sum + duration),
    );
  }
}
