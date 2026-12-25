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

import 'package:clock/clock.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_chrono/gen/database/tables.g.dart';
import 'package:fiber_database/testing.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';

const ChronoMember _load = ChronoMember(service: 'CartService', method: 'load');
const ChronoMember _count = ChronoMember(service: 'CartService', method: 'count');
const ChronoMember _charge = ChronoMember(service: 'PaymentService', method: 'charge');

final DateTime _start = DateTime.utc(2026, 12, 21, 10);

Future<void> _startAt(DateTime now, {ChronoOptions options = const ChronoOptions()}) => withClock(
  Clock.fixed(now),
  () => ChronoEngine.instance.start(options: options, database: inMemoryDatabase(), keys: MemoryKeyStore()),
);

final MemoryKeyStore _keys = MemoryKeyStore();

/// Keeps a call timed at the first launch in [database], then stops the
/// engine as the app closes.
Future<void> _keepOldCall(CommonDatabase database) async {
  final held = await ChronoTables.open(database: database, keys: _keys);
  addTearDown(held.close);
  await withClock(Clock.fixed(_start), () => ChronoEngine.instance.start(database: database, keys: _keys));
  _record(_load);
  await ChronoEngine.instance.stop();
}

/// Starts the engine at [now] on [database], with [options].
Future<void> _launchAt(
  DateTime now, {
  required CommonDatabase database,
  ChronoOptions options = const ChronoOptions(),
}) => withClock(Clock.fixed(now), () => ChronoEngine.instance.start(options: options, database: database, keys: _keys));

