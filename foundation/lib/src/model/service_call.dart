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
import 'package:fiber_chrono/src/model/service_call_id.dart';
import 'package:fiber_chrono/src/recorder/call_origin.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// One timed call: which member, when, how long, how it ended, and the
/// device at that moment.
///
/// ```dart
/// final call = Chrono.instance.slowest(1).value.single;
/// print('${call.service}.${call.method}: ${call.duration.inMilliseconds} ms');
/// ```
@immutable
final class ServiceCall with Parity {
  /// Which call it is.
  final ServiceCallId id;

  /// The call it was made from, `null` for the first call of a tree.
  final ServiceCallId? parent;

  /// The contract, such as `CartService`, or the scope of a manual measure.
  final String service;

  /// The method, such as `checkout`, or the name of a manual measure.
  final String method;

  /// When it started.
  final DateTime startedAt;

  /// How long it took: until it returned, or until its future completed.
  final Duration duration;

  /// The runtime type of what it threw, `null` when it returned. The
  /// message of the error is never kept, as it may hold personal data.
  final String? errorType;

  /// Where its tree started.
  final CallOrigin origin;

  /// The job its tree ran in, when [origin] is a job.
  final String? job;

  /// The device when it started.
  final DeviceSnapshot context;

  /// The call [id] to [service].[method].
  const ServiceCall({
    required this.id,
    required this.service,
    required this.method,
    required this.startedAt,
    required this.duration,
    required this.origin,
    required this.context,
    this.parent,
    this.errorType,
    this.job,
  });

  /// Whether it threw.
  bool get isFailed => errorType != null;

  @override
  void props(ParityProps props) => props
    ..value(name: 'id', value: id)
    ..value(name: 'parent', value: parent)
    ..value(name: 'service', value: service)
    ..value(name: 'method', value: method)
    ..value(name: 'startedAt', value: startedAt)
    ..value(name: 'duration', value: duration)
    ..value(name: 'errorType', value: errorType)
    ..value(name: 'origin', value: origin)
    ..value(name: 'job', value: job)
    ..value(name: 'context', value: context);
}
