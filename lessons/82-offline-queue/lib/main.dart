import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

// ---- Mutations and notes ----

enum MutationType { add, delete }

/// One change the user made, waiting to be sent to the server.
class Mutation {
  const Mutation({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
  });

  /// Unique id, so a retry is not applied twice by the server.
  final String id;
  final MutationType type;
  final String payload;
  final DateTime createdAt;
}

class Note {
  const Note({required this.id, required this.text, this.pending = false});

  final String id;
  final String text;

  /// True while the note's change is still waiting in the queue.
  final bool pending;

  Note copyWith({bool? pending}) =>
      Note(id: id, text: text, pending: pending ?? this.pending);
}

// ---- Where the queue is kept between restarts ----

/// A real app would save the queue with shared_preferences or a local
/// database (lessons 76 and 80). This in-memory fake keeps the demo web-safe.
abstract interface class QueueStore {
  Future<List<Mutation>> load();
  Future<void> save(List<Mutation> queue);
}

class InMemoryQueueStore implements QueueStore {
  List<Mutation> _saved = const [];

  @override
  Future<List<Mutation>> load() async => List.of(_saved);

  @override
  Future<void> save(List<Mutation> queue) async => _saved = List.of(queue);
}

// ---- Fake server ----

class OfflineException implements Exception {}

class FakeServer {
  bool offline = false;
  final Map<String, String> notes = {};
  final Set<String> _appliedIds = {};

  Future<void> apply(Mutation m) async {
    // Pretend this is a network request.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (offline) throw OfflineException();
    // A repeated id was already applied, so ignore it.
    if (!_appliedIds.add(m.id)) return;
    switch (m.type) {
      case MutationType.add:
        notes[m.id] = m.payload;
      case MutationType.delete:
        notes.remove(m.payload);
    }
  }
}

final serverProvider = Provider<FakeServer>((ref) => FakeServer());
final queueStoreProvider = Provider<QueueStore>((ref) => InMemoryQueueStore());

// ---- State ----

class QueueState {
  const QueueState({
    this.notes = const [],
    this.queue = const [],
    this.offline = false,
    this.syncing = false,
  });

  final List<Note> notes;
  final List<Mutation> queue;
  final bool offline;
  final bool syncing;

  QueueState copyWith({
    List<Note>? notes,
    List<Mutation>? queue,
    bool? offline,
    bool? syncing,
  }) => QueueState(
    notes: notes ?? this.notes,
    queue: queue ?? this.queue,
    offline: offline ?? this.offline,
    syncing: syncing ?? this.syncing,
  );
}

class NotesQueueNotifier extends Notifier<QueueState> {
  int _nextId = 1;

  @override
  QueueState build() => const QueueState(
    notes: [
      Note(id: 'seed-1', text: 'Buy milk'),
      Note(id: 'seed-2', text: 'Book dentist appointment'),
    ],
  );

  /// Adds a note. Online it goes straight to the server; offline it is
  /// shown right away with a "pending" chip and queued for later.
  Future<void> addNote(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final mutation = Mutation(
      id: 'm${_nextId++}',
      type: MutationType.add,
      payload: trimmed,
      createdAt: DateTime.now(),
    );

    if (state.offline) {
      state = state.copyWith(
        notes: [
          ...state.notes,
          Note(id: mutation.id, text: trimmed, pending: true),
        ],
      );
      await _enqueue(mutation);
      return;
    }

    try {
      await ref.read(serverProvider).apply(mutation);
      state = state.copyWith(
        notes: [
          ...state.notes,
          Note(id: mutation.id, text: trimmed),
        ],
      );
    } on OfflineException {
      // The connection dropped mid-request: keep the change, queue it.
      state = state.copyWith(
        notes: [
          ...state.notes,
          Note(id: mutation.id, text: trimmed, pending: true),
        ],
      );
      await _enqueue(mutation);
    }
  }

  Future<void> _enqueue(Mutation m) async {
    final queue = [...state.queue, m];
    state = state.copyWith(queue: queue);
    await ref.read(queueStoreProvider).save(queue);
  }

  Future<void> setOffline(bool offline) async {
    ref.read(serverProvider).offline = offline;
    state = state.copyWith(offline: offline);
    if (!offline) await flush(); // back online: send what is waiting
  }

  /// Sends queued mutations in order, one at a time. Stops at the first
  /// failure so the order is kept and the rest can be retried later.
  Future<void> flush() async {
    if (state.offline || state.syncing) return;
    state = state.copyWith(syncing: true);
    final server = ref.read(serverProvider);
    try {
      while (state.queue.isNotEmpty) {
        final next = state.queue.first;
        try {
          await server.apply(next);
        } catch (_) {
          break; // still offline or server error: retry later
        }
        final rest = state.queue.sublist(1);
        state = state.copyWith(
          queue: rest,
          notes: [
            for (final n in state.notes)
              n.id == next.id ? n.copyWith(pending: false) : n,
          ],
        );
        await ref.read(queueStoreProvider).save(rest);
      }
    } finally {
      state = state.copyWith(syncing: false);
    }
  }
}

final notesQueueProvider = NotifierProvider<NotesQueueNotifier, QueueState>(
  NotesQueueNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 82,
  title: 'Offline write queue',
  notesAsset: '82-offline-queue.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: WriteQueueScreen()),
);

void main() => runApp(lessonApp);

class WriteQueueScreen extends ConsumerStatefulWidget {
  const WriteQueueScreen({super.key});

  @override
  ConsumerState<WriteQueueScreen> createState() => _WriteQueueScreenState();
}

class _WriteQueueScreenState extends ConsumerState<WriteQueueScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    ref.read(notesQueueProvider.notifier).addNote(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(notesQueueProvider);
    final notifier = ref.read(notesQueueProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Write queue'),
        actions: const [LessonInfoButton(lessonId: 82)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Simulate offline'),
            value: s.offline,
            onChanged: notifier.setOffline,
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    labelText: 'New note',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _add, child: const Text('Add')),
            ],
          ),
          const SizedBox(height: 8),
          for (final note in s.notes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.sticky_note_2_outlined),
              title: Text(note.text),
              trailing: note.pending
                  ? Chip(
                      label: const Text('pending'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: theme.colorScheme.tertiaryContainer,
                    )
                  : const Icon(Icons.cloud_done_outlined),
            ),
          const Divider(height: 24),
          Text('Queue', style: theme.textTheme.titleMedium),
          if (s.queue.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Nothing waiting to sync'),
            )
          else
            for (final (i, m) in s.queue.indexed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
                title: Text('${m.type.name} "${m.payload}"'),
                subtitle: Text('id ${m.id}'),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pending: ${s.queue.length}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (s.syncing)
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: s.offline || s.syncing || s.queue.isEmpty
                    ? null
                    : notifier.flush,
                icon: const Icon(Icons.sync),
                label: const Text('Sync now'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
