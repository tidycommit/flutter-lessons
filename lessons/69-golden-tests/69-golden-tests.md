# Lesson 69: Golden tests idea

**Date:** Nov 28, 2026

A golden test renders a widget and compares its pixels to an image checked into your project. If someone accidentally changes a color, padding, or font, the test fails and shows you the difference. It is a cheap way to catch visual changes that normal assertions miss.

Goldens are fragile across platforms because fonts and rendering differ a little between operating systems, so run them in CI on one OS (often Linux). Always use the same theme, fonts, and locale. Regenerate images only on purpose with flutter test --update-goldens, and review golden diffs in pull requests like code. No new package is needed for the demo; the test API is matchesGoldenFile.

## Key points

- A golden test renders a widget and compares pixels to a checked-in image with `matchesGoldenFile`.
- Use the same theme, fonts, and locale every run.
- Goldens are fragile across platforms, so CI should use one OS (often Linux). Regenerate images only on purpose with `flutter test --update-goldens`.
- Review golden diffs in PRs like code.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: GoldensLesson()));

class MyCard extends StatelessWidget {
  const MyCard({super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.star, color: Colors.amber),
            SizedBox(width: 8),
            Text('Fixed card'),
          ],
        ),
      ),
    );
  }
}

class GoldensLesson extends StatelessWidget {
  const GoldensLesson({super.key});

  static const testSource = '''testWidgets('MyCard looks the same', (tester) async {
  await tester.pumpWidget(
    const MaterialApp(home: Scaffold(body: Center(child: MyCard()))),
  );
  await expectLater(
    find.byType(MyCard),
    matchesGoldenFile('goldens/my_card.png'),
  );
});

// flutter test --update-goldens''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Goldens')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('The widget under test',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Center(child: MyCard()),
          const SizedBox(height: 16),
          Text('The golden test',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const Text(testSource,
                style: TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
          const SizedBox(height: 16),
          const Text('Same theme, fonts, and locale every run. Review golden diffs in PRs.'),
        ],
      ),
    );
  }
}
```

## On screen

An AppBar titled "Goldens". Below it a heading "The widget under test" with a centered card showing an amber star and the text "Fixed card". Then a heading "The golden test" over a grey monospace box with the testWidgets snippet, expectLater, matchesGoldenFile and the --update-goldens command. At the bottom a note about using the same theme, fonts, and locale every run. Nothing is tappable.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `GoldensLesson` as home.
- `GoldensLesson`'s AppBar keeps `title: const Text('Goldens')` and gets `actions: const [LessonInfoButton(lessonId: 69)]`. `MyCard` and `GoldensLesson` keep the snippet's names and behavior. This lesson does not check in a golden image; it shows a live `MyCard` and the test API in the notes.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 69,
  title: 'Golden tests idea',
  notesAsset: '69-golden-tests.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: GoldensLesson());

void main() => runApp(lessonApp);

class MyCard extends StatelessWidget {
  const MyCard({super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.star, color: Colors.amber),
            SizedBox(width: 8),
            Text('Fixed card'),
          ],
        ),
      ),
    );
  }
}

class GoldensLesson extends StatelessWidget {
  const GoldensLesson({super.key});

  static const testSource =
      '''testWidgets('MyCard looks the same', (tester) async {
  await tester.pumpWidget(
    const MaterialApp(home: Scaffold(body: Center(child: MyCard()))),
  );
  await expectLater(
    find.byType(MyCard),
    matchesGoldenFile('goldens/my_card.png'),
  );
});

// flutter test --update-goldens''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Goldens'),
        actions: const [LessonInfoButton(lessonId: 69)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'The widget under test',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Center(child: MyCard()),
          const SizedBox(height: 16),
          Text(
            'The golden test',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const Text(
              testSource,
              style: TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Same theme, fonts, and locale every run. Review golden diffs in PRs.',
          ),
        ],
      ),
    );
  }
}
```
