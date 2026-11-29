# Lesson 65: Logging without print

**Date:** Nov 23, 2026

print is hard to filter, can't be switched off cleanly in release, and clutters test output. A tiny AppLog class gives you one import for all logging, with debug, info and error levels. Today it writes to debugPrint; later you can swap the inside for a real logger without touching any caller.

Always pass a tag so you can tell where a line came from: AppLog.info('NotesRepo', 'fetched 3 items'). One more habit: never log personal data such as emails, tokens or passwords. No new packages are needed.

## Key points

- Prefer a small `AppLog` façade (`debug` / `info` / `error`) over `print`. It writes to `debugPrint` today and can later swap to a real logger.
- One import for all logging. Include a tag: `AppLog.info('NotesRepo', 'fetched 3 items')`.
- Avoid logging personal data such as emails, tokens, or passwords.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: AppLogDemo()));

enum LogLevel { debug, info, error }

class AppLog {
  static final ValueNotifier<List<String>> lines = ValueNotifier(<String>[]);

  static void debug(String tag, String message) => _write(LogLevel.debug, tag, message);
  static void info(String tag, String message) => _write(LogLevel.info, tag, message);
  static void error(String tag, String message) => _write(LogLevel.error, tag, message);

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
      appBar: AppBar(title: const Text('AppLog')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: () => AppLog.debug('Auth', 'token refreshed'), child: const Text('Debug')),
                FilledButton(onPressed: () => AppLog.info('NotesRepo', 'fetched 3 items'), child: const Text('Info')),
                FilledButton(onPressed: () => AppLog.error('Sync', 'timeout'), child: const Text('Error')),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      child: Text(l, style: const TextStyle(fontFamily: 'monospace')),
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
```

## On screen

AppBar "AppLog". Under it a row of three buttons: Debug, Info, Error. Below is an empty log list. Each tap adds a line such as "[INFO] NotesRepo: fetched 3 items" to the list and also prints it to the debug console.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `AppLogDemo` as home.
- `AppLogDemo`'s AppBar keeps `title: const Text('AppLog')` and gets `actions: const [LessonInfoButton(lessonId: 65)]`. `LogLevel`, `AppLog`, and `AppLogDemo` keep the snippet's names and behavior. The `package:flutter/foundation.dart` import is omitted because `material.dart` already exports `debugPrint`.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
