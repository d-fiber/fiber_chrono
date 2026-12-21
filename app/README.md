<h1 align="center">fiber_app_chrono</h1>

<p align="center">
  <strong>The app side of the automatic timing of a Flutter app: measures written by fiber_app, which can neither read nor delete them.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_chrono"><img src="https://img.shields.io/pub/v/fiber_app_chrono.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_chrono/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_chrono/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_app_chrono/score"><img src="https://img.shields.io/pub/points/fiber_app_chrono" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_app_chrono/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/app/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_chrono/blob/main/app/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_chrono">All the fiber_chrono packages</a>
</p>

`fiber_app` uses it to time its own work. It only writes: the reads and the deletes belong to [fiber_services_chrono](https://pub.dev/packages/fiber_services_chrono). A measure taken while the timings are stopped runs untimed.

## Installation

```sh
flutter pub add fiber_app_chrono
```

## Quick start

```dart
ChronoWriter.instance.measure(name: 'build_routes', run: buildRoutes);
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_chrono/blob/main/app/example/lib/main.dart) for a small screen built on it.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_chrono/blob/main/LICENSE).
