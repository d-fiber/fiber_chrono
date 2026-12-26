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

/// How the timings of the service calls are kept.
///
/// ```dart
/// const ChronoOptions(keepFor: Duration(days: 7), maxCalls: 5000);
/// ```
@immutable
final class ChronoOptions with Parity {
  /// The longest time a call is kept: 30 days. A longer [keepFor] keeps
  /// the calls 30 days, and the start writes a warning to the logs.
  static const Duration maxKeepFor = Duration(days: 30);

  /// Whether the calls are timed.
  final bool isEnabled;

  /// How long a call is kept, at most [maxKeepFor].
  final Duration keepFor;

  /// How many calls are kept at most, the oldest deleted first.
  final int maxCalls;

  /// A sync call longer than this writes a warning to the logs: one frame.
  final Duration slowSync;

  /// A future call longer than this writes a warning to the logs.
  final Duration slowAsync;

  /// The options of the timings, each with its default.
  const ChronoOptions({
    this.isEnabled = true,
    this.keepFor = maxKeepFor,
    this.maxCalls = 20000,
    this.slowSync = const Duration(milliseconds: 16),
    this.slowAsync = const Duration(seconds: 2),
  });

  /// [keepFor], at most [maxKeepFor].
  Duration get effectiveKeepFor => keepFor > maxKeepFor ? maxKeepFor : keepFor;

  @override
  void props(ParityProps props) => props
    ..value(name: 'isEnabled', value: isEnabled)
    ..value(name: 'keepFor', value: keepFor)
    ..value(name: 'maxCalls', value: maxCalls)
    ..value(name: 'slowSync', value: slowSync)
    ..value(name: 'slowAsync', value: slowAsync);
}
