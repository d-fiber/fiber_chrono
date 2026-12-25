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

import 'package:fiber_chrono/src/context/device_snapshot.dart';
import 'package:fiber_chrono/src/context/device_snapshots.dart';
import 'package:fiber_chrono/src/context/snapshot_reachability.dart';
import 'package:fiber_chrono/src/recorder/call_origin.dart';
import 'package:fiber_chrono/src/recorder/chrono_member.dart';
import 'package:fiber_chrono/src/recorder/chrono_recorder.dart';
import 'package:fiber_chrono/src/recorder/failed_call.dart';
import 'package:fiber_chrono/src/recorder/pending_call.dart';
import 'package:flutter_test/flutter_test.dart';

const ChronoMember _load = ChronoMember(service: 'CartService', method: 'load');
const ChronoMember _count = ChronoMember(service: 'CartService', method: 'count');
const ChronoMember _charge = ChronoMember(service: 'PaymentService', method: 'charge');

final ChronoRecorder _recorder = ChronoRecorder.instance;

void main() {
  setUp(() => _recorder.start(now: DateTime.utc(2026, 12, 21), capacity: 100));
  tearDown(_recorder.stop);

  test('a sync call is kept with its member and its value is returned as is', () {
    // Arrange
    final value = Object();

    // Act
    final returned = _recorder.sync(member: _count, call: () => value);

    // Assert
    final call = _recorder.pending.take().single;
    expect(returned, same(value));
    expect(call.member, same(_count));
    expect(call.parent, isNull);
    expect(call.root, call.sequence);
    expect(call.isFailed, isFalse);
    expect(call.origin, CallOrigin.app);
  });

  test('a future call is kept once it completes', () async {
    // Arrange
    final completer = Completer<int>();

    // Act
    final running = _recorder.future(member: _load, call: () => completer.future);
    final before = _recorder.pending.length;
    completer.complete(3);
    final value = await running;

    // Assert
    expect(before, 0);
    expect(value, 3);
    expect(_recorder.pending.take().single.member, same(_load));
  });

  test('calls made inside a call, sync or awaited, are its children', () async {
    // Arrange
    Future<void> load() async {
      _recorder.sync(member: _count, call: () => 1);
      await Future<void>.delayed(Duration.zero);
      await Future.wait([
        _recorder.future(member: _charge, call: () async => 1),
        _recorder.future(member: _charge, call: () async => 2),
      ]);
    }

    // Act
    await _recorder.future(member: _load, call: load);

    // Assert
    final calls = _recorder.pending.take();
    final root = calls.singleWhere((call) => call.member == _load);
    final children = calls.where((call) => call.member != _load).toList();
    expect(children, hasLength(3));
    expect(children.map((call) => call.parent), everyElement(root.sequence));
    expect(children.map((call) => call.root), everyElement(root.sequence));
  });

  test('a call from a listener set up by a finished call starts a new tree', () async {
    // Arrange
    final events = StreamController<void>();
    late StreamSubscription<void> subscription;
    await _recorder.future(
      member: _load,
      call: () async {
        subscription = events.stream.listen((_) => _recorder.sync(member: _count, call: () => 0));
      },
    );
    _recorder.pending.take();

    // Act
    events.add(null);
    await Future<void>.delayed(Duration.zero);

    // Assert
    final call = _recorder.pending.take().single;
    expect(call.parent, isNull);
    expect(call.root, call.sequence);
    await subscription.cancel();
    await events.close();
  });

  test('a sync call that throws rethrows the same error and is kept as failed', () {
    // Arrange
    const error = _Refused('broken');

    // Act
    Object? caught;
    try {
      _recorder.sync<int>(member: _count, call: () => throw error);
    } on _Refused catch (thrown) {
      caught = thrown;
    }

    // Assert
    expect(caught, same(error));
    final call = _recorder.pending.take().single;
    expect(call.isFailed, isTrue);
    expect(call.errorType, '_Refused');
  });

  test('a future call that fails keeps the error, its stack trace, and names the innermost call', () async {
    // Arrange
    const error = _Refused('refused');
    final stackTrace = StackTrace.current;
    Future<int> charge() => Future.error(error, stackTrace);

    // Act
    Object? caught;
    StackTrace? caughtStack;
    try {
      await _recorder.future(
        member: _load,
        call: () => _recorder.future(member: _charge, call: charge),
      );
    } on _Refused catch (thrown, thrownStack) {
      caught = thrown;
      caughtStack = thrownStack;
    }

    // Assert
    expect(caught, same(error));
    expect(caughtStack, same(stackTrace));
    expect(FailedCall.of(error)?.member, same(_charge));
    expect(_recorder.pending.take().where((call) => call.isFailed), hasLength(2));
  });

  test('a failed future nobody awaits still reaches the uncaught handler', () async {
    // Arrange
    final uncaught = <Object>[];
    final error = StateError('lost');

    // Act
    await runZonedGuarded(() async {
      unawaited(_recorder.future<int>(member: _charge, call: () async => throw error));
      await Future<void>.delayed(Duration.zero);
    }, (thrown, _) => uncaught.add(thrown));

    // Assert
    expect(uncaught, [same(error)]);
  });

  test('a start origin makes a root even inside another call', () async {
    // Arrange
    Future<void> start() => _recorder.future(member: _charge, call: () async {}, origin: CallOrigin.job, job: 'sync');

    // Act
    await _recorder.future(member: _load, call: start);

    // Assert
    final job = _recorder.pending.take().singleWhere((call) => call.member == _charge);
    expect(job.parent, isNull);
    expect(job.origin, CallOrigin.job);
    expect(job.job, 'sync');
  });

  test('nothing is kept while the recording is off', () {
    // Arrange
    _recorder.stop();

    // Act
    final value = _recorder.sync(member: _count, call: () => 7);

    // Assert
    expect(value, 7);
    expect(_recorder.pending.length, 0);
  });

  test('calls past the capacity are counted, not kept', () {
    // Arrange
    _recorder.start(now: DateTime.utc(2026, 12, 21), capacity: 2);

    // Act
    for (var index = 0; index < 5; index++) {
      _recorder.sync(member: _count, call: () => index);
    }

    // Assert
    expect(_recorder.pending.length, 2);
    expect(_recorder.pending.takeDropped(), 3);
  });

  test('the device context of the moment is kept with each call', () {
    // Arrange
    const offline = DeviceSnapshot(reachability: SnapshotReachability.offline);
    const online = DeviceSnapshot(reachability: SnapshotReachability.online);

    // Act
    DeviceSnapshots.instance.current = offline;
    _recorder.sync(member: _count, call: () => 0);
    DeviceSnapshots.instance.current = online;
    _recorder.sync(member: _count, call: () => 0);

    // Assert
    expect([for (final PendingCall call in _recorder.pending.take()) call.context], [same(offline), same(online)]);
  });

  test('a call still running across a new start is not kept, so no duration goes negative', () async {
    // Arrange
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final pending = Completer<void>();
    final running = _recorder.future<void>(member: _charge, call: () => pending.future);
    _recorder
      ..stop()
      ..start(now: DateTime.utc(2026, 12, 21), capacity: 100);

    // Act
    pending.complete();
    await running;
    _recorder.sync(member: _count, call: () => 0);

    // Assert
    final calls = _recorder.pending.take();
    expect([for (final call in calls) call.member], [_count]);
    expect(calls.single.durationMicros, greaterThanOrEqualTo(0));
  });

  test('a new start at the same instant still opens a new run', () {
    // Arrange
    final first = _recorder.run;

    // Act
    _recorder
      ..stop()
      ..start(now: DateTime.utc(2026, 12, 21), capacity: 100);

    // Assert
    expect(_recorder.run, greaterThan(first));
  });
}

final class _Refused implements Exception {
  final String reason;

  const _Refused(this.reason);
}
