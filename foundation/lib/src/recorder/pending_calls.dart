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

import 'package:fiber_chrono/src/recorder/pending_call.dart';

/// The calls timed since the last write, at most [capacity] of them.
///
/// A call that does not fit is counted, by [takeDropped], rather than kept, so
/// that a burst of calls cannot grow the memory of the app.
final class PendingCalls {
  /// How many calls it keeps at most.
  final int capacity;

  List<PendingCall> _calls = [];

  /// How many calls did not fit since the last `takeDropped`.
  int _dropped = 0;

  /// An empty buffer of [capacity] calls.
  PendingCalls(this.capacity);

  /// How many calls wait to be written.
  int get length => _calls.length;

  /// Keeps [call], and answers whether it fit.
  bool add(PendingCall call) {
    if (_calls.length >= capacity) {
      _dropped++;
      return false;
    }
    _calls.add(call);
    return true;
  }

  /// Every call kept, the oldest first, and empties the buffer.
  List<PendingCall> take() {
    final calls = _calls;
    _calls = [];
    return calls;
  }

  /// How many calls did not fit since the last call, and starts counting
  /// again.
  int takeDropped() {
    final dropped = _dropped;
    _dropped = 0;
    return dropped;
  }
}
