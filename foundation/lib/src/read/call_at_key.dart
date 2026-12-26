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
import 'package:fiber_chrono/src/model/call_tree.dart';
import 'package:fiber_chrono/src/model/service_call.dart';
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/read/chrono_observable.dart';

/// The timed call of one id, such as `Chrono.instance.key(id)`: the call
/// itself, `null` when it is not kept, and the [tree] of the calls it made.
///
/// ```dart
/// final call = Chrono.instance.key(failure.call).value;
/// final tree = Chrono.instance.key(failure.call).tree.value;
/// ```
///
/// Its failures are a [ChronoException], as for every [ChronoObservable].
final class CallAtKey extends ChronoObservable<ServiceCall?> {
  /// The id of the call.
  final ServiceCallId id;

  /// The call [id].
  CallAtKey(this.id) : super(read: (store) => store.key(id).get());

  /// The call with every call it made, nested, `null` when it is not kept.
  ChronoObservable<CallTree?> get tree => ChronoObservable(read: (store) => store.key(id).tree());
}
