# Lesson 81: Optimistic updates with rollback

**Date:** Dec 18, 2026

When a user taps a checkbox, the usual flow is to send the change to the server, wait for the answer, and only then update the screen. That wait can feel slow, even when the save almost always succeeds. An optimistic update flips this around: the app changes the UI right away, as if the save already worked, and saves in the background. The app feels instant, and if the save does fail, the app rolls back to the previous state and tells the user what happened.

The recipe has four steps: snapshot the old state, apply the change, await the save, then keep the change or roll back. Keeping a copy of the old state makes the rollback exact, because you restore exactly what was there instead of trying to undo the change by hand. While a save is still running, mark that item as pending and show it subtly, with a small spinner or faded text, so the user can see it is not confirmed yet. In Riverpod, a `Notifier` method like `toggleDone(id)` expresses the user's intent and holds this whole flow in one place. This demo uses a `FakeTasksApi` with a `failNext` flag, controlled by the "Fail next save" switch, so you can try the rollback whenever you like. To add Riverpod, run: flutter pub add flutter_riverpod.

## Key points

- Snapshot old state → apply change → await save → keep or roll back.
- Show pending items subtly (small spinner or faded text).
- On failure, restore the snapshot and show an error (SnackBar).
- `Notifier` methods express intent (`toggleDone(id)`).

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---- Model ----

class Task {
  const Task({
    required this.id,
    required this.title,
    this.done = false,
    this.pending = false,
  });

  final int id;
  final String title;
  final bool done;

  /// True while the save for this task is still in flight.
  final bool pending;

  Task copyWith({bool? done, bool? pending}) => Task(
    id: id,
    title: title,
    done: done ?? this.done,
    pending: pending ?? this.pending,
  );
}

// ---- Fake API with a controllable failure ----

class SaveFailed implements Exception {}

class FakeTasksApi {
  /// When true, the next save fails (and the flag resets).
  bool failNext = false;

  Future<void> save(int id, bool done) async {
    // Pretend this is a network request that takes about a second.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (failNext) {
      failNext = false;
      throw SaveFailed();
    }
  }
}

final tasksApiProvider = Provider<FakeTasksApi>((ref) => FakeTasksApi());

// ---- State ----

class TasksNotifier extends Notifier<List<Task>> {
  @override
  List<Task> build() => const [
    Task(id: 1, title: 'Buy groceries'),
    Task(id: 2, title: 'Write report'),
    Task(id: 3, title: 'Call plumber'),
  ];

  /// Optimistic update: change the UI first, then save, and roll back if
  /// the save fails. Throws [SaveFailed] after rolling back.
  Future<void> toggleDone(int id) async {
    // 1. Snapshot the old state so rollback is exact.
    final previous = state;
    final task = state.firstWhere((t) => t.id == id);
    if (task.pending) return; // ignore taps while this row is saving

    // 2. Apply the change right away and mark the row as saving.
    state = [
      for (final t in state)
        t.id == id ? t.copyWith(done: !t.done, pending: true) : t,
    ];

    try {
      // 3. Save in the background.
      await ref.read(tasksApiProvider).save(id, !task.done);
      // 4a. Success: keep the change and clear the pending mark.
      state = [
        for (final t in state) t.id == id ? t.copyWith(pending: false) : t,
      ];
    } catch (_) {
      // 4b. Failure: restore the snapshot exactly as it was.
      state = previous;
      rethrow;
    }
  }
}

final tasksProvider = NotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);

/// The "Fail next save" switch.
class FailNextNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    ref.read(tasksApiProvider).failNext = value;
    state = value;
  }
}

final failNextProvider = NotifierProvider<FailNextNotifier, bool>(
  FailNextNotifier.new,
);

// ---- UI ----

void main() => runApp(const ProviderScope(child: OptimisticApp()));

