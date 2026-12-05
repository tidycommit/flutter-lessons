import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
