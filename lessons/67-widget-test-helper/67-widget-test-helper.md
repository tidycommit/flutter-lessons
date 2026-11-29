# Lesson 67: Widget test pump helper

**Date:** Nov 26, 2026

Every widget test needs the same boilerplate: a MaterialApp, a Scaffold, maybe a Theme. If you retype it in each test, the tests get noisy and hard to change. Write one helper, testApp, that wraps any widget in the app shell, and call pumpWidget(testApp(child)) everywhere. If your widget reads Riverpod providers, add a ProviderScope inside the helper too.

Then test what the user can see and do: find.text to look for words, tester.tap to press things, and await tester.pumpAndSettle() to let animations and rebuilds finish. Avoid poking at private state fields, because a good test should keep passing when you refactor the inside. No new packages: flutter_test ships with the Flutter SDK.

## Key points

- Widget tests should pump a helper that wraps the widget in `MaterialApp` + `Theme` (and `ProviderScope` if needed) so every test doesn't repeat boilerplate.
- Call `pumpWidget(testApp(child))`, then assert with `find.text` and `tester.tap`.
- `await tester.pumpAndSettle()` lets animations and rebuilds finish.
- Test behavior, not private state fields.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: WidgetTestsLesson()));

class WidgetTestsLesson extends StatelessWidget {
  const WidgetTestsLesson({super.key});

  static const helperSource = '''Widget testApp(Widget child) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(body: child),
  );
}''';

  static const testSource = '''testWidgets('counter increments', (tester) async {
  await tester.pumpWidget(testApp(const SampleCounter()));
  expect(find.text('Taps: 0'), findsOneWidget);
  await tester.tap(find.text('Tap me'));
  await tester.pumpAndSettle();
  expect(find.text('Taps: 1'), findsOneWidget);
});''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Widget tests')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('The helper', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Code(helperSource),
          const SizedBox(height: 16),
          Text('Sample widget under test',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Card(child: Padding(padding: EdgeInsets.all(12), child: SampleCounter())),
          const SizedBox(height: 16),
          Text('The test', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Code(testSource),
        ],
      ),
    );
  }
}

class SampleCounter extends StatefulWidget {
  const SampleCounter({super.key});
  @override
  State<SampleCounter> createState() => _SampleCounterState();
}

class _SampleCounterState extends State<SampleCounter> {
  int _taps = 0;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Taps: $_taps'),
        FilledButton(
          onPressed: () => setState(() => _taps++),
          child: const Text('Tap me'),
        ),
      ],
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade200,
      child: Text(text,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
    );
  }
}
```

## On screen

An AppBar titled "Widget tests". Below it, a scrolling page with three sections: "The helper" (a grey box showing the testApp source), "Sample widget under test" (a card with "Taps: 0" on the left and a "Tap me" button on the right; each tap raises the count), and "The test" (a grey box showing a full testWidgets example).

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `WidgetTestsLesson` as home.
- `WidgetTestsLesson`'s AppBar keeps `title: const Text('Widget tests')` and gets `actions: const [LessonInfoButton(lessonId: 67)]`. `WidgetTestsLesson`, `SampleCounter`, and `_Code` keep the snippet's names and behavior. A top-level `testApp` helper, matching the source shown on screen, is also in `lib/main.dart` so the lesson's tests can pump it.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 67,
  title: 'Widget test pump helper',
  notesAsset: '67-widget-test-helper.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: WidgetTestsLesson());

void main() => runApp(lessonApp);

Widget testApp(Widget child) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(body: child),
  );
}

class WidgetTestsLesson extends StatelessWidget {
  const WidgetTestsLesson({super.key});

  static const helperSource = '''Widget testApp(Widget child) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(body: child),
  );
}''';

  static const testSource =
      '''testWidgets('counter increments', (tester) async {
  await tester.pumpWidget(testApp(const SampleCounter()));
  expect(find.text('Taps: 0'), findsOneWidget);
  await tester.tap(find.text('Tap me'));
  await tester.pumpAndSettle();
  expect(find.text('Taps: 1'), findsOneWidget);
});''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget tests'),
        actions: const [LessonInfoButton(lessonId: 67)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('The helper', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Code(helperSource),
          const SizedBox(height: 16),
          Text(
            'Sample widget under test',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(padding: EdgeInsets.all(12), child: SampleCounter()),
          ),
          const SizedBox(height: 16),
          Text('The test', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Code(testSource),
        ],
      ),
    );
  }
}

class SampleCounter extends StatefulWidget {
  const SampleCounter({super.key});
  @override
  State<SampleCounter> createState() => _SampleCounterState();
}

class _SampleCounterState extends State<SampleCounter> {
  int _taps = 0;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Taps: $_taps'),
        FilledButton(
          onPressed: () => setState(() => _taps++),
          child: const Text('Tap me'),
        ),
      ],
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade200,
      child: Text(
        text,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }
}
```