class OptimisticApp extends StatelessWidget {
  const OptimisticApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF673AB7)),
    home: const TasksScreen(),
  );
}

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, int id) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(tasksProvider.notifier).toggleDone(id);
    } on SaveFailed {
      // The API used up its "fail next" flag, so turn the switch off.
      ref.read(failNextProvider.notifier).set(false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save; change undone')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final failNext = ref.watch(failNextProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Optimistic UI')),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Fail next save'),
            subtitle: const Text('Make the next save fail to see a rollback'),
            value: failNext,
            onChanged: (v) => ref.read(failNextProvider.notifier).set(v),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                for (final task in tasks)
                  CheckboxListTile(
                    value: task.done,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Opacity(
                      opacity: task.pending ? 0.5 : 1,
                      child: Text(
                        task.title,
                        style: TextStyle(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    secondary: task.pending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onChanged: task.pending
                        ? null
                        : (_) => _toggle(context, ref, task.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

## On screen

The AppBar says "Optimistic UI". Below it is a "Fail next save" switch with the subtitle "Make the next save fail to see a rollback", switched off at first. Under a divider is a list of three tasks with checkboxes on the left: "Buy groceries", "Write report", and "Call plumber", all unchecked at first. Tapping a checkbox (or its row) checks it at once and strikes through the title; the row's text fades and a small spinner appears at the right end of that row for about a second while the fake API saves. When the save succeeds, the spinner disappears and the checkbox stays checked; tapping it again unchecks it the same way. A row ignores extra taps while it is saving. If you turn on "Fail next save" and then tap a checkbox, the checkbox still changes at once and the spinner shows, but after about a second the checkbox flips back to its old value, the switch turns itself off, and a SnackBar at the bottom reads "Could not save; change undone". The mockup shows this moment after a failed save on "Write report": "Buy groceries" is checked, "Write report" and "Call plumber" are unchecked, and the SnackBar is visible.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `TasksScreen` as home, so the snippet's `OptimisticApp` wrapper is not needed. The app uses the series' shared indigo theme instead of the snippet's purple seed.
- `TasksScreen`'s AppBar keeps `title: const Text('Optimistic UI')` and gets `actions: const [LessonInfoButton(lessonId: 81)]`. `Task`, `FakeTasksApi`, `TasksNotifier`, `FailNextNotifier` and `TasksScreen` keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
// ---- Model ----

class Task {
  const Task({
    required this.id,
    required this.title,
    this.done = false,
    this.pending = false,
  });

  final int id;
  final String title;
  final bool done;

  /// True while the save for this task is still in flight.
  final bool pending;

  Task copyWith({bool? done, bool? pending}) => Task(
    id: id,
    title: title,
    done: done ?? this.done,
    pending: pending ?? this.pending,
  );
}

// ---- Fake API with a controllable failure ----

class SaveFailed implements Exception {}

class FakeTasksApi {
  /// When true, the next save fails (and the flag resets).
  bool failNext = false;

  Future<void> save(int id, bool done) async {
    // Pretend this is a network request that takes about a second.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (failNext) {
      failNext = false;
      throw SaveFailed();
    }
  }
}

final tasksApiProvider = Provider<FakeTasksApi>((ref) => FakeTasksApi());

// ---- State ----

class TasksNotifier extends Notifier<List<Task>> {
  @override
  List<Task> build() => const [
    Task(id: 1, title: 'Buy groceries'),
    Task(id: 2, title: 'Write report'),
    Task(id: 3, title: 'Call plumber'),
  ];

  /// Optimistic update: change the UI first, then save, and roll back if
  /// the save fails. Throws [SaveFailed] after rolling back.
  Future<void> toggleDone(int id) async {
    // 1. Snapshot the old state so rollback is exact.
    final previous = state;
    final task = state.firstWhere((t) => t.id == id);
    if (task.pending) return; // ignore taps while this row is saving

    // 2. Apply the change right away and mark the row as saving.
    state = [
      for (final t in state)
        t.id == id ? t.copyWith(done: !t.done, pending: true) : t,
    ];

    try {
      // 3. Save in the background.
      await ref.read(tasksApiProvider).save(id, !task.done);
      // 4a. Success: keep the change and clear the pending mark.
      state = [
        for (final t in state) t.id == id ? t.copyWith(pending: false) : t,
      ];
    } catch (_) {
      // 4b. Failure: restore the snapshot exactly as it was.
      state = previous;
      rethrow;
    }
  }
}

final tasksProvider = NotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);

/// The "Fail next save" switch.
class FailNextNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    ref.read(tasksApiProvider).failNext = value;
    state = value;
  }
}

final failNextProvider = NotifierProvider<FailNextNotifier, bool>(
  FailNextNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 81,
  title: 'Optimistic updates with rollback',
  notesAsset: '81-optimistic-ui.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: TasksScreen()),
);

void main() => runApp(lessonApp);

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, int id) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(tasksProvider.notifier).toggleDone(id);
    } on SaveFailed {
      // The API used up its "fail next" flag, so turn the switch off.
      ref.read(failNextProvider.notifier).set(false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save; change undone')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final failNext = ref.watch(failNextProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Optimistic UI'),
        actions: const [LessonInfoButton(lessonId: 81)],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Fail next save'),
            subtitle: const Text('Make the next save fail to see a rollback'),
            value: failNext,
            onChanged: (v) => ref.read(failNextProvider.notifier).set(v),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                for (final task in tasks)
                  CheckboxListTile(
                    value: task.done,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Opacity(
                      opacity: task.pending ? 0.5 : 1,
                      child: Text(
                        task.title,
                        style: TextStyle(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    secondary: task.pending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onChanged: task.pending
                        ? null
                        : (_) => _toggle(context, ref, task.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```
