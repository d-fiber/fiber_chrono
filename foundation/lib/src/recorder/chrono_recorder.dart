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

import 'package:fiber_chrono/src/context/device_snapshots.dart';
import 'package:fiber_chrono/src/recorder/call_origin.dart';
import 'package:fiber_chrono/src/recorder/chrono_frame.dart';
import 'package:fiber_chrono/src/recorder/chrono_member.dart';
import 'package:fiber_chrono/src/recorder/failed_call.dart';
import 'package:fiber_chrono/src/recorder/pending_call.dart';
import 'package:fiber_chrono/src/recorder/pending_calls.dart';

/// The hot path of the timings: each call of a member of a service, or of a
/// manual measure, timed and kept in memory until the store writes it.
///
/// It never throws into a call and never changes what a call returns or
/// throws. While [isRecording] is `false`, a call costs one read of it.
final class ChronoRecorder {
  /// The recorder of the app.
  static final ChronoRecorder instance = ChronoRecorder();

  final Object _frameKey = Object();
  final Stopwatch _clock = Stopwatch();
  int _startMicros = 0;
  int _sequence = 0;
  ChronoFrame? _current;
  PendingCalls _pending = PendingCalls(0);

  /// Whether calls are timed now.
  bool isRecording = false;

  /// The run calls are timed in: when [start] was called, in microseconds
  /// since the epoch, always after the run before it in this launch.
  int run = 0;

  /// The calls timed and not yet written.
  PendingCalls get pending => _pending;

  /// Starts timing calls in a new run that started at [now], keeping at
  /// most [capacity] calls until they are written.
  void start({required DateTime now, required int capacity}) {
    _startMicros = now.microsecondsSinceEpoch;
    run = _startMicros > run ? _startMicros : run + 1;
    _sequence = 0;
    _current = null;
    _pending = PendingCalls(capacity);
    _clock
      ..reset()
      ..start();
    isRecording = true;
  }

  /// Stops timing calls, and answers those not written yet.
  ///
  /// A call still running is not kept when it ends, even once a later
  /// [start] began a new run.
  List<PendingCall> stop() {
    isRecording = false;
    _clock.stop();
    _current = null;
    return _pending.take();
  }

  /// The value of [call], the call of [member], timed.
  T sync<T>({required ChronoMember member, required T Function() call}) {
    if (!isRecording) return call();
    final frame = _open(origin: null, job: null);
    final previous = _current;
    _current = frame;
    final start = _clock.elapsedMicroseconds;
    try {
      final value = call();
      _close(frame: frame, member: member, start: start, error: null, isAsync: false);
      return value;
    } on Object catch (error) {
      _close(frame: frame, member: member, start: start, error: error, isAsync: false);
      rethrow;
    } finally {
      _current = previous;
    }
  }

  /// The future of [call], the call of [member], timed until it completes.
  ///
  /// [origin] and [job] start a new tree, as the start of the services and
  /// each job do; a call left with neither takes the tree of its caller.
  Future<T> future<T>({
    required ChronoMember member,
    required Future<T> Function() call,
    CallOrigin? origin,
    String? job,
  }) {
    if (!isRecording) return call();
    final frame = _open(origin: origin, job: job);
    final previous = _current;
    _current = frame;
    final start = _clock.elapsedMicroseconds;
    final Future<T> running;
    try {
      running = runZoned(call, zoneValues: {_frameKey: frame});
    } on Object catch (error) {
      _close(frame: frame, member: member, start: start, error: error, isAsync: true);
      rethrow;
    } finally {
      _current = previous;
    }
    return _completion(running: running, frame: frame, member: member, start: start);
  }

  Future<T> _completion<T>({
    required Future<T> running,
    required ChronoFrame frame,
    required ChronoMember member,
    required int start,
  }) async {
    try {
      final value = await running;
      _close(frame: frame, member: member, start: start, error: null, isAsync: true);
      return value;
    } on Object catch (error) {
      _close(frame: frame, member: member, start: start, error: error, isAsync: true);
      rethrow;
    }
  }

  /// The call that runs now, through the stack or the zone, `null` when
  /// none runs or the one of the zone already returned.
  ChronoFrame? get currentFrame {
    final frame = _current ?? Zone.current[_frameKey] as ChronoFrame?;
    return frame == null || frame.isDone ? null : frame;
  }

  ChronoFrame _open({required CallOrigin? origin, required String? job}) {
    final sequence = ++_sequence;
    final parent = origin == null ? currentFrame : null;
    if (parent == null || parent.run != run) {
      return ChronoFrame(
        run: run,
        sequence: sequence,
        parent: null,
        root: sequence,
        origin: origin ?? CallOrigin.app,
        job: job,
        context: DeviceSnapshots.instance.current,
      );
    }
    return ChronoFrame(
      run: run,
      sequence: sequence,
      parent: parent.sequence,
      root: parent.root,
      origin: parent.origin,
      job: parent.job,
      context: DeviceSnapshots.instance.current,
    );
  }

  void _close({
    required ChronoFrame frame,
    required ChronoMember member,
    required int start,
    required Object? error,
    required bool isAsync,
  }) {
    frame.isDone = true;
    if (!isRecording || frame.run != run) return;
    if (error != null) {
      FailedCall.tag(
        error: error,
        call: FailedCall(run: run, sequence: frame.sequence, member: member),
      );
    }
    _pending.add(
      PendingCall(
        member: member,
        run: run,
        sequence: frame.sequence,
        parent: frame.parent,
        root: frame.root,
        startedAtMicros: _startMicros + start,
        durationMicros: _clock.elapsedMicroseconds - start,
        origin: frame.origin,
        job: frame.job,
        errorType: error?.runtimeType.toString(),
        isAsync: isAsync,
        context: frame.context,
      ),
    );
  }
}
