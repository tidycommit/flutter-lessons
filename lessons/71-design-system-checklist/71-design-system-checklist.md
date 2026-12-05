# Lesson 71: Design-system checklist

**Date:** Nov 30, 2026

Before you merge UI work, it helps to run through the same short checklist every time. A design system only works if people actually use it, and a checklist turns "I think I followed the rules" into five quick yes/no checks: shared button and field wrappers, colors and spacing from tokens or the theme, errors shown with the alert pattern and success with a toast, semantics labels on icon-only controls, and layout checked at compact and expanded widths.

This demo is that checklist as a screen. Each item is a SwitchListTile, and a counter at the bottom shows how many are done. The checks live in plain setState, so they reset when you leave the screen. Nothing needs installing: this lesson needs no `flutter pub add` command.

## Key points

- Run the same short checklist before you merge UI work: shared button and field wrappers, colors and spacing from tokens or the theme, errors with the alert pattern and success with a toast, semantics labels on icon-only controls, and layout checked at compact and expanded widths.
- Each item is a `SwitchListTile`, and a counter at the bottom shows how many are done.
- The checks live in plain `setState`, so they reset when you leave the screen.
- A design system only works if people use it; a checklist turns "I think I followed the rules" into five yes/no checks.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: UiChecklist()));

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
      appBar: AppBar(title: const Text('UI checklist')),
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
```

## On screen

An AppBar titled "UI checklist". Below it five switch rows, one per check, all off at first. Flipping a switch turns it on and updates the line at the bottom ("0 of 5 done" up to "5 of 5 done"). Leaving and returning resets everything.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `UiChecklist` as home.
- `UiChecklist`'s AppBar keeps `title: const Text('UI checklist')` and gets `actions: const [LessonInfoButton(lessonId: 71)]`. The state class, `items`, `checked` and the "N of 5 done" line keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
