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

import 'package:fiber_chrono/src/errors/chrono_exception.dart';
import 'package:fiber_chrono/src/store/chrono_slot.dart';
import 'package:fiber_chrono/src/store/chrono_store.dart';
import 'package:fiber_observable/fiber_observable.dart';

/// A value read from the timed calls, such as `Chrono.instance.latest(20)`,
/// that a screen can show and follow as calls are written or deleted.
///
/// `value` gives it now, and `stream` gives it and then each new value.
/// Its failures are a [ChronoException]: `value` throws it, `stream` adds it
/// as an error, and ends when the timings stop.
base class ChronoObservable<T> extends ComputedObservable<T> {
  /// The value [read] gives from the store, a new one given only when
  /// [same] (`==` by default) says it differs.
  ChronoObservable({required T Function(ChronoStore store) read, ObservableEquality<T>? same})
    : super(read: () => chronoSlot.read(read), changes: _changes, same: same);

  static Stream<void> _changes() {
    final store = chronoSlot.store;
    if (store == null || store.feed.isClosed) return const Stream<void>.empty();
    return store.feed.changes;
  }
}
