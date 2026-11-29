import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 65,
  title: 'Logging without print',
  notesAsset: '65-logging.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: AppLogDemo());

void main() => runApp(lessonApp);

enum LogLevel { debug, info, error }

class AppLog {
  static final ValueNotifier<List<String>> lines = ValueNotifier(<String>[]);

  static void debug(String tag, String message) =>
      _write(LogLevel.debug, tag, message);
  static void info(String tag, String message) =>
      _write(LogLevel.info, tag, message);
  static void error(String tag, String message) =>
      _write(LogLevel.error, tag, message);

  static void _write(LogLevel level, String tag, String message) {
    final line = '[${level.name.toUpperCase()}] $tag: $message';
    debugPrint(line); // swap for a real logger later
    lines.value = [...lines.value, line];
  }
}

class AppLogDemo extends StatelessWidget {
  const AppLogDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AppLog'),
        actions: const [LessonInfoButton(lessonId: 65)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => AppLog.debug('Auth', 'token refreshed'),
                  child: const Text('Debug'),
                ),
                FilledButton(
                  onPressed: () => AppLog.info('NotesRepo', 'fetched 3 items'),
                  child: const Text('Info'),
                ),
                FilledButton(
                  onPressed: () => AppLog.error('Sync', 'timeout'),
                  child: const Text('Error'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<List<String>>(
              valueListenable: AppLog.lines,
              builder: (context, lines, _) => ListView(
                children: [
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 2,
                      ),
                      child: Text(
                        l,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
