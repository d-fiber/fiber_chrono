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

import 'package:collection/collection.dart';
import 'package:fiber_chrono/src/errors/chrono_exception.dart';
import 'package:fiber_chrono/src/model/call_tree.dart';
import 'package:fiber_chrono/src/model/method_timing.dart';
import 'package:fiber_chrono/src/model/service_call.dart';
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/query/call_query.dart';
import 'package:fiber_chrono/src/read/chrono_observable.dart';
import 'package:fiber_chrono/src/store/call_filter.dart';
import 'package:fiber_chrono/src/store/chrono_slot.dart';

/// The timed calls of one query, such as `Chrono.instance.before(cutoff)`:
/// a read of the calls themselves, of their [count] and of their
/// [timings], and their [delete].
///
/// ```dart
/// final lastDay = Chrono.instance.after(DateTime.now().subtract(const Duration(days: 1)));
/// final calls = lastDay.value;
/// lastDay.timings.stream.listen(showTimings);
/// Chrono.instance.before(DateTime.now().subtract(const Duration(days: 2))).delete();
/// ```
///
/// [value] gives the calls in the order of the query and up to its limit;
/// [count], [timings] and [delete] read its filters only.
final class CallSelection extends ChronoObservable<List<ServiceCall>> {
  /// The query of the selection.
  final CallQuery query;

  /// The calls [query] selects.
  CallSelection(this.query)
    : super(read: (store) => store.select(query), same: const ListEquality<ServiceCall>().equals);

  /// The call [id], `null` when it is not kept.
  static ChronoObservable<ServiceCall?> byId(ServiceCallId id) => ChronoObservable(read: (store) => store.byId(id));

  /// The call [id] with every call it made, nested, `null` when it is not
  /// kept.
  static ChronoObservable<CallTree?> tree(ServiceCallId id) => ChronoObservable(read: (store) => store.tree(id));

  /// How many calls match, whatever the limit.
  ChronoObservable<int> get count => ChronoObservable(read: (store) => store.count(query));

  /// How long the calls of each member that match took, the slowest p95
  /// first, whatever the order and the limit.
  ChronoObservable<List<MethodTiming>> get timings =>
      ChronoObservable(read: (store) => store.timings(query), same: const ListEquality<MethodTiming>().equals);

  /// Deletes the calls that match, whatever the order and the limit, and
  /// answers how many it deleted.
  ///
  /// Throws a [ChronoException] of code `notInitialized` when the timings
  /// are stopped, `invalidQuery` when [query] cannot run, and `unavailable`
  /// when the table cannot be written.
  int delete() {
    checkCallQuery(query);
    return chronoSlot.read<int>((store) => store.delete(query));
  }
}
