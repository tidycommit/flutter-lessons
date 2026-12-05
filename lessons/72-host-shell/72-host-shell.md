# Lesson 72: Host shell responsibilities

**Date:** Dec 1, 2026

In a bigger app, it helps to know who owns what. The host shell is the outer layer: it owns the theme, the auth session, the root router, the tab chrome, global logging, and dependency overrides. Features sit inside it and own only their own screens and feature routes. When every layer sticks to its job, you can change the theme or the login flow in one place without touching each feature.

One rule follows from this: in production, a feature should not create its own MaterialApp. Only the host shell does. (Lessons wrap demos in a MaterialApp purely so each one runs on its own.) This demo draws the idea as a diagram: a shell box holding Feature A and Feature B cards. Tap any box to see a short list of what that layer owns. Nothing to install: this lesson needs no `flutter pub add` command.

## Key points

- The host shell owns the theme, the auth session, the root router, the tab chrome, global logging, and dependency overrides.
- Features own only their own screens and feature routes.
- In production a feature should not create its own `MaterialApp`; only the host shell does. Lessons wrap demos in one only so each runs on its own.
- When every layer sticks to its job, you can change the theme or the login flow in one place without touching each feature.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: HostShell()));

class HostShell extends StatelessWidget {
  const HostShell({super.key});

  void _open(BuildContext context, String title, List<String> owns) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Owns:'),
              for (final item in owns) ListTile(title: Text(item)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box(BuildContext context, String title, List<String> owns) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(context, title, owns),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Host shell')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _box(context, 'Host shell', const [
                'Theme',
                'Auth session',
                'Root router',
                'Tab chrome',
                'Global logging',
                'Dependency overrides',
              ]),
              _box(context, 'Feature A', const [
                'Its screens',
                'Its feature routes',
              ]),
              _box(context, 'Feature B', const [
                'Its screens',
                'Its feature routes',
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
```

## On screen

An AppBar titled "Host shell". Below it a rounded outlined box (the shell) containing three cards: "Host shell", "Feature A" and "Feature B", each with a chevron. Tapping a card pushes a short page titled with that card's name and an "Owns:" list: the shell lists theme, auth session, root router, tab chrome, global logging and dependency overrides; each feature lists its screens and its feature routes. Back returns to the diagram.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `HostShell` as home.
- `HostShell`'s AppBar keeps `title: const Text('Host shell')` and gets `actions: const [LessonInfoButton(lessonId: 72)]`. The pushed "Owns:" pages keep their snippet AppBar and its back arrow, with no info action. `_open` and `_box` keep the snippet's code. The `owns` lists are `const` list literals passed to non-const helper calls.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 72,
  title: 'Host shell responsibilities',
  notesAsset: '72-host-shell.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: HostShell());

void main() => runApp(lessonApp);

class HostShell extends StatelessWidget {
  const HostShell({super.key});

  void _open(BuildContext context, String title, List<String> owns) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Owns:'),
              for (final item in owns) ListTile(title: Text(item)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box(BuildContext context, String title, List<String> owns) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(context, title, owns),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Host shell'),
        actions: const [LessonInfoButton(lessonId: 72)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _box(context, 'Host shell', const [
                'Theme',
                'Auth session',
                'Root router',
                'Tab chrome',
                'Global logging',
                'Dependency overrides',
              ]),
              _box(context, 'Feature A', const [
                'Its screens',
                'Its feature routes',
              ]),
              _box(context, 'Feature B', const [
                'Its screens',
                'Its feature routes',
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
```
