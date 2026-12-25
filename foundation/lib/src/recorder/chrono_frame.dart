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

/// A call being timed, the parent of the calls it makes while it runs.
final class ChronoFrame {
  /// The run the call started in.
  final int run;

  /// The number of the call in its run.
  final int sequence;

  /// The [sequence] of the call it was made from, `null` for a root.
  final int? parent;

  /// The [sequence] of the first call of its tree.
  final int root;

  /// Where its tree started.
  final CallOrigin origin;

  /// The job its tree runs in, when [origin] is [CallOrigin.job].
  final String? job;

  /// The device when the call started.
  final DeviceSnapshot context;

  /// Whether the call returned, after which no new call takes it as parent.
  bool isDone = false;

  /// The call [sequence], made from [parent], in the tree of [root].
  ChronoFrame({
    required this.run,
    required this.sequence,
    required this.parent,
    required this.root,
    required this.origin,
    required this.context,
    this.job,
  });
}
