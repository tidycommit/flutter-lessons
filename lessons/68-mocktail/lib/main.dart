import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
