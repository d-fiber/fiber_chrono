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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// How long the calls of one member took, over the calls a selection
/// keeps.
///
/// ```dart
/// for (final timing in Chrono.instance.all.timings.value) {
///   print('${timing.service}.${timing.method}: p95 ${timing.p95.inMilliseconds} ms');
/// }
/// ```
@immutable
final class MethodTiming with Parity {
  /// The contract, or the scope of a manual measure.
  final String service;

  /// The method, or the name of a manual measure.
  final String method;

  /// How many calls were kept.
  final int calls;

  /// How many of them threw.
  final int failures;

  /// The time half of the calls stayed under.
  final Duration p50;

  /// The time 95 calls in 100 stayed under.
  final Duration p95;

  /// The time 99 calls in 100 stayed under.
  final Duration p99;

  /// The longest call.
  final Duration max;

  /// The time of every call added up.
  final Duration total;

  /// The timings of [calls] calls of [service].[method].
  const MethodTiming({
    required this.service,
    required this.method,
    required this.calls,
    required this.failures,
    required this.p50,
    required this.p95,
    required this.p99,
    required this.max,
    required this.total,
  });

  /// The share of the calls that threw, from 0 to 1.
  double get failureRate => calls == 0 ? 0 : failures / calls;

  /// The mean time of a call.
  Duration get mean => calls == 0 ? Duration.zero : total ~/ calls;

  @override
  void props(ParityProps props) => props
    ..value(name: 'service', value: service)
    ..value(name: 'method', value: method)
    ..value(name: 'calls', value: calls)
    ..value(name: 'failures', value: failures)
    ..value(name: 'p50', value: p50)
    ..value(name: 'p95', value: p95)
    ..value(name: 'p99', value: p99)
    ..value(name: 'max', value: max)
    ..value(name: 'total', value: total);
}
