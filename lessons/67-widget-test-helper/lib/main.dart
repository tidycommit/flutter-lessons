import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
