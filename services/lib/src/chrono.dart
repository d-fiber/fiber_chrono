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
import 'package:fiber_database/fiber_database.dart';
import 'package:sqlite3/common.dart';

/// The timings of the service calls: every call of a member of a service
/// timed on its own, with the call it was made from and the device of the
/// moment, kept on the device 30 days at most.
///
/// Nothing is written by hand: `fiber_services` times each call through the
/// code it generates, and starts the timings with the services. A service
/// reads them, to show a diagnostic screen or to clean them up:
///
/// ```dart
/// final slowest = Chrono.instance.slowest(10).value;
/// Chrono.instance.service('CartService').timings.stream.listen(showTimings);
/// Chrono.instance.offline.count.value;
/// Chrono.instance.before(DateTime.now().subtract(const Duration(days: 7))).delete();
/// ```
///
/// Each read is a [CallSelection]: `value` now, `stream` as calls are
/// written or deleted, `count`, `timings` per member and `delete`.
/// A time names an instant; a start is included and an end excluded, so
/// two ranges that meet never give a call twice.
///
/// Work that is not a call of a service is timed with [measure] and
/// [measureAsync].
///
/// Every read and delete throws a [ChronoException]: of code
/// `notInitialized` before the services start, `invalidQuery` for a query
/// that cannot run, and `unavailable` when the table cannot be read.
final class Chrono {
  /// The timings of the app.
  static final Chrono instance = Chrono();

  /// Whether calls are timed now, and as it changes.
  Observable<bool> get isRecording => ChronoEngine.instance.isRecording;

  /// Whether [initialize] has started the timings, and as it changes: the
  /// reads throw a [ChronoException] of code `notInitialized` while it is
  /// `false`, before [initialize], after [dispose], when the options turn
  /// the timings off, and after a write that failed.
  ///
  /// ```dart
  /// if (Chrono.instance.isInitialized.value) showTimings(Chrono.instance.all.timings.value);
  /// ```
  Observable<bool> get isInitialized => ChronoEngine.instance.isRecording;

  /// Every call kept, the latest first.
  CallSelection get all => where(const CallQuery());

  /// The [count] calls started last, the latest first.
  CallSelection latest(int count) => where(CallQuery(limit: count));

  /// The calls started from [start], included, to [end], excluded, the
  /// latest first.
  CallSelection between({required DateTime start, required DateTime end}) => where(CallQuery(from: start, to: end));

  /// The calls started at [time] or after, the latest first.
  CallSelection after(DateTime time) => where(CallQuery(from: time));

  /// The calls started before [time], excluded, the latest first.
  CallSelection before(DateTime time) => where(CallQuery(to: time));

  /// The calls of the contract [service], such as `CartService`, the latest
  /// first.
  CallSelection service(String service) => where(CallQuery(services: [service]));

  /// The calls of [service].[method], the latest first.
  CallSelection method({required String service, required String method}) =>
      where(CallQuery(services: [service], method: method));

  /// The [count] longest calls, the longest first.
  CallSelection slowest(int count) => where(CallQuery(order: CallOrder.slowestFirst, limit: count));

  /// The calls that threw, the latest first.
  CallSelection get failures => where(const CallQuery(isFailed: true));

  /// The calls made while the internet did not answer, the latest first.
  CallSelection get offline =>
      where(const CallQuery(reachabilities: [SnapshotReachability.offline, SnapshotReachability.captive]));

  /// The calls [query] selects.
  CallSelection where(CallQuery query) => CallSelection(query);

  /// The call [id], `null` when it is not kept, such as the call a crash
  /// went out of, and its `tree`, the call with every call it made, nested.
  ///
  /// ```dart
  /// final call = Chrono.instance.key(id).value;
  /// final tree = Chrono.instance.key(id).tree.value;
  /// ```
  CallAtKey key(ServiceCallId id) => CallAtKey(id);

  /// What [run] returns, timed as [scope].[name], such as work a service
  /// does outside its contract.
  ///
  /// ```dart
  /// final image = Chrono.instance.measure(name: 'resize_photo', run: () => resize(photo));
  /// ```
  T measure<T>({required String name, required T Function() run, String scope = 'app'}) => ChronoRecorder.instance.sync(
    member: ChronoMember(service: scope, method: name),
    call: run,
  );

  /// What the future of [run] completes with, timed as [scope].[name]
  /// until it completes.
  Future<T> measureAsync<T>({required String name, required Future<T> Function() run, String scope = 'app'}) =>
      ChronoRecorder.instance.future(
        member: ChronoMember(service: scope, method: name),
        call: run,
      );

  /// The value of [call], timed as [member]: what the generated code of
  /// `fiber_services` calls for each sync member of a contract.
  T timeCall<T>({required ChronoMember member, required T Function() call}) =>
      ChronoRecorder.instance.sync(member: member, call: call);

  /// The future of [call], timed as [member] until it completes: what the
  /// generated code calls for each future member of a contract.
  Future<T> timeFuture<T>({required ChronoMember member, required Future<T> Function() call}) =>
      ChronoRecorder.instance.future(member: member, call: call);

  /// The future of [call], timed as [member] as the first call of a new
  /// tree started from [origin]: the start of the services, or a job named
  /// [job].
  Future<T> timeRoot<T>({
    required ChronoMember member,
    required CallOrigin origin,
    required Future<T> Function() call,
    String? job,
  }) => ChronoRecorder.instance.future(member: member, call: call, origin: origin, job: job);

  /// Starts the timings, as [options] says: `fiber_services` calls it.
  ///
  /// [database] and [keys] replace the database file and the key store of
  /// the system, for a test. Throws a [ChronoException] of code
  /// `invalidOptions` for options out of their bounds.
  Future<void> initialize({
    ChronoOptions options = const ChronoOptions(),
    CommonDatabase? database,
    DatabaseKeyStore keys = const DatabaseKeyStore.secure(),
  }) => ChronoEngine.instance.start(options: options, database: database, keys: keys);

  /// Writes the calls timed since the last write, now, so that a read sees
  /// them: the timings write them every few seconds on their own.
  void flush() => ChronoEngine.instance.flush();

  /// Writes what is left, stops the timings and closes the table.
  Future<void> dispose() => ChronoEngine.instance.stop();
}
