## 1.0.0

* Adds `ChronoRecorder`, the hot path that times each call in memory with the call it was made from, `ChronoMember`, `CallOrigin` and `FailedCall`, which tags an error with the call it went out of.
* Adds `DeviceSnapshot`, the device at the moment of a call (network, battery, heat, memory, storage, locale, system, model, app version), its enums, its JSON form (`toJson`, `DeviceSnapshot.fromJson`) and `DeviceSnapshots`, the current one.
* Adds `ChronoEngine`, which writes the calls to the encrypted table `chrono_calls` every 5 seconds and keeps them 30 days at most (`ChronoOptions.keepFor`, shortened to 30 days with a warning when longer) and `ChronoOptions.maxCalls` at most.
* Adds `CallSelection` and `CallQuery`, the reads and deletes of the calls by time, service, method, outcome, origin, duration and device context, with their `count`, their `timings` per member (`MethodTiming`) and the `CallTree` of a call.
* Adds `ChronoException` and `ChronoErrorCode`.
