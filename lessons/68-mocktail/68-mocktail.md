# Lesson 68: mocktail repository tests

**Date:** Nov 27, 2026

When a notifier or view model calls a repository, a unit test shouldn't hit a real database or network. Instead you make a mock: a fake copy of the repository that you control. With the mocktail package you write one line, class MockTodoRepository extends Mock implements TodoRepository {}, and then tell it what to answer: when(() => repo.fetch()).thenAnswer((_) async => [...]). No code generation is needed.

After the code under test runs, check that it talked to the mock the right way with verify(() => repo.fetch()).called(1). Mock interfaces (the repository), not UI widgets. Use registerFallbackValue only when a matcher like any() needs a sample of a custom type. Async stubs always use thenAnswer((_) async => ...).

This lesson needs `mocktail` as a dev dependency. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add dev:mocktail
```

## Key points

- Mock dependencies with `mocktail`: `class MockRepo extends Mock implements TodoRepository {}`, stub with `when(() => mock.fetch()).thenAnswer(...)`, and verify with `verify(() => mock.fetch()).called(1)`.
- Mock interfaces, not UI.
- `registerFallbackValue` only when needed for matchers.
- Async stubs use `thenAnswer((_) async => …)`.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: MocktailLesson()));

class MocktailLesson extends StatefulWidget {
  const MocktailLesson({super.key});
  @override
  State<MocktailLesson> createState() => _MocktailLessonState();
}

class _MocktailLessonState extends State<MocktailLesson> {
  static const testSource = '''class MockTodoRepository extends Mock
    implements TodoRepository {}

test('loads todos from the repo', () async {
  final repo = MockTodoRepository();
  when(() => repo.fetch())
      .thenAnswer((_) async => ['Buy milk', 'Walk dog']);

  final notifier = TodoNotifier(repo);
  await notifier.load();

  expect(notifier.items, ['Buy milk', 'Walk dog']);
  verify(() => repo.fetch()).called(1);
});''';

  String _result = 'Press "Run scenario" to simulate the test.';
  bool _pass = true;

  void _run() {
    setState(() {
      _pass = !_pass;
      _result = _pass
          ? 'PASS: fetch() called once, 2 items loaded'
          : 'FAIL: expected fetch() once, was called 0 times';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('mocktail')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Unit test with a mock repo',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade200,
            child: const Text(testSource,
                style: TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _run, child: const Text('Run scenario')),
          const SizedBox(height: 12),
          Text(_result,
              style: TextStyle(
                  color: _pass ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
```

## On screen

An AppBar titled "mocktail". Below it a heading "Unit test with a mock repo" and a grey monospace box showing the full test (MockTodoRepository, when/thenAnswer, verify). Under that a "Run scenario" button and a status line. Each tap toggles the narrated result between a green "PASS: fetch() called once, 2 items loaded" and a red "FAIL: expected fetch() once, was called 0 times".

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `MocktailLesson` as home.
- `MocktailLesson`'s AppBar keeps `title: const Text('mocktail')` and gets `actions: const [LessonInfoButton(lessonId: 68)]`. `MocktailLesson` keeps the snippet's names and behavior. `TodoRepository` and `TodoNotifier` also live in `lib/main.dart` so the lesson's tests can run the unit test shown on screen with a real `mocktail` mock.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 68,
  title: 'mocktail repository tests',
  notesAsset: '68-mocktail.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: MocktailLesson());

void main() => runApp(lessonApp);

abstract class TodoRepository {
  Future<List<String>> fetch();
}

class TodoNotifier {
  TodoNotifier(this.repo);
  final TodoRepository repo;
  List<String> items = [];

  Future<void> load() async {
    items = await repo.fetch();
  }
}

class MocktailLesson extends StatefulWidget {
  const MocktailLesson({super.key});
  @override
  State<MocktailLesson> createState() => _MocktailLessonState();
}

class _MocktailLessonState extends State<MocktailLesson> {
  static const testSource = '''class MockTodoRepository extends Mock
    implements TodoRepository {}

test('loads todos from the repo', () async {
  final repo = MockTodoRepository();
  when(() => repo.fetch())
      .thenAnswer((_) async => ['Buy milk', 'Walk dog']);

  final notifier = TodoNotifier(repo);
  await notifier.load();

  expect(notifier.items, ['Buy milk', 'Walk dog']);
  verify(() => repo.fetch()).called(1);
});''';

  String _result = 'Press "Run scenario" to simulate the test.';
  bool _pass = true;

  void _run() {
    setState(() {
      _pass = !_pass;
      _result = _pass
          ? 'PASS: fetch() called once, 2 items loaded'
          : 'FAIL: expected fetch() once, was called 0 times';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('mocktail'),
        actions: const [LessonInfoButton(lessonId: 68)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Unit test with a mock repo',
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
          FilledButton(onPressed: _run, child: const Text('Run scenario')),
          const SizedBox(height: 12),
          Text(
            _result,
            style: TextStyle(
              color: _pass ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
```
