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

import 'package:fiber_chrono/src/context/snapshot_reachability.dart';
import 'package:fiber_chrono/src/query/call_order.dart';
import 'package:fiber_chrono/src/recorder/call_origin.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// Which timed calls a selection of `Chrono` gives, and in which order.
///
/// Every filter left out matches every call, and the filters given all have
/// to match. A list given empty matches no call.
///
/// ```dart
/// final slowOffline = Chrono.instance.where(
///   CallQuery(
///     from: DateTime.now().subtract(const Duration(days: 1)),
///     services: const ['CartService'],
///     reachabilities: const [SnapshotReachability.offline],
///     minDuration: const Duration(seconds: 1),
///     order: CallOrder.slowestFirst,
///     limit: 20,
///   ),
/// );
/// ```
///
/// A time names an instant: a local [DateTime] and a UTC one of the same
/// instant select the same calls.
@immutable
final class CallQuery with Parity {
  /// The earliest start of a call, included, without limit when `null`.
  final DateTime? from;

  /// The time the calls started before, excluded, without limit when
  /// `null`.
  final DateTime? to;

  /// The contracts a call is to one of, every contract when `null`.
  final List<String>? services;

  /// The method a call is to, every method when `null`.
  final String? method;

  /// Whether a call threw: `true` for the failed ones, `false` for the
  /// others, every call when `null`.
  final bool? isFailed;

  /// The origins a call has one of, every origin when `null`.
  final List<CallOrigin>? origins;

  /// The shortest call kept, included, every call when `null`.
  final Duration? minDuration;

  /// How far the internet answered when a call started, one of these,
  /// every call when `null`.
  final List<SnapshotReachability>? reachabilities;

  /// Whether the battery saver was on, every call when `null`.
  final bool? isPowerSaving;

  /// The highest charge of the battery, included, every call when `null`.
  final int? maxBatteryLevel;

  /// Whether the app was in the foreground, every call when `null`.
  final bool? isForeground;

  /// The order of the calls.
  final CallOrder order;

  /// The most calls a read gives, 0 or more, all of them when `null`.
  ///
  /// `count`, `timings` and `delete` do not read it.
  final int? limit;

  /// A query of the calls that match every filter given, in [order].
  const CallQuery({
    this.from,
    this.to,
    this.services,
    this.method,
    this.isFailed,
    this.origins,
    this.minDuration,
    this.reachabilities,
    this.isPowerSaving,
    this.maxBatteryLevel,
    this.isForeground,
    this.order = CallOrder.latestFirst,
    this.limit,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'from', value: from)
    ..value(name: 'to', value: to)
    ..value(name: 'services', value: services)
    ..value(name: 'method', value: method)
    ..value(name: 'isFailed', value: isFailed)
    ..value(name: 'origins', value: origins)
    ..value(name: 'minDuration', value: minDuration)
    ..value(name: 'reachabilities', value: reachabilities)
    ..value(name: 'isPowerSaving', value: isPowerSaving)
    ..value(name: 'maxBatteryLevel', value: maxBatteryLevel)
    ..value(name: 'isForeground', value: isForeground)
    ..value(name: 'order', value: order)
    ..value(name: 'limit', value: limit);
}
