import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
