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

/// The measures `fiber_app` writes to the timings of the app, with no way
/// to read or delete them.
///
/// ```dart
/// final routes = ChronoWriter.instance.measure(name: 'build_routes', run: buildRoutes);
/// ```
///
/// A measure is timed only while the services run the timings; before, it
/// runs untimed.
final class ChronoWriter {
  /// The writer of the app.
  static final ChronoWriter instance = ChronoWriter();

  /// What [run] returns, timed as [scope].[name].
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
}
