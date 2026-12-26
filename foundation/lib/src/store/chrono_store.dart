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
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/query/call_query.dart';
import 'package:fiber_chrono/src/recorder/pending_call.dart';
import 'package:fiber_chrono/src/store/stored_call_at_key.dart';
import 'package:fiber_chrono/src/store/stored_call_selection.dart';

/// The table of the timed calls, `chrono_calls`: what is written to it, how
/// it is read, and what tells the reads it changed.
///
/// ```dart
/// final store = ChronoStore(tables);
/// store.insert(calls);
/// final slowest = store.where(const CallQuery(order: CallOrder.slowestFirst, limit: 10)).get();
/// final call = store.key(id).get();
/// await store.dispose();
/// ```
final class ChronoStore {
  /// How many calls one transaction writes at most, so that a long write
  /// never holds a frame.
  static const int writeChunk = 256;
  final ChronoTables _tables;

  /// What tells the reads of each write.
  final ChangeFeed feed = ChangeFeed();

  /// The store of [_tables], initialized.
  ChronoStore(this._tables);

  /// The calls [query] selects.
  ///
  /// Throws a `ChronoException` of code `invalidQuery` when an operation
  /// runs a query that cannot run.
  StoredCallSelection where(CallQuery query) => StoredCallSelection(tables: _tables, feed: feed, query: query);

  /// The call [id].
  StoredCallAtKey key(ServiceCallId id) => StoredCallAtKey(tables: _tables, id: id);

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

  /// Releases the table and ends the reads that follow it.
  Future<void> dispose() async {
    await feed.close();
    await _tables.dispose();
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
}
