import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
