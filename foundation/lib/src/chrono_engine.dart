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
import 'package:fiber_chrono/gen/database/tables.g.dart';
import 'package:fiber_chrono/src/chrono_options.dart';
import 'package:fiber_chrono/src/errors/chrono_error_code.dart';
import 'package:fiber_chrono/src/errors/chrono_exception.dart';
import 'package:fiber_chrono/src/recorder/chrono_member.dart';
import 'package:fiber_chrono/src/recorder/chrono_recorder.dart';
import 'package:fiber_chrono/src/recorder/pending_call.dart';
import 'package:fiber_chrono/src/store/chrono_slot.dart';
import 'package:fiber_chrono/src/store/chrono_store.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:sqlite3/common.dart';

/// Starts and stops the timings, and writes the timed calls to their table:
/// every few seconds, 30 days at most, `ChronoOptions.maxCalls` at most.
///
/// `fiber_services` starts it with the services; nothing else does:
///
/// ```dart
/// await ChronoEngine.instance.start();
/// await ChronoEngine.instance.stop();
/// ```
///
/// It never throws into a call: a write that fails is logged once and
/// stops the timings for the rest of the launch.
final class ChronoEngine {
  /// The engine of the app.
  static final ChronoEngine instance = ChronoEngine();

  /// How many calls wait in memory at most between two writes.
  static const int pendingCapacity = 4096;

  /// How often the calls in memory are written.
  static const Duration flushInterval = Duration(seconds: 5);

  /// How many writes pass between two deletions of the old calls.
  static const int flushesPerTrim = 60;

  /// The tag of the warnings it writes to the logs.
  static const LogTag logTag = LogTag('chrono');
  final ObservableBoolean _isRecording = ObservableBoolean();
  final Map<ChronoMember, DateTime> _lastWarnings = {};
  ChronoOptions _options = const ChronoOptions();
  Timer? _timer;
  int _flushes = 0;
  Future<void>? _starting;
  int _generation = 0;

  /// Whether calls are timed now, and as it changes.
  Observable<bool> get isRecording => _isRecording.observable();

  /// Sets the table up, deletes the calls older than the options keep, and
  /// starts timing calls, as [options] says.
  ///
  /// A `keepFor` longer than 30 days keeps the calls 30 days and writes a
  /// warning to the logs. [database] and [keys] replace the database file
  /// and the key store of the system, for a test. Calling it while started
  /// does nothing, and calling it while a start sets the table up waits
  /// for that start. A [stop] asked while the table is set up wins: the table
  /// is released again and no call is timed.
  ///
  /// Throws a [ChronoException] of code [ChronoErrorCode.invalidOptions]
  /// for a `keepFor` that is not positive or a `maxCalls` below 1, and the
  /// `DatabaseSetupError` of the database as it is.
  Future<void> start({
    ChronoOptions options = const ChronoOptions(),
    CommonDatabase? database,
    DatabaseKeyStore keys = const DatabaseKeyStore.secure(),
  }) async {
    _check(options);
    final starting = _starting;
    if (starting != null) return starting;
    if (chronoSlot.store != null || !options.isEnabled) return;
    final setup = _initialize(options: options, database: database, keys: keys);
    _starting = setup;
    try {
      await setup;
    } finally {
      _starting = null;
    }
  }

  Future<void> _initialize({
    required ChronoOptions options,
    required CommonDatabase? database,
    required DatabaseKeyStore keys,
  }) async {
    if (options.keepFor > ChronoOptions.maxKeepFor) {
      Logan.warning(
        message: 'The timings are kept 30 days at most: keepFor of ${options.keepFor.inDays} days was shortened.',
        tag: logTag,
      );
    }
    final generation = _generation;
    final tables = ChronoTables();
    await tables.initialize(database: database, keys: keys);
    final store = ChronoStore(tables);
    if (generation != _generation) {
      await _dispose(store);
      return;
    }
    _options = options;
    chronoSlot.store = store;
    _trim(store);
    ChronoRecorder.instance.start(now: clock.now(), capacity: pendingCapacity);
    _timer = Timer.periodic(flushInterval, (_) => flush());
    _isRecording.value = true;
  }

