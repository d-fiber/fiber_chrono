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

import 'dart:async';

/// Tells the reads that a table changed, once per burst of writes.
final class ChangeFeed {
  final StreamController<void> _changes = StreamController<void>.broadcast(sync: true);
  bool _isScheduled = false;

  /// An event after each burst of writes, until [close].
  Stream<void> get changes => _changes.stream;

  /// Whether the feed was closed.
  bool get isClosed => _changes.isClosed;

  /// Records a write, and tells the reads in a microtask.
  void changed() {
    if (_isScheduled || _changes.isClosed || !_changes.hasListener) return;
    _isScheduled = true;
    scheduleMicrotask(() {
      _isScheduled = false;
      if (!_changes.isClosed) _changes.add(null);
    });
  }

  /// Ends the stream of [changes].
  Future<void> close() => _changes.close();
}
