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

import 'package:fiber_chrono/src/context/device_snapshot.dart';
import 'package:fiber_chrono/src/recorder/call_origin.dart';
import 'package:fiber_chrono/src/recorder/chrono_member.dart';
import 'package:meta/meta.dart';

/// A call timed and not yet written, as the hot path leaves it.
@immutable
final class PendingCall {
  /// The member called.
  final ChronoMember member;

  /// The run it belongs to.
  final int run;

  /// Its number in [run].
  final int sequence;

  /// The [sequence] of its caller, `null` for a root.
  final int? parent;

  /// The [sequence] of the root of its tree.
  final int root;

  /// When it started, in microseconds since the epoch.
  final int startedAtMicros;

  /// How long it took, in microseconds.
  final int durationMicros;

  /// Where its tree started.
  final CallOrigin origin;

  /// The job its tree runs in.
  final String? job;

  /// The runtime type of what it threw, `null` when it returned.
  final String? errorType;

  /// Whether the call answered a future, timed until it completed.
  final bool isAsync;

  /// The device as it was when the call started.
  final DeviceSnapshot context;

  /// The call [sequence] of [run], to [member].
  const PendingCall({
    required this.member,
    required this.run,
    required this.sequence,
    required this.parent,
    required this.root,
    required this.startedAtMicros,
    required this.durationMicros,
    required this.origin,
    required this.job,
    required this.errorType,
    required this.isAsync,
    required this.context,
  });

  /// Whether it threw.
  bool get isFailed => errorType != null;
}
