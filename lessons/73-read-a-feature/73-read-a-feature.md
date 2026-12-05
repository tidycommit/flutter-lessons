# Lesson 73: How to read a feature package

**Date:** Dec 2, 2026

Opening an unfamiliar feature can feel like walking into a maze. A simple habit helps: read it in the same order every time. (1) Start with the routes, the router config that shows which screens exist. (2) Open the top-level screens those routes point to. (3) Look at the providers or notifiers that feed those screens. (4) Read the repositories and API code behind the providers. (5) Finish with the tests and fakes, which show how everything is meant to behave. Ignore generated files until you really need them.

This demo is a guided tour of the notes feature from lesson 61. It shows five buttons in order. Tap one and you get a page with a short paragraph and a small fake file tree. Nothing to install: this lesson needs no `flutter pub add` command.

## Key points

- Read an unfamiliar feature in the same order every time: (1) routes, (2) top-level screens, (3) providers or notifiers, (4) repositories and API code, (5) tests and fakes.
- The routes (router config) show which screens exist.
- The tests and fakes show how everything is meant to behave.
- Ignore generated files until you really need them.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: ReadAFeature()));

class FeatureStep {
  const FeatureStep(this.title, this.note, this.tree);
  final String title;
  final String note;
  final String tree;
}

const steps = <FeatureStep>[
  FeatureStep('1. Routes', 'Start at the router config. It lists every screen.',
      'feature_notes/\n  routes.dart  <- start here'),
  FeatureStep('2. Screens', 'Open the screens the routes point to.',
      'feature_notes/\n  presentation/\n    notes_list_screen.dart'),
  FeatureStep('3. Providers', 'See what state and logic feed the screens.',
      'feature_notes/\n  providers.dart'),
  FeatureStep('4. Repositories', 'Read where the data really comes from.',
      'feature_notes/\n  data/\n    notes_repository.dart'),
  FeatureStep('5. Tests and fakes', 'Tests show the expected behavior.',
      'test/\n  notes_repository_test.dart\n  fake_notes_repository.dart'),
];

class ReadAFeature extends StatelessWidget {
  const ReadAFeature({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Read a feature')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => StepPage(step: s)),
                ),
                child: Text(s.title),
              ),
            ),
        ],
      ),
    );
  }
}

class StepPage extends StatelessWidget {
  const StepPage({super.key, required this.step});
  final FeatureStep step;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(step.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(step.note),
            const SizedBox(height: 16),
            Text(step.tree, style: const TextStyle(fontFamily: 'monospace')),
          ],
        ),
      ),
    );
  }
}
```

## On screen

An AppBar titled "Read a feature" and five full-width buttons in order: "1. Routes", "2. Screens", "3. Providers", "4. Repositories", "5. Tests and fakes". Tapping one pushes a page titled with that step, showing a one-line paragraph and a small monospace file tree for the notes feature (for example routes.dart for step 1). Back returns to the list.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `ReadAFeature` as home.
- `ReadAFeature`'s AppBar keeps `title: const Text('Read a feature')` and gets `actions: const [LessonInfoButton(lessonId: 73)]`. Each `StepPage` keeps its snippet AppBar and back arrow, with no info action. `FeatureStep`, `steps` and `StepPage` keep the snippet's names and text. The file trees describe the notes feature from lesson 61.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 73,
  title: 'How to read a feature package',
  notesAsset: '73-read-a-feature.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: ReadAFeature());

void main() => runApp(lessonApp);

class FeatureStep {
  const FeatureStep(this.title, this.note, this.tree);
  final String title;
  final String note;
  final String tree;
}

const steps = <FeatureStep>[
  FeatureStep(
    '1. Routes',
    'Start at the router config. It lists every screen.',
    'feature_notes/\n  routes.dart  <- start here',
  ),
  FeatureStep(
    '2. Screens',
    'Open the screens the routes point to.',
    'feature_notes/\n  presentation/\n    notes_list_screen.dart',
  ),
  FeatureStep(
    '3. Providers',
    'See what state and logic feed the screens.',
    'feature_notes/\n  providers.dart',
  ),
  FeatureStep(
    '4. Repositories',
    'Read where the data really comes from.',
    'feature_notes/\n  data/\n    notes_repository.dart',
  ),
  FeatureStep(
    '5. Tests and fakes',
    'Tests show the expected behavior.',
    'test/\n  notes_repository_test.dart\n  fake_notes_repository.dart',
  ),
];

class ReadAFeature extends StatelessWidget {
  const ReadAFeature({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Read a feature'),
        actions: const [LessonInfoButton(lessonId: 73)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => StepPage(step: s)),
                ),
                child: Text(s.title),
              ),
            ),
        ],
      ),
    );
  }
}

class StepPage extends StatelessWidget {
  const StepPage({super.key, required this.step});
  final FeatureStep step;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(step.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(step.note),
            const SizedBox(height: 16),
            Text(step.tree, style: const TextStyle(fontFamily: 'monospace')),
          ],
        ),
      ),
    );
  }
}
```
