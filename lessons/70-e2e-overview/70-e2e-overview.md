# Lesson 70: End-to-end UI flows

**Date:** Nov 29, 2026

End-to-end (E2E) tests drive the real app the way a person would: launch it, tap a button, type text, and check what appears. Flutter's integration_test package lets you write those flows in Dart, and some teams use YAML-based device drivers instead. Either way the idea is the same: a short script of user steps ending in an assertion.

E2E tests are slower and flakier than unit or widget tests, so keep only a few for your most critical paths, like sign-in or checkout. Put login and setup in a reusable helper so each flow stays short, and remember a widget test is not an E2E test: it runs in a fake test environment, not the full app on a device. This demo only shows the sketches, so nothing needs installing and no E2E tool runs.

## Key points

- End-to-end (E2E) tests drive the real app like a user: launch, tap, type, then assert on what appears.
- Flutter's `integration_test` package writes those flows in Dart. Some teams use YAML-based device drivers instead.
- E2E is slower and flakier than unit or widget tests, so keep only a few for critical paths like sign-in or checkout.
- Share login and setup as a reusable helper or subflow so each flow stays short.
- A widget test is not an E2E test: it runs in a fake test environment, not the full app on a device.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: E2eLesson()));

class E2eLesson extends StatelessWidget {
  const E2eLesson({super.key});

  static const yamlFlow = '''appId: com.example.flutter_lessons
---
- launchApp
- tapOn: "Fetch posts"
- assertVisible: "Alpha"''';

  static const dartFlow = '''testWidgets('fetch posts', (tester) async {
  app.main();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Fetch posts'));
  await tester.pumpAndSettle();
  expect(find.text('Alpha'), findsOneWidget);
});''';

  @override
  Widget build(BuildContext context) {
    final mono = const TextStyle(fontFamily: 'monospace', fontSize: 12);
    return Scaffold(
      appBar: AppBar(title: const Text('E2E flows')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('YAML-style flow', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: SelectableText(yamlFlow, style: mono),
          ),
          const SizedBox(height: 16),
          Text('integration_test (Dart)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: SelectableText(dartFlow, style: mono),
          ),
          const SizedBox(height: 16),
          const Text('Few critical paths. Share login as a helper. Most tests stay unit/widget.'),
        ],
      ),
    );
  }
}
```

## On screen

An AppBar titled "E2E flows". Below it a heading "YAML-style flow" over a grey monospace box with the launchApp / tapOn "Fetch posts" / assertVisible "Alpha" steps. Then a heading "integration_test (Dart)" over a second grey box with the testWidgets sketch. At the bottom a note: few critical paths, share login as a helper, keep most tests unit/widget. The code boxes are selectable text; nothing else is tappable.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `E2eLesson` as home.
- `E2eLesson`'s AppBar keeps `title: const Text('E2E flows')` and gets `actions: const [LessonInfoButton(lessonId: 70)]`. `E2eLesson`, `yamlFlow` and `dartFlow` keep the snippet's names and text. The `mono` style is declared `const mono = TextStyle(...)` instead of `final mono = const TextStyle(...)`, and the two `SelectableText` boxes are `const`; the look is the same. No E2E tool runs and no `integration_test` dependency is added.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 70,
  title: 'End-to-end UI flows',
  notesAsset: '70-e2e-overview.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: E2eLesson());

void main() => runApp(lessonApp);

class E2eLesson extends StatelessWidget {
  const E2eLesson({super.key});

  static const yamlFlow = '''appId: com.example.flutter_lessons
---
- launchApp
- tapOn: "Fetch posts"
- assertVisible: "Alpha"''';

  static const dartFlow = '''testWidgets('fetch posts', (tester) async {
  app.main();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Fetch posts'));
  await tester.pumpAndSettle();
  expect(find.text('Alpha'), findsOneWidget);
});''';

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    return Scaffold(
      appBar: AppBar(
        title: const Text('E2E flows'),
        actions: const [LessonInfoButton(lessonId: 70)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'YAML-style flow',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const SelectableText(yamlFlow, style: mono),
          ),
          const SizedBox(height: 16),
          Text(
            'integration_test (Dart)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const SelectableText(dartFlow, style: mono),
          ),
          const SizedBox(height: 16),
          const Text(
            'Few critical paths. Share login as a helper. Most tests stay unit/widget.',
          ),
        ],
      ),
    );
  }
}
```
