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
import 'package:fiber_database/fiber_database.dart';

/// One timed call, with the device as it was when it started.
@Table(
  name: 'calls',
  expiresAfter: Duration(days: 30),
  unique: [
    Index(['run', 'sequence']),
  ],
  indexes: [
    Index(['service', 'method', 'startedAt']),
  ],
)
final class CallRow {
  /// The id of the row, given when it was inserted.
  @PrimaryKey.rowId()
  final int id;

  /// The launch the call was made in: when it started, in microseconds
  /// since the epoch.
  final int run;

  /// The number of the call in its [run].
  final int sequence;

  /// The [sequence] of the call it was made from, `null` for a root.
  final int? parent;

  /// The [sequence] of the first call of its tree.
  final int root;

  /// The contract, or the scope of a manual measure.
  final String service;

  /// The method, or the name of a manual measure.
  final String method;

  /// When the call started.
  @Indexed()
  final DateTime startedAt;

  /// How long it took.
  @Indexed()
  final Duration duration;

  /// The runtime type of what it threw, `null` when it returned.
  final String? errorType;

  /// Where its tree started.
  final CallOrigin origin;

  /// The job its tree ran in.
  final String? job;

  /// The device when the call started.
  final DeviceSnapshot context;

  /// When the row was written, from which it expires after 30 days.
  @CreatedAt()
  final DateTime writtenAt;

  /// The row of the call [sequence] of [run].
  const CallRow({
    required this.id,
    required this.run,
    required this.sequence,
    required this.root,
    required this.service,
    required this.method,
    required this.startedAt,
    required this.duration,
    required this.origin,
    required this.context,
    required this.writtenAt,
    this.parent,
    this.errorType,
    this.job,
  });
}
