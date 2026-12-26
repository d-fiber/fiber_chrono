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
import 'package:fiber_chrono/src/model/method_timing.dart';
import 'package:fiber_chrono/src/model/service_call.dart';
import 'package:fiber_chrono/src/query/call_order.dart';
import 'package:fiber_chrono/src/query/call_query.dart';
import 'package:fiber_chrono/src/store/call_filter.dart';
import 'package:fiber_chrono/src/store/table/call_row_call.dart';
import 'package:meta/meta.dart';

/// The calls a [CallQuery] selects in the table `chrono_calls`, given by
/// `ChronoStore.where`: nothing is read until one of its operations is
/// called.
///
/// [get] keeps the order and the limit of the query; [count], [timings]
/// and [delete] read its filters only.
///
/// ```dart
/// final failed = store.where(const CallQuery(isFailed: true));
/// final calls = failed.get();
/// final total = failed.count();
/// failed.delete();
/// ```
@internal
final class StoredCallSelection {
  final ChronoTables _tables;
  final ChangeFeed _feed;
  final CallQuery _query;

  /// The calls of `tables` that `query` selects, whose deletions are told
  /// to `feed`.
  const StoredCallSelection({required this._tables, required this._feed, required this._query});

  /// The calls, in the order of the query and up to its limit.
  List<ServiceCall> get() {
    final filtered = _tables.calls.where(callFilter(_query));
    final ordered = switch (_query.order) {
      CallOrder.latestFirst =>
        filtered.order(column: (o) => o.startedAt, isDescending: true).order(column: (o) => o.id, isDescending: true),
      CallOrder.oldestFirst => filtered.order(column: (o) => o.startedAt).order(column: (o) => o.id),
      CallOrder.slowestFirst =>
        filtered.order(column: (o) => o.duration, isDescending: true).order(column: (o) => o.id, isDescending: true),
    };
    final limit = _query.limit;
    return (limit == null ? ordered : ordered.limit(limit)).get().map((row) => row.call).toList();
  }

  /// How many calls are selected, whatever the limit.
  int count() => _tables.calls.where(callFilter(_query)).count();

  /// The timings of each member over the selected calls, whatever the
  /// order and the limit, the slowest p95 first.
  List<MethodTiming> timings() {
    final rows = _tables.calls
        .where(callFilter(_query))
        .select3(first: (o) => o.service, second: (o) => o.method, third: (o) => o.duration)
        .get();
    final failed = _tables.calls
        .where((o) => callFilter(_query)(o)..errorType.isNotNull())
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

  /// Deletes the selected calls, whatever the order and the limit, and
  /// answers how many it deleted.
  int delete() {
    final deleted = _tables.calls.where(callFilter(_query)).delete().orThrow();
    if (deleted > 0) _feed.changed();
    return deleted;
  }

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
