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

import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:flutter_test/flutter_test.dart';

final ServiceCall _call = ServiceCall(
  id: const ServiceCallId(run: 1, sequence: 2),
  parent: const ServiceCallId(run: 1, sequence: 1),
  service: 'CartService',
  method: 'load',
  startedAt: DateTime.utc(2026, 12, 21),
  duration: const Duration(milliseconds: 3),
  errorType: 'FormatException',
  origin: CallOrigin.job,
  job: 'sync',
  context: const DeviceSnapshot(batteryLevel: 40),
);

void main() {
  test('two calls of the same values are equal', () {
    // Arrange
    final other = ServiceCall(
      id: _call.id,
      parent: _call.parent,
      service: _call.service,
      method: _call.method,
      startedAt: _call.startedAt,
      duration: _call.duration,
      errorType: _call.errorType,
      origin: _call.origin,
      job: _call.job,
      context: _call.context,
    );

    // Act
    final isEqual = other == _call;

    // Assert
    expect(isEqual, isTrue);
    expect(other.hashCode, _call.hashCode);
    expect(_call.isFailed, isTrue);
  });

  test('two trees of the same calls are equal', () {
    // Arrange
    final tree = CallTree(
      call: _call,
      children: [CallTree(call: _call)],
    );

    // Act
    final other = CallTree(
      call: _call,
      children: [CallTree(call: _call)],
    );

    // Assert
    expect(other, tree);
  });

  test('a timing gives its failure rate and its mean, zero without calls', () {
    // Arrange
    const timing = MethodTiming(
      service: 'CartService',
      method: 'load',
      calls: 4,
      failures: 1,
      p50: Duration(milliseconds: 2),
      p95: Duration(milliseconds: 9),
      p99: Duration(milliseconds: 9),
      max: Duration(milliseconds: 9),
      total: Duration(milliseconds: 20),
    );
    const empty = MethodTiming(
      service: 'CartService',
      method: 'load',
      calls: 0,
      failures: 0,
      p50: Duration.zero,
      p95: Duration.zero,
      p99: Duration.zero,
      max: Duration.zero,
      total: Duration.zero,
    );

    // Act
    final rate = timing.failureRate;
    final mean = timing.mean;

    // Assert
    expect(rate, 0.25);
    expect(mean, const Duration(milliseconds: 5));
    expect(empty.failureRate, 0);
    expect(empty.mean, Duration.zero);
    expect(timing, isNot(empty));
  });

  test('two queries and two options of the same values are equal', () {
    // Arrange
    const query = CallQuery(services: ['CartService'], isFailed: false, order: CallOrder.oldestFirst, limit: 3);
    const options = ChronoOptions(keepFor: Duration(days: 3), maxCalls: 10);

    final three = int.parse('3');

    // Act
    final otherQuery = CallQuery(
      services: const ['CartService'],
      isFailed: false,
      order: CallOrder.oldestFirst,
      limit: three,
    );
    final otherOptions = ChronoOptions(keepFor: Duration(days: three), maxCalls: 10);

    // Assert
    expect(otherQuery, query);
    expect(otherOptions, options);
    expect(options.effectiveKeepFor, const Duration(days: 3));
  });

  test('an exception names its code and its message', () {
    // Arrange
    const exception = ChronoException(code: ChronoErrorCode.invalidQuery, message: 'The limit is -1.');

    // Act
    final text = exception.toString();

    // Assert
    expect(text, 'ChronoException(invalidQuery): The limit is -1.');
  });

  test('the snapshots tell each change', () async {
    // Arrange
    final seen = <DeviceSnapshot>[];
    final subscription = DeviceSnapshots.instance.changes.stream.listen(seen.add);
    await pumpEventQueue();

    // Act
    DeviceSnapshots.instance.current = const DeviceSnapshot(isForeground: true);
    await pumpEventQueue();

    // Assert
    expect(seen.last.isForeground, isTrue);
    await subscription.cancel();
    DeviceSnapshots.instance.current = DeviceSnapshot.unknown;
  });

  test('a snapshot written to json reads back the same, and unknown values stay unknown', () {
    // Arrange
    const snapshot = DeviceSnapshot(
      reachability: SnapshotReachability.captive,
      network: SnapshotNetwork.cellular,
      isMetered: true,
      batteryLevel: 12,
      battery: SnapshotBattery.unplugged,
      isPowerSaving: true,
      isForeground: false,
      thermal: SnapshotThermal.serious,
      memoryPressure: SnapshotMemoryPressure.warning,
      availableMemoryBytes: 1024,
      freeStorageBytes: 2048,
      locale: 'fr_FR',
      timeZone: 'Europe/Paris',
      osName: 'Android',
      osVersion: '16',
      deviceModel: 'Pixel 9',
      appVersion: '2.4.0',
      buildNumber: '118',
    );

    // Act
    final read = DeviceSnapshot.fromJson(snapshot.toJson());
    final broken = DeviceSnapshot.fromJson(const {'reachability': 'lost', 'batteryLevel': 'full', 'locale': 3});

    // Assert
    expect(read, snapshot);
    expect(broken, DeviceSnapshot.unknown);
    expect(DeviceSnapshot.unknown.toJson(), isEmpty);
  });
}