void _record(ChronoMember member, {bool isFailed = false}) {
  if (isFailed) {
    try {
      ChronoRecorder.instance.sync<void>(member: member, call: () => throw const FormatException('bad'));
    } on FormatException {
      return;
    }
  }
  ChronoRecorder.instance.sync(member: member, call: () => 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => Logan.initializeConsole(isPrintingToConsole: false));
  tearDownAll(Logan.dispose);

  tearDown(() async {
    await ChronoEngine.instance.stop();
    DeviceSnapshots.instance.current = DeviceSnapshot.unknown;
  });

  test('the calls flushed are read back, the latest first', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    _record(_count);

    // Act
    ChronoEngine.instance.flush();
    final calls = CallSelection(const CallQuery()).value;

    // Assert
    expect([for (final call in calls) call.method], ['count', 'load']);
  });

  test('a query narrows by service, method and outcome', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    _record(_charge, isFailed: true);
    _record(_charge);
    ChronoEngine.instance.flush();

    // Act
    final payments = CallSelection(const CallQuery(services: ['PaymentService'])).count.value;
    final failed = CallSelection(const CallQuery(isFailed: true)).value;
    final loads = CallSelection(const CallQuery(method: 'load')).count.value;

    // Assert
    expect(payments, 2);
    expect(failed.single.errorType, 'FormatException');
    expect(loads, 1);
  });

  test('a query narrows by the device context of the moment', () async {
    // Arrange
    await _startAt(_start);
    DeviceSnapshots.instance.current = const DeviceSnapshot(
      reachability: SnapshotReachability.offline,
      batteryLevel: 9,
      isPowerSaving: true,
    );
    _record(_load);
    DeviceSnapshots.instance.current = const DeviceSnapshot(
      reachability: SnapshotReachability.online,
      batteryLevel: 80,
    );
    _record(_count);
    ChronoEngine.instance.flush();

    // Act
    final offline = CallSelection(const CallQuery(reachabilities: [SnapshotReachability.offline])).value;
    final lowBattery = CallSelection(const CallQuery(maxBatteryLevel: 15)).count.value;
    final saving = CallSelection(const CallQuery(isPowerSaving: true)).count.value;

    // Assert
    expect(offline.single.method, 'load');
    expect(offline.single.context.isOffline, isTrue);
    expect(lowBattery, 1);
    expect(saving, 1);
  });

  test('timings give the count, the failures and the percentiles per member', () async {
    // Arrange
    await _startAt(_start);
    _record(_charge);
    _record(_charge, isFailed: true);
    _record(_load);
    ChronoEngine.instance.flush();

    // Act
    final timings = CallSelection(const CallQuery()).timings.value;

    // Assert
    final charge = timings.singleWhere((timing) => timing.service == 'PaymentService');
    expect(timings, hasLength(2));
    expect(charge.calls, 2);
    expect(charge.failures, 1);
    expect(charge.failureRate, 0.5);
    expect(charge.max >= charge.p50, isTrue);
  });

  test('the calls between two dates are read and deleted, the end excluded', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    ChronoEngine.instance.flush();
    final startedAt = CallSelection(const CallQuery()).value.single.startedAt;
    final range = CallSelection(CallQuery(from: startedAt, to: startedAt.add(const Duration(microseconds: 1))));
    final before = CallSelection(CallQuery(to: startedAt));

    // Act
    final read = range.count.value;
    final beforeCount = before.count.value;
    final deleted = range.delete();

    // Assert
    expect(read, 1);
    expect(beforeCount, 0);
    expect(deleted, 1);
    expect(CallSelection(const CallQuery()).count.value, 0);
  });

  test('a delete by service keeps the other calls', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    _record(_charge);
    ChronoEngine.instance.flush();

    // Act
    final deleted = CallSelection(const CallQuery(services: ['PaymentService'])).delete();

    // Assert
    expect(deleted, 1);
    expect(CallSelection(const CallQuery()).value.single.service, 'CartService');
  });

  test('a selection stream gives the calls again after a flush', () async {
    // Arrange
    await _startAt(_start);
    final seen = <int>[];
    final subscription = CallSelection(const CallQuery()).count.stream.listen(seen.add);
    await pumpEventQueue();

    // Act
    _record(_load);
    ChronoEngine.instance.flush();
    await pumpEventQueue();

    // Assert
    expect(seen, [0, 1]);
    await subscription.cancel();
  });

  test('a tree nests the calls a call made', () async {
    // Arrange
    await _startAt(_start);
    await ChronoRecorder.instance.future(
      member: _load,
      call: () async {
        _record(_count);
        await ChronoRecorder.instance.future(member: _charge, call: () async => _record(_count));
      },
    );
    ChronoEngine.instance.flush();
    final root = CallSelection(const CallQuery(method: 'load')).value.single;

    // Act
    final tree = CallSelection.tree(root.id).value;

    // Assert
    expect(tree?.call.id, root.id);
    expect([for (final child in tree!.children) child.call.method], ['count', 'charge']);
    expect(tree.children.last.children.single.call.parent, tree.children.last.call.id);
  });

  test('a call is found by its id, and none once deleted', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    ChronoEngine.instance.flush();
    final id = CallSelection(const CallQuery()).value.single.id;

    // Act
    final found = CallSelection.byId(id).value;
    CallSelection(const CallQuery()).delete();
    final gone = CallSelection.byId(id).value;

    // Assert
    expect(found?.service, 'CartService');
    expect(gone, isNull);
  });

  test('the calls older than keepFor are deleted at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    final keys = MemoryKeyStore();
    final held = await ChronoTables.open(database: database, keys: keys);
    addTearDown(held.close);
    await withClock(Clock.fixed(_start), () => ChronoEngine.instance.start(database: database, keys: keys));
    _record(_load);
    await ChronoEngine.instance.stop();

    // Act
    await withClock(
      Clock.fixed(_start.add(const Duration(days: 3))),
      () => ChronoEngine.instance.start(
        options: const ChronoOptions(keepFor: Duration(days: 2)),
        database: database,
        keys: keys,
      ),
    );

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 0);
  });

  test('a call older than 30 days is deleted at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCall(database);

    // Act
    await _launchAt(_start.add(const Duration(days: 31)), database: database);

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 0);
  });

  test('a call of the last 30 days is kept at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCall(database);

    // Act
    await _launchAt(_start.add(const Duration(days: 29)), database: database);

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 1);
  });

  test('a keepFor of 7 days deletes a call of 8 days ago at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCall(database);

    // Act
    await _launchAt(
      _start.add(const Duration(days: 8)),
      database: database,
      options: const ChronoOptions(keepFor: Duration(days: 7)),
    );

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 0);
  });

  test('a keepFor of 7 days keeps a call of 6 days ago at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCall(database);

    // Act
    await _launchAt(
      _start.add(const Duration(days: 6)),
      database: database,
      options: const ChronoOptions(keepFor: Duration(days: 7)),
    );

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 1);
  });

  test('only the newest maxCalls are kept', () async {
    // Arrange
    final database = inMemoryDatabase();
    final keys = MemoryKeyStore();
    final held = await ChronoTables.open(database: database, keys: keys);
    addTearDown(held.close);
    await withClock(Clock.fixed(_start), () => ChronoEngine.instance.start(database: database, keys: keys));
    for (var index = 0; index < 5; index++) {
      _record(_load);
    }
    await ChronoEngine.instance.stop();

    // Act
    await withClock(
      Clock.fixed(_start),
      () => ChronoEngine.instance.start(options: const ChronoOptions(maxCalls: 2), database: database, keys: keys),
    );

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 2);
  });

  test('a keepFor that is not positive is refused', () async {
    // Arrange
    const options = ChronoOptions(keepFor: Duration.zero);

    // Act
    final starting = _startAt(_start, options: options);

    // Assert
    await expectLater(
      starting,
      throwsA(isA<ChronoException>().having((error) => error.code, 'code', ChronoErrorCode.invalidOptions)),
    );
  });

  test('a keepFor longer than 30 days keeps 30 days', () {
    // Arrange
    const options = ChronoOptions(keepFor: Duration(days: 90));

    // Act
    final kept = options.effectiveKeepFor;

    // Assert
    expect(kept, const Duration(days: 30));
  });

  test('a read before the start fails as not initialized', () {
    // Arrange
    final selection = CallSelection(const CallQuery());

    // Act
    Object? failure;
    try {
      selection.value;
    } on ChronoException catch (error) {
      failure = error;
    }

    // Assert
    expect((failure as ChronoException?)?.code, ChronoErrorCode.notInitialized);
  });

  test('a query whose end is before its start is refused', () async {
    // Arrange
    await _startAt(_start);
    final selection = CallSelection(CallQuery(from: _start, to: _start.subtract(const Duration(hours: 1))));

    // Act
    Object? failure;
    try {
      selection.delete();
    } on ChronoException catch (error) {
      failure = error;
    }

    // Assert
    expect((failure as ChronoException?)?.code, ChronoErrorCode.invalidQuery);
  });

  test('nothing is recorded when the options turn the timings off', () async {
    // Arrange
    const options = ChronoOptions(isEnabled: false);

    // Act
    await _startAt(_start, options: options);

    // Assert
    expect(ChronoEngine.instance.isRecording.value, isFalse);
    expect(ChronoRecorder.instance.isRecording, isFalse);
  });
  test('the oldest first and the calls that did not fail are read', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    _record(_charge, isFailed: true);
    ChronoEngine.instance.flush();

    // Act
    final oldest = CallSelection(const CallQuery(order: CallOrder.oldestFirst)).value;
    final slowest = CallSelection(const CallQuery(order: CallOrder.slowestFirst, limit: 1)).value;
    final succeeded = CallSelection(const CallQuery(isFailed: false)).value;

    // Assert
    expect(oldest.first.method, 'load');
    expect(succeeded.single.method, 'load');
    expect(slowest, hasLength(1));
  });

  test('a negative limit is refused', () async {
    // Arrange
    await _startAt(_start);
    final selection = CallSelection(const CallQuery(limit: -1));

    // Act
    Object? failure;
    try {
      selection.delete();
    } on ChronoException catch (error) {
      failure = error;
    }

    // Assert
    expect((failure as ChronoException?)?.code, ChronoErrorCode.invalidQuery);
  });

  test('a slow call writes one warning to the logs per member and minute', () async {
    // Arrange
    await _startAt(_start, options: const ChronoOptions(slowSync: Duration.zero));
    final before = Logan.recentEntries.value.length;

    // Act
    _record(_load);
    _record(_load);
    ChronoEngine.instance.flush();

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == ChronoEngine.logTag);
    expect(warnings.single.message, 'Slow call CartService.load.');
  });

  test('the calls past the capacity of the memory are counted in a warning', () async {
    // Arrange
    await _startAt(_start);
    final before = Logan.recentEntries.value.length;

    // Act
    for (var index = 0; index <= ChronoEngine.pendingCapacity; index++) {
      _record(_load);
    }
    ChronoEngine.instance.flush();

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == ChronoEngine.logTag);
    expect(warnings.single.message, startsWith('1 calls were not timed'));
  });

  test('a keepFor longer than 30 days writes a warning at the start', () async {
    // Arrange
    final before = Logan.recentEntries.value.length;

    // Act
    await _startAt(_start, options: const ChronoOptions(keepFor: Duration(days: 45)));

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == ChronoEngine.logTag);
    expect(warnings.single.message, contains('30 days at most'));
  });

  test('a maxCalls below 1 is refused', () async {
    // Arrange
    const options = ChronoOptions(maxCalls: 0);

    // Act
    final starting = _startAt(_start, options: options);

    // Assert
    await expectLater(
      starting,
      throwsA(isA<ChronoException>().having((error) => error.code, 'code', ChronoErrorCode.invalidOptions)),
    );
  });

  test('a table that cannot be read fails as unavailable, and a failed write stops the timings', () async {
    // Arrange
    final database = inMemoryDatabase();
    await withClock(Clock.fixed(_start), () => ChronoEngine.instance.start(database: database, keys: MemoryKeyStore()));
    _record(_load);
    database.close();

    // Act
    Object? failure;
    try {
      CallSelection(const CallQuery()).value;
    } on ChronoException catch (error) {
      failure = error;
    }
    ChronoEngine.instance.flush();
    await pumpEventQueue();

    // Assert
    expect((failure as ChronoException?)?.code, ChronoErrorCode.unavailable);
    expect(ChronoEngine.instance.isRecording.value, isFalse);
  });

  test('a future call that throws before its future keeps the call as failed', () async {
    // Arrange
    await _startAt(_start);

    // Act
    expect(
      () => ChronoRecorder.instance.future<void>(member: _load, call: () => throw const FormatException('at once')),
      throwsFormatException,
    );
    ChronoEngine.instance.flush();

    // Assert
    expect(CallSelection(const CallQuery(isFailed: true)).count.value, 1);
  });

  test('the old calls are deleted again after many writes', () async {
    // Arrange
    final database = inMemoryDatabase();
    await withClock(
      Clock.fixed(_start),
      () => ChronoEngine.instance.start(
        options: const ChronoOptions(maxCalls: 1),
        database: database,
        keys: MemoryKeyStore(),
      ),
    );
    _record(_load);
    _record(_load);

    // Act
    for (var index = 0; index < ChronoEngine.flushesPerTrim; index++) {
      ChronoEngine.instance.flush();
    }

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 1);
  });

  test('a call still running across a stop and a start leaves the timings on', () async {
    // Arrange
    await _startAt(_start);
    final pending = Completer<void>();
    final running = ChronoRecorder.instance.future<void>(member: _charge, call: () => pending.future);
    await ChronoEngine.instance.stop();
    await _startAt(_start);
    _record(_load);

    // Act
    pending.complete();
    await running;
    ChronoEngine.instance.flush();

    // Assert
    expect(ChronoEngine.instance.isRecording.value, isTrue);
    expect([for (final call in CallSelection(const CallQuery()).value) call.method], ['load']);
  });

  test('a start asked while another one opens the table waits for it', () async {
    // Arrange
    final first = _startAt(_start);
    final second = _startAt(_start);

    // Act
    await Future.wait([first, second]);
    _record(_load);
    ChronoEngine.instance.flush();

    // Assert
    expect(ChronoEngine.instance.isRecording.value, isTrue);
    expect(CallSelection(const CallQuery()).count.value, 1);
  });

  test('a stop asked while the start opens the table leaves the timings stopped', () async {
    // Arrange
    final starting = _startAt(_start);

    // Act
    await ChronoEngine.instance.stop();
    await starting;

    // Assert
    expect(ChronoEngine.instance.isRecording.value, isFalse);
    expect(() => CallSelection(const CallQuery()).value, throwsA(isA<ChronoException>()));
  });

  test('the calls kept never pass maxCalls, even between two deletions of the old calls', () async {
    // Arrange
    await _startAt(_start, options: const ChronoOptions(maxCalls: 10));
    for (var index = 0; index < 50; index++) {
      _record(_load);
    }

    // Act
    ChronoEngine.instance.flush();

    // Assert
    expect(CallSelection(const CallQuery()).count.value, 10);
  });

  test('a query in local time across a spring-forward gap reads the calls of that hour', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    ChronoEngine.instance.flush();
    final from = _start.subtract(const Duration(hours: 1)).toLocal();
    final to = _start.add(const Duration(hours: 1)).toLocal();

    // Act
    final calls = CallSelection(CallQuery(from: from, to: to)).value;

    // Assert
    expect(calls, hasLength(1));
  });

  test('a query from year 1 to year 9999 reads the calls, and one after 2038 reads none', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    ChronoEngine.instance.flush();

    // Act
    final all = CallSelection(CallQuery(from: DateTime.utc(1), to: DateTime.utc(9999, 12, 31, 23, 59, 59))).value;
    final none = CallSelection(CallQuery(from: DateTime.utc(2038, 1, 19, 3, 14, 8))).value;

    // Assert
    expect(all, hasLength(1));
    expect(none, isEmpty);
  });

  test('a name holding a NUL, a tab or a new line reads back as it was written', () async {
    // Arrange
    await _startAt(_start);
    const odd = ChronoMember(service: 'Odd\u0000Service', method: 'tab\tnew\nline');
    _record(odd);

    // Act
    ChronoEngine.instance.flush();
    final call = CallSelection(const CallQuery()).value.single;

    // Assert
    expect(call.service, 'Odd\u0000Service');
    expect(call.method, 'tab\tnew\nline');
  });

  test('a limit of 0 reads no call', () async {
    // Arrange
    await _startAt(_start);
    _record(_load);
    ChronoEngine.instance.flush();

    // Act
    final calls = CallSelection(const CallQuery(limit: 0)).value;

    // Assert
    expect(calls, isEmpty);
  });

  test('a clock set back an hour does not mute the slow call warnings for an hour', () async {
    // Arrange
    await _startAt(_start, options: const ChronoOptions(slowSync: Duration.zero));
    final before = Logan.recentEntries.value.length;
    _record(_load);
    withClock(Clock.fixed(_start), ChronoEngine.instance.flush);

    // Act
    withClock(Clock.fixed(_start.subtract(const Duration(minutes: 58))), () {
      _record(_load);
      ChronoEngine.instance.flush();
    });

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == ChronoEngine.logTag);
    expect(warnings, hasLength(2));
  });

  test('a service holding NUL does not merge its timings with another service', () async {
    // Arrange
    await _startAt(_start);
    _record(const ChronoMember(service: 'A\u0000B', method: 'C'));
    _record(const ChronoMember(service: 'A', method: 'B\u0000C'));

    // Act
    ChronoEngine.instance.flush();
    final timings = CallSelection(const CallQuery()).timings.value;

    // Assert
    expect(timings.map((timing) => '${timing.service}|${timing.method}|${timing.calls}'), {
      'A\u0000B|C|1',
      'A|B\u0000C|1',
    });
  });
}
