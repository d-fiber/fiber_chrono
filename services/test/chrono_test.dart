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

import 'package:clock/clock.dart';
import 'package:fiber_chrono/fiber_chrono.dart' show DeviceSnapshots;
import 'package:fiber_database/testing.dart';
import 'package:fiber_services_chrono/fiber_services_chrono.dart';
import 'package:flutter_test/flutter_test.dart';

const ChronoMember _load = ChronoMember(service: 'CartService', method: 'load');
const ChronoMember _charge = ChronoMember(service: 'PaymentService', method: 'charge');

final Chrono _chrono = Chrono.instance;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _chrono.initialize(database: inMemoryDatabase(), keys: MemoryKeyStore()));
  tearDown(_chrono.dispose);

  test('the generated calls are timed and read back by service and method', () async {
    // Arrange
    _chrono.timeCall(member: _load, call: () => 1);
    await _chrono.timeFuture(member: _charge, call: () async => 2);

    // Act
    _chrono.flush();

    // Assert
    expect(_chrono.all.count.value, 2);
    expect(_chrono.service('PaymentService').value.single.method, 'charge');
    expect(_chrono.method(service: 'CartService', method: 'load').count.value, 1);
    expect(_chrono.latest(1).value, hasLength(1));
    expect(_chrono.slowest(5).value, hasLength(2));
    expect(_chrono.isRecording.value, isTrue);
  });

  test('a manual measure is kept under its scope and name', () async {
    // Arrange
    final value = _chrono.measure(name: 'resize_photo', run: () => 3);
    final later = await _chrono.measureAsync(scope: 'sync', name: 'upload', run: () async => 4);

    // Act
    _chrono.flush();

    // Assert
    expect(value + later, 7);
    expect(_chrono.method(service: 'app', method: 'resize_photo').count.value, 1);
    expect(_chrono.service('sync').value.single.method, 'upload');
  });

  test('the calls after, before and between dates are read and deleted', () {
    // Arrange
    _chrono.timeCall(member: _load, call: () => 1);
    _chrono.flush();
    final startedAt = _chrono.all.value.single.startedAt;

    // Act
    final after = _chrono.after(startedAt).count.value;
    final before = _chrono.before(startedAt).count.value;
    final between = _chrono.between(start: startedAt, end: clock.now().add(const Duration(days: 1))).delete();

    // Assert
    expect(after, 1);
    expect(before, 0);
    expect(between, 1);
    expect(_chrono.all.count.value, 0);
  });

  test('failures, offline calls, a call by id and its tree are read', () async {
    // Arrange
    DeviceSnapshots.instance.current = const DeviceSnapshot(reachability: SnapshotReachability.offline);
    expect(
      () => _chrono.timeCall<void>(member: _charge, call: () => throw const FormatException('refused')),
      throwsFormatException,
    );
    await _chrono.timeRoot(
      member: _load,
      origin: CallOrigin.startup,
      call: () async => _chrono.timeCall(member: _charge, call: () => 1),
    );
    _chrono.flush();
    final root = _chrono.method(service: 'CartService', method: 'load').value.single;

    // Act
    final failures = _chrono.failures.value;
    final offline = _chrono.offline.count.value;
    final found = _chrono.key(root.id).value;
    final tree = _chrono.key(root.id).tree.value;

    // Assert
    expect(failures.single.errorType, 'FormatException');
    expect(offline, 3);
    expect(found?.origin, CallOrigin.startup);
    expect(tree?.children.single.call.method, 'charge');
    DeviceSnapshots.instance.current = DeviceSnapshot.unknown;
  });

  test('isInitialized is true once initialized, and false once disposed', () async {
    // Arrange
    final isInitializedBefore = _chrono.isInitialized.value;

    // Act
    await _chrono.dispose();

    // Assert
    expect(isInitializedBefore, isTrue);
    expect(_chrono.isInitialized.value, isFalse);
  });
}
