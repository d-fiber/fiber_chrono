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
import 'package:fiber_chrono/src/model/call_tree.dart';
import 'package:fiber_chrono/src/model/service_call.dart';
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/store/table/call_row.dart';
import 'package:fiber_chrono/src/store/table/call_row_call.dart';
import 'package:meta/meta.dart';

/// The call of one id in the table `chrono_calls`, given by
/// `ChronoStore.key`: nothing is read until [get] or [tree] is called.
///
/// ```dart
/// final call = store.key(id).get();
/// final tree = store.key(id).tree();
/// ```
@internal
final class StoredCallAtKey {
  final ChronoTables _tables;
  final ServiceCallId _id;

  /// The call `id` of `tables`.
  const StoredCallAtKey({required this._tables, required this._id});

  /// The call, `null` when none is kept.
  ServiceCall? get() => _row()?.call;

  /// The call with every call it made, nested, `null` when it is not kept.
  CallTree? tree() {
    final top = _row();
    if (top == null) return null;
    final rows = _tables.calls
        .where(
          (o) => o.run.eq(_id.run)
            ..root.eq(top.root)
            ..sequence.gte(top.sequence),
        )
        .order(column: (o) => o.sequence)
        .get();
    final children = <int, List<CallRow>>{};
    for (final row in rows) {
      if (row.parent case final parent?) (children[parent] ??= []).add(row);
    }
    CallTree build(CallRow row) =>
        CallTree(call: row.call, children: (children[row.sequence] ?? const <CallRow>[]).map(build).toList());
    return build(top);
  }

  CallRow? _row() => _tables.calls.where((o) => o.run.eq(_id.run)..sequence.eq(_id.sequence)).first();
}
