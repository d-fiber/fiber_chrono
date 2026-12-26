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

/// The table, the records, the device context and the hot path of the
/// timings of the service calls of a Flutter app.
///
/// An app does not import it: `fiber_services` times every call of a
/// service on its own and gives the reads through `Chrono`, and `fiber_app`
/// writes its own measures through `fiber_app_chrono`. Both build on this
/// package, which holds what they share:
///
/// - `ChronoRecorder`, the hot path: each call timed in memory, with the
///   call it was made from and the `DeviceSnapshot` of the moment.
/// - `ChronoEngine`, which writes those calls to the encrypted table
///   `chrono_calls` every few seconds, and keeps them 30 days at most.
/// - `CallSelection`, the reads and deletes of the calls by time, member,
///   outcome and device context, and `CallAtKey`, the call of one id.
///
/// ```dart
/// await ChronoEngine.instance.start();
/// const member = ChronoMember(service: 'CartService', method: 'load');
/// await ChronoRecorder.instance.future(member: member, call: loadCart);
/// ChronoEngine.instance.flush();
/// final calls = CallSelection(const CallQuery(limit: 10)).value;
/// ```
library;

export 'package:fiber_chrono/src/chrono_engine.dart';
export 'package:fiber_chrono/src/chrono_options.dart';
export 'package:fiber_chrono/src/context/device_snapshot.dart';
export 'package:fiber_chrono/src/context/device_snapshots.dart';
export 'package:fiber_chrono/src/context/snapshot_battery.dart';
export 'package:fiber_chrono/src/context/snapshot_memory_pressure.dart';
export 'package:fiber_chrono/src/context/snapshot_network.dart';
export 'package:fiber_chrono/src/context/snapshot_reachability.dart';
export 'package:fiber_chrono/src/context/snapshot_thermal.dart';
export 'package:fiber_chrono/src/errors/chrono_error_code.dart';
export 'package:fiber_chrono/src/errors/chrono_exception.dart';
export 'package:fiber_chrono/src/model/call_tree.dart';
export 'package:fiber_chrono/src/model/method_timing.dart';
export 'package:fiber_chrono/src/model/service_call.dart';
export 'package:fiber_chrono/src/model/service_call_id.dart';
export 'package:fiber_chrono/src/query/call_order.dart';
export 'package:fiber_chrono/src/query/call_query.dart';
export 'package:fiber_chrono/src/read/call_at_key.dart';
export 'package:fiber_chrono/src/read/call_selection.dart';
export 'package:fiber_chrono/src/read/chrono_observable.dart';
export 'package:fiber_chrono/src/recorder/call_origin.dart';
export 'package:fiber_chrono/src/recorder/chrono_member.dart';
export 'package:fiber_chrono/src/recorder/chrono_recorder.dart';
export 'package:fiber_chrono/src/recorder/failed_call.dart';
export 'package:fiber_chrono/src/store/chrono_slot.dart';
