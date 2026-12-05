import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 71,
  title: 'Design-system checklist',
  notesAsset: '71-design-system-checklist.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: UiChecklist());

void main() => runApp(lessonApp);

class UiChecklist extends StatefulWidget {
  const UiChecklist({super.key});

  @override
  State<UiChecklist> createState() => _UiChecklistState();
}

class _UiChecklistState extends State<UiChecklist> {
  static const items = [
    'Uses shared button/field wrappers',
    'Colors/spacing from tokens or theme',
    'Errors via alert pattern; success via toast',
    'Semantics labels on icon-only controls',
    'Layout checked at compact + expanded widths',
  ];
  final checked = List<bool>.filled(items.length, false);

  @override
  Widget build(BuildContext context) {
    final done = checked.where((c) => c).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('UI checklist'),
        actions: const [LessonInfoButton(lessonId: 71)],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => SwitchListTile(
                title: Text(items[i]),
                value: checked[i],
                onChanged: (v) => setState(() => checked[i] = v),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('$done of ${items.length} done'),
          ),
        ],
      ),
    );
  }
}
