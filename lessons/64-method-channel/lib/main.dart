import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 64,
  title: 'Method channels intro',
  notesAsset: '64-method-channel.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: MethodChannelDemo());

void main() => runApp(lessonApp);

abstract class DeviceInfoApi {
  Future<String> platformName();
}

class ChannelDeviceInfoApi implements DeviceInfoApi {
  ChannelDeviceInfoApi({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('lesson/device_info');
  final MethodChannel _channel;

  @override
  Future<String> platformName() async {
    final value = await _channel.invokeMethod<String>('getPlatform');
    return value ?? 'unknown';
  }
}

class FakeDeviceInfoApi implements DeviceInfoApi {
  @override
  Future<String> platformName() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return 'iOS (fake)';
  }
}

class MethodChannelDemo extends StatefulWidget {
  const MethodChannelDemo({super.key});
  @override
  State<MethodChannelDemo> createState() => _MethodChannelDemoState();
}

class _MethodChannelDemoState extends State<MethodChannelDemo> {
  // Swap for ChannelDeviceInfoApi() on a real device.
  final DeviceInfoApi _api = FakeDeviceInfoApi();
  String _text = 'Platform: ?';

  Future<void> _ask() async {
    final name = await _api.platformName();
    if (!mounted) return;
    setState(() => _text = 'Platform: $name');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MethodChannel'),
        actions: const [LessonInfoButton(lessonId: 64)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_text, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            FilledButton(onPressed: _ask, child: const Text('Ask platform')),
            const SizedBox(height: 8),
            const Text('FakeDeviceInfoApi (no native code)'),
          ],
        ),
      ),
    );
  }
}
