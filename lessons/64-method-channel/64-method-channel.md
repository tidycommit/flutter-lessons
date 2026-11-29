# Lesson 64: Method channels intro

**Date:** Nov 22, 2026

A MethodChannel lets Dart call platform code (Android/iOS) by name: invokeMethod('getPlatform') returns a Future with the answer. The channel name is just a unique string, so both sides must agree on it. Because it is easy to mistype method names, wrap the channel in a small Dart API class and let the rest of the app talk only to that class.

In this lesson the native side is faked in Dart so it runs on every platform. The UI depends on an abstract DeviceInfoApi; the real one uses the channel, the fake returns "iOS (fake)". Same idea as the fakes in lesson 63. No new packages are needed.

## Key points

- A `MethodChannel` calls from Dart into platform code (and back). The channel name is a unique string both sides must agree on.
- `invokeMethod('getPlatform')` returns a `Future` with the answer.
- Always define a Dart API façade and hide the channel. The rest of the app talks only to that class.
- This lesson simulates the native side with a Dart fake so it runs on every platform.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const MaterialApp(home: MethodChannelDemo()));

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
  final DeviceInfoApi _api = FakeDeviceInfoApi(); // swap for ChannelDeviceInfoApi() on a real device
  String _text = 'Platform: ?';

  Future<void> _ask() async {
    final name = await _api.platformName();
    if (!mounted) return;
    setState(() => _text = 'Platform: $name');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MethodChannel')),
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
```

## On screen

AppBar "MethodChannel". Centered text "Platform: ?", a "Ask platform" button, and a caption "FakeDeviceInfoApi (no native code)". Tapping the button waits about 0.3 s, then the text becomes "Platform: iOS (fake)".

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `MethodChannelDemo` as home.
- `MethodChannelDemo`'s AppBar keeps `title: const Text('MethodChannel')` and gets `actions: const [LessonInfoButton(lessonId: 64)]`. `DeviceInfoApi`, `ChannelDeviceInfoApi`, `FakeDeviceInfoApi`, and `MethodChannelDemo` keep the snippet's names and behavior. The UI uses `FakeDeviceInfoApi`, as in the snippet.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
