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

import 'package:fiber_chrono/src/context/snapshot_battery.dart';
import 'package:fiber_chrono/src/context/snapshot_memory_pressure.dart';
import 'package:fiber_chrono/src/context/snapshot_network.dart';
import 'package:fiber_chrono/src/context/snapshot_reachability.dart';
import 'package:fiber_chrono/src/context/snapshot_thermal.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// The device as it was when a call was timed or a crash happened: its
/// network, its battery, its heat, its memory, its settings and the app.
///
/// It says why a call was slow or why the app crashed: offline, on a weak
/// mobile network, on a hot phone, with the battery saver on. A value the
/// platform does not report, or that nothing read yet, is `null`.
///
/// ```dart
/// final snapshot = call.context;
/// if (snapshot.reachability == SnapshotReachability.offline) showOfflineHint();
/// ```
@immutable
final class DeviceSnapshot with Parity {
  /// A device of which nothing is known.
  static const DeviceSnapshot unknown = DeviceSnapshot();

  /// How far the internet answered.
  final SnapshotReachability? reachability;

  /// The kind of network, on phones.
  final SnapshotNetwork? network;

  /// Whether the network counts the data it carries, such as a mobile plan.
  final bool? isMetered;

  /// The charge of the battery, from 0 to 100.
  final int? batteryLevel;

  /// Whether the device was charging.
  final SnapshotBattery? battery;

  /// Whether the battery saver was on.
  final bool? isPowerSaving;

  /// Whether the app was in the foreground.
  final bool? isForeground;

  /// How hot the device was.
  final SnapshotThermal? thermal;

  /// How short of memory the device was.
  final SnapshotMemoryPressure? memoryPressure;

  /// The memory left for apps, in bytes.
  final int? availableMemoryBytes;

  /// The free space of the storage, in bytes.
  final int? freeStorageBytes;

  /// The language and region of the app, such as `fr_FR`.
  final String? locale;

  /// The time zone of the device, such as `Europe/Paris`.
  final String? timeZone;

  /// The system, such as `iOS` or `Android`.
  final String? osName;

  /// The version of the system, such as `18.2`.
  final String? osVersion;

  /// The model of the device, such as `iPhone17,1`.
  final String? deviceModel;

  /// The version of the app, such as `2.4.0`.
  final String? appVersion;

  /// The build number of the app, such as `118`.
  final String? buildNumber;

  /// A device described by the values given, the others unknown.
  const DeviceSnapshot({
    this.reachability,
    this.network,
    this.isMetered,
    this.batteryLevel,
    this.battery,
    this.isPowerSaving,
    this.isForeground,
    this.thermal,
    this.memoryPressure,
    this.availableMemoryBytes,
    this.freeStorageBytes,
    this.locale,
    this.timeZone,
    this.osName,
    this.osVersion,
    this.deviceModel,
    this.appVersion,
    this.buildNumber,
  });

  /// The device [json] describes, as [toJson] wrote it: a key left out,
  /// of the wrong type or of an unknown name is unknown.
  ///
  /// ```dart
  /// final snapshot = DeviceSnapshot.fromJson(jsonDecode(line) as Map<String, Object?>);
  /// ```
  factory DeviceSnapshot.fromJson(Map<String, Object?> json) => DeviceSnapshot(
    reachability: _enumOf(values: SnapshotReachability.values, name: json['reachability']),
    network: _enumOf(values: SnapshotNetwork.values, name: json['network']),
    isMetered: _of<bool>(json['isMetered']),
    batteryLevel: _of<int>(json['batteryLevel']),
    battery: _enumOf(values: SnapshotBattery.values, name: json['battery']),
    isPowerSaving: _of<bool>(json['isPowerSaving']),
    isForeground: _of<bool>(json['isForeground']),
    thermal: _enumOf(values: SnapshotThermal.values, name: json['thermal']),
    memoryPressure: _enumOf(values: SnapshotMemoryPressure.values, name: json['memoryPressure']),
    availableMemoryBytes: _of<int>(json['availableMemoryBytes']),
    freeStorageBytes: _of<int>(json['freeStorageBytes']),
    locale: _of<String>(json['locale']),
    timeZone: _of<String>(json['timeZone']),
    osName: _of<String>(json['osName']),
    osVersion: _of<String>(json['osVersion']),
    deviceModel: _of<String>(json['deviceModel']),
    appVersion: _of<String>(json['appVersion']),
    buildNumber: _of<String>(json['buildNumber']),
  );

  /// Whether the internet did not answer: offline, or behind a captive
  /// network.
  bool get isOffline => reachability == SnapshotReachability.offline || reachability == SnapshotReachability.captive;

  /// The values known, by name, the enums by their name: what the native
  /// side keeps to write with a crash, read back by [DeviceSnapshot.fromJson].
  Map<String, Object> toJson() => {
    'reachability': ?reachability?.name,
    'network': ?network?.name,
    'isMetered': ?isMetered,
    'batteryLevel': ?batteryLevel,
    'battery': ?battery?.name,
    'isPowerSaving': ?isPowerSaving,
    'isForeground': ?isForeground,
    'thermal': ?thermal?.name,
    'memoryPressure': ?memoryPressure?.name,
    'availableMemoryBytes': ?availableMemoryBytes,
    'freeStorageBytes': ?freeStorageBytes,
    'locale': ?locale,
    'timeZone': ?timeZone,
    'osName': ?osName,
    'osVersion': ?osVersion,
    'deviceModel': ?deviceModel,
    'appVersion': ?appVersion,
    'buildNumber': ?buildNumber,
  };

  static T? _of<T>(Object? value) => value is T ? value : null;

  static T? _enumOf<T extends Enum>({required List<T> values, required Object? name}) => values.asNameMap()[name];

  @override
  void props(ParityProps props) => props
    ..value(name: 'reachability', value: reachability)
    ..value(name: 'network', value: network)
    ..value(name: 'isMetered', value: isMetered)
    ..value(name: 'batteryLevel', value: batteryLevel)
    ..value(name: 'battery', value: battery)
    ..value(name: 'isPowerSaving', value: isPowerSaving)
    ..value(name: 'isForeground', value: isForeground)
    ..value(name: 'thermal', value: thermal)
    ..value(name: 'memoryPressure', value: memoryPressure)
    ..value(name: 'availableMemoryBytes', value: availableMemoryBytes)
    ..value(name: 'freeStorageBytes', value: freeStorageBytes)
    ..value(name: 'locale', value: locale)
    ..value(name: 'timeZone', value: timeZone)
    ..value(name: 'osName', value: osName)
    ..value(name: 'osVersion', value: osVersion)
    ..value(name: 'deviceModel', value: deviceModel)
    ..value(name: 'appVersion', value: appVersion)
    ..value(name: 'buildNumber', value: buildNumber);
}
