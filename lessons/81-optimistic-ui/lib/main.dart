import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
