## 2.0.2

* Fixes the slow-call warnings after a clock set back: they are no longer muted until the clock catches up, and still come at most once per member and minute.
* Fixes `timings()` for a service or a method whose name holds a NUL character: two members such as `A\u0000B.C` and `A.B\u0000C` each get their own timing instead of one merged.

## 2.0.1

* Requires `fiber_log` 4.0.0 and `fiber_database` 2.0.1 or later, their latest versions. The timings and their API are unchanged.

## 2.0.0

### Breaking changes

* `ChronoOptions`, `DeviceSnapshot`, `ServiceCallId`, `CallTree`, `MethodTiming`, `ServiceCall` and `CallQuery` take the equality of `fiber_parity` 2.0.0, which differs from 1.x in three edge cases:
  * a map keyed by NaN compares its values: `{double.nan: 1}` no longer equals `{double.nan: 2}`;
  * a set or a map with an equality of its own, such as `Map.identity()` or a `SplayTreeSet` with a comparator, is compared by its contents, never by its own `contains`;
  * an `int` equals a `double` only when the `double` holds exactly that `int`.

  The fields of these classes are typed, so only a collection built by the caller with an equality of its own can compare differently. Code that does not build such collections has nothing to change.

### Dependencies

* Requires `fiber_database` 2.0.0 and `fiber_log` 3.4.0 or later, their latest versions: key rotations run one after the other, imports refuse values the tables cannot read back, and text matches handle lone surrogates and the NUL character. The timings and their API are unchanged.
* Requires `fiber_parity` 2.0.0, `fiber_observable` 3.0.4 and `sqlite3` 3.9.4 or later, their latest versions.

## 1.0.1

* Fixes a call still running across `ChronoEngine.stop` and `ChronoEngine.start`: it is no longer written into the new run, where it broke the unique key of the run and stopped the timings for the rest of the launch, or got a negative duration. A new run always gets a new number, even when started at the same instant.
* Fixes two `ChronoEngine.start` at once: the second waits for the first instead of opening a second table and a second timer that were never closed.
* Fixes `ChronoEngine.stop` asked while the start opens the table: the table is closed again and no call is timed.
* Fixes `ChronoOptions.maxCalls`: the oldest calls past it are deleted at each write, not only every 60 writes.

## 1.0.0

* Adds `ChronoRecorder`, the hot path that times each call in memory with the call it was made from, `ChronoMember`, `CallOrigin` and `FailedCall`, which tags an error with the call it went out of.
* Adds `DeviceSnapshot`, the device at the moment of a call (network, battery, heat, memory, storage, locale, system, model, app version), its enums, its JSON form (`toJson`, `DeviceSnapshot.fromJson`) and `DeviceSnapshots`, the current one.
* Adds `ChronoEngine`, which writes the calls to the encrypted table `chrono_calls` every 5 seconds and keeps them 30 days at most (`ChronoOptions.keepFor`, shortened to 30 days with a warning when longer) and `ChronoOptions.maxCalls` at most.
* Adds `CallSelection` and `CallQuery`, the reads and deletes of the calls by time, service, method, outcome, origin, duration and device context, with their `count`, their `timings` per member (`MethodTiming`) and the `CallTree` of a call.
* Adds `ChronoException` and `ChronoErrorCode`.