  /// Writes the calls timed since the last write, now.
  ///
  /// The timer calls it every few seconds; a test calls it before it reads
  /// the last calls.
  void flush() {
    final store = chronoSlot.store;
    if (store == null) return;
    _write(store: store, calls: ChronoRecorder.instance.pending.take());
    if (++_flushes % flushesPerTrim == 0) _trim(store);
  }

  /// Writes the calls still in memory, stops timing calls and releases
  /// the table. Does nothing while stopped, and never throws.
  Future<void> stop() async {
    _generation++;
    final store = chronoSlot.store;
    _timer?.cancel();
    _timer = null;
    _isRecording.value = false;
    final calls = ChronoRecorder.instance.stop();
    if (store == null) return;
    chronoSlot.store = null;
    _write(store: store, calls: calls);
    _lastWarnings.clear();
    _flushes = 0;
    await _dispose(store);
  }

  static Future<void> _dispose(ChronoStore store) async {
    try {
      await store.dispose();
    } on Object catch (failure, stackTrace) {
      _warn(message: 'The table of the timings could not be released.', failure: failure, stackTrace: stackTrace);
    }
  }

  void _write({required ChronoStore store, required List<PendingCall> calls}) {
    try {
      store
        ..insert(calls)
        ..cap(_options.maxCalls);
    } on Object catch (failure, stackTrace) {
      _warn(
        message: 'The timings could not be written; they stop for this launch.',
        failure: failure,
        stackTrace: stackTrace,
      );
      unawaited(stop());
      return;
    }
    final dropped = ChronoRecorder.instance.pending.takeDropped();
    if (dropped > 0) {
      Logan.warning(
        message: '$dropped calls were not timed: more than $pendingCapacity calls came between two writes.',
        tag: logTag,
      );
    }
    calls.forEach(_warnIfSlow);
  }

  /// Whether [elapsed] since the last warning of a member is less than a
  /// minute; a clock set back gives a negative one, which does not count.
  static bool _isWithinAMinute(Duration elapsed) => !elapsed.isNegative && elapsed < const Duration(minutes: 1);

  void _warnIfSlow(PendingCall call) {
    final threshold = call.isAsync ? _options.slowAsync : _options.slowSync;
    if (call.durationMicros < threshold.inMicroseconds) return;
    final now = clock.now();
    final last = _lastWarnings[call.member];
    if (last != null && _isWithinAMinute(now.difference(last))) return;
    _lastWarnings[call.member] = now;
    Logan.warning(
      message: 'Slow call ${call.member.service}.${call.member.method}.',
      tag: logTag,
      data: {
        'service': call.member.service,
        'method': call.member.method,
        'durationMs': call.durationMicros ~/ 1000,
        'isFailed': call.isFailed,
      },
    );
  }

  void _trim(ChronoStore store) {
    try {
      store.trim(before: clock.now().subtract(_options.effectiveKeepFor), max: _options.maxCalls);
    } on Object catch (failure, stackTrace) {
      _warn(message: 'The old timings could not be deleted.', failure: failure, stackTrace: stackTrace);
    }
  }

  static void _check(ChronoOptions options) {
    if (options.keepFor <= Duration.zero) {
      throw ChronoException(
        code: ChronoErrorCode.invalidOptions,
        message: 'keepFor is ${options.keepFor}: give a positive duration, 30 days at most.',
      );
    }
    if (options.maxCalls < 1) {
      throw ChronoException(
        code: ChronoErrorCode.invalidOptions,
        message: 'maxCalls is ${options.maxCalls}: give 1 or more.',
      );
    }
  }

  static void _warn({required String message, required Object failure, required StackTrace stackTrace}) =>
      Logan.warning(message: message, error: failure, stackTrace: stackTrace, tag: logTag);
}
