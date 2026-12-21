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

import 'package:fiber_chrono/src/recorder/chrono_member.dart';
import 'package:meta/meta.dart';

/// The timed call an error went out of first, so that a crash can name the
/// call it escaped from.
@immutable
final class FailedCall {
  /// The run of the call.
  final int run;

  /// The number of the call in [run].
  final int sequence;

  /// The member called.
  final ChronoMember member;

  /// The call [sequence] of [run], to [member].
  const FailedCall({required this.run, required this.sequence, required this.member});

  static final Expando<FailedCall> _ofError = Expando('the timed call an error went out of');

  /// The call [error] went out of first, `null` when it went out of no
  /// timed call.
  static FailedCall? of(Object error) => _isTaggable(error) ? _ofError[error] : null;

  /// Marks [error] as gone out of [call], unless it already went out of an
  /// inner one.
  static void tag({required Object error, required FailedCall call}) {
    if (!_isTaggable(error) || _ofError[error] != null) return;
    _ofError[error] = call;
  }

  /// Whether an `Expando` accepts [error]: not a number, a string, a
  /// boolean or a record.
  static bool _isTaggable(Object error) => error is! num && error is! String && error is! bool && error is! Record;
}
