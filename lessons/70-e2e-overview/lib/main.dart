import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
