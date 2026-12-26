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
import 'package:material_ui/material_ui.dart';

/// A screen that times a call through the recorder on each tap, writes it,
/// and lists the calls kept.
final class RecorderPage extends StatelessWidget {
  static const ChronoMember _member = ChronoMember(service: 'ExampleService', method: 'sum');

  /// The screen of the recorder.
  const RecorderPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recorder')),
    body: StreamBuilder<List<ServiceCall>>(
      stream: CallSelection(const CallQuery(limit: 20)).stream,
      builder: (_, snapshot) => ListView(
        children: (snapshot.data ?? const <ServiceCall>[])
            .map(
              (call) => ListTile(
                title: Text('${call.service}.${call.method}'),
                subtitle: Text('${call.duration.inMicroseconds} µs'),
              ),
            )
            .toList(),
      ),
    ),
    floatingActionButton: const FloatingActionButton(
      tooltip: 'Time a call',
      onPressed: _timeCall,
      child: Icon(Icons.add),
    ),
  );

  static void _timeCall() {
    ChronoRecorder.instance.sync(member: _member, call: () => List.generate(1000, (index) => index).length);
    ChronoEngine.instance.flush();
  }
}
