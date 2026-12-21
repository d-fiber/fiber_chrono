<h1 align="center">fiber_services_chrono</h1>

<p align="center">
  <strong>Automatic timing of the service calls of a Flutter app, read and deleted by time, member, outcome and device context.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_chrono"><img src="https://img.shields.io/pub/v/fiber_services_chrono.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_chrono/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_chrono/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_services_chrono/score"><img src="https://img.shields.io/pub/points/fiber_services_chrono" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_services_chrono/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/services/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/services/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_chrono">All the fiber_chrono packages</a>
</p>

`fiber_services` times every call of a service on its own, with no code in the service, and starts the timings with the services. This package gives the services `Chrono`: the calls between two dates, after or before a date, of a service or a method, the slowest, the failed, the offline ones, the timings per method (p50, p95, p99), the tree of a call, and their deletion. The calls stay on the device, encrypted, 30 days at most.

## Installation

```sh
flutter pub add fiber_services_chrono
```

## Quick start

```dart
final slowest = Chrono.instance.slowest(10).value;
Chrono.instance.ofService('CartService').timings.stream.listen(showTimings);
Chrono.instance.before(DateTime.now().subtract(const Duration(days: 7))).delete();
final image = Chrono.instance.measure(name: 'resize_photo', run: () => resize(photo));
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_chrono/blob/main/services/example/lib/main.dart) for a small screen built on it.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_chrono/blob/main/LICENSE).
