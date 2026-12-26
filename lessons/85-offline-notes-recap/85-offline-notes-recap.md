# Lesson 85: Track H recap: offline-ready notes

**Date:** Dec 22, 2026

Track H covered the pieces of an offline-first app one at a time: saving settings and tokens, versioned JSON, cache-first loading, optimistic updates with rollback, an offline write queue, a connectivity banner, and conflict rules. Today's recap puts them together in one notes screen. The screen watches a single Riverpod `AsyncNotifier`, while local storage, the server, and connectivity sit behind small interfaces with in-memory fakes, so the demo builds for web and its tests can switch offline or force a failure whenever they like.

Here is how the pieces work together. On launch the app reads the saved notes from local storage and shows them right away, then refreshes from the server in the background (cache-first). Saved notes use versioned JSON with `schemaVersion: 2`, and older v1 data is migrated on read. When you are online, adding a note or ticking a checkbox changes the screen at once and saves in the background; if the save fails, the change rolls back and a SnackBar explains what happened. When you are offline, the yellow banner appears, and every add or toggle is applied locally, marked "pending", and added to a queue. Coming back online flushes the queue in the order the changes were made, then refreshes from the server. If local and server copies disagree, the newer `updatedAt` wins (last write wins), except that a note still waiting in the queue is never overwritten by the server copy. To add Riverpod, run: flutter pub add flutter_riverpod

## Key points

- The UI watches one `AsyncNotifier`; storage, the server, and connectivity are injected fakes behind interfaces.
- Offline edits are applied locally and queued.
- Coming back online flushes the queue and refreshes from the server.
- Conflicts use last write wins for this recap.

## Acceptance checklist

- [ ] Cached notes show before any network call finishes
- [ ] Offline banner appears when offline
- [ ] Offline writes are queued, not lost
- [ ] Queue flushes in order when back online
- [ ] Failed optimistic change rolls back with a message
- [ ] Storage sits behind interfaces with fakes

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

## Code

The tip's snippet, verbatim:

```dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---- Model and versioned JSON ----

const int currentSchemaVersion = 2;

/// One note. [updatedAt] is used for last-write-wins when syncing.
/// [pending] means a local change has not reached the server yet.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.done,
    required this.updatedAt,
    this.pending = false,
  });

  final String id;
  final String title;
  final bool done;
  final DateTime updatedAt;
  final bool pending;

  Note copyWith({bool? done, DateTime? updatedAt, bool? pending}) => Note(
        id: id,
        title: title,
        done: done ?? this.done,
        updatedAt: updatedAt ?? this.updatedAt,
        pending: pending ?? this.pending,
      );

  /// What goes to local storage and to the server. Pending is only a
  /// local display flag, so it is not written.
  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'done': done,
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Reads one note defensively: missing or wrong-typed fields get safe
  /// defaults instead of crashing the load.
  static Note fromJson(Map<String, Object?> json) {
    final updated = json['updatedAt'];
    return Note(
      id: json['id'] is String ? json['id']! as String : '',
      title: json['title'] is String ? json['title']! as String : '(untitled)',
      done: json['done'] is bool ? json['done']! as bool : false,
      updatedAt: (updated is String ? DateTime.tryParse(updated) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  /// Schema v1 only stored id and title. New fields get defaults.
  static Note fromV1(Map<String, Object?> json) => Note(
        id: json['id'] is String ? json['id']! as String : '',
        title: json['title'] is String ? json['title']! as String : '(untitled)',
        done: false,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
}

/// Reads saved notes, migrating older schemas. Corrupt data gives an
/// empty list instead of an error.
List<Note> decodeNotes(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return [];
    final version = decoded['schemaVersion'];
    final items = decoded['notes'];
    if (items is! List) return [];
    final maps = items.whereType<Map>().map(
          (m) => m.map((k, v) => MapEntry(k.toString(), v)),
        );
    if (version == 1) return maps.map(Note.fromV1).toList();
    if (version == currentSchemaVersion) {
      return maps.map(Note.fromJson).toList();
    }
    return []; // Unknown future schema: start empty rather than guess.
  } on FormatException {
    return [];
  }
}

/// Always writes the current schema version.
String encodeNotes(List<Note> notes) => jsonEncode({
      'schemaVersion': currentSchemaVersion,
      'notes': [for (final n in notes) n.toJson()],
    });

/// A change waiting to be sent to the server.
enum MutationKind { add, toggle }

class Mutation {
  const Mutation({
    required this.id,
    required this.kind,
    required this.noteId,
    this.title,
    this.done,
  });

  final String id;
  final MutationKind kind;
  final String noteId;
  final String? title;
  final bool? done;
}

// ---- Interfaces and web-safe in-memory fakes ----

/// Local storage. A real app could back this with shared_preferences,
/// SQLite, or Drift; the demo uses memory so it builds for web.
abstract interface class LocalStore {
  Future<String?> read();
  Future<void> write(String json);
}

class InMemoryStore implements LocalStore {
  InMemoryStore([this._json]);
  String? _json;

  @override
  Future<String?> read() async => _json;

  @override
  Future<void> write(String json) async => _json = json;
}

/// The remote server.
abstract interface class NotesApi {
  Future<List<Note>> fetchNotes();
  Future<void> apply(Mutation mutation);
}

class OfflineException implements Exception {
  const OfflineException();
  @override
  String toString() => 'Offline';
}

class SaveFailedException implements Exception {
  const SaveFailedException();
  @override
  String toString() => 'Save failed';
}

class FakeNotesApi implements NotesApi {
  FakeNotesApi(this._notes, this._isOnline);

  final List<Note> _notes;
  final bool Function() _isOnline;

  /// Set by the "Fail next save" switch to show a rollback.
  bool failNext = false;

  Future<void> _delay() =>
      Future<void>.delayed(const Duration(milliseconds: 700));

  @override
  Future<List<Note>> fetchNotes() async {
    await _delay();
    if (!_isOnline()) throw const OfflineException();
    return List.of(_notes);
  }

  @override
  Future<void> apply(Mutation m) async {
    await _delay();
    if (!_isOnline()) throw const OfflineException();
    if (failNext) {
      failNext = false;
      throw const SaveFailedException();
    }
    final index = _notes.indexWhere((n) => n.id == m.noteId);
    switch (m.kind) {
      case MutationKind.add:
        // Idempotent: a retried add with the same note id is ignored.
        if (index == -1) {
          _notes.add(Note(
            id: m.noteId,
            title: m.title ?? '',
            done: false,
            updatedAt: DateTime.now(),
          ));
        }
      case MutationKind.toggle:
        if (index != -1) {
          _notes[index] = _notes[index].copyWith(done: m.done);
        }
    }
  }
}

/// Connectivity. A real app could implement this with connectivity_plus.
abstract interface class ConnectivityService {
  bool get isOnline;
  Stream<bool> get changes;
}

class FakeConnectivity implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();
  bool _online = true;

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get changes => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }
}

/// Merges local and server notes. Pending local notes are never replaced
/// by the server copy, because their change has not been sent yet.
/// Otherwise the newer updatedAt wins (last write wins).
List<Note> mergeLastWriteWins(List<Note> local, List<Note> server) {
  final localById = {for (final n in local) n.id: n};
  final result = <Note>[];
  final seen = <String>{};
  for (final s in server) {
    seen.add(s.id);
    final l = localById[s.id];
    if (l == null || (!l.pending && s.updatedAt.isAfter(l.updatedAt))) {
      result.add(s);
    } else {
      result.add(l);
    }
  }
  // Keep local notes the server does not know about yet.
  for (final l in local) {
    if (!seen.contains(l.id)) result.add(l);
  }
  return result;
}

// ---- Dependencies ----

final connectivityProvider =
    Provider<FakeConnectivity>((ref) => FakeConnectivity());

final localStoreProvider = Provider<LocalStore>((ref) {
  // Seed the cache with schema v2 notes saved during an earlier session.
  String note(String id, String title, bool done) => jsonEncode({
        'id': id,
        'title': title,
        'done': done,
        'updatedAt': '2026-12-21T18:00:00.000',
      });
  return InMemoryStore('{"schemaVersion":2,"notes":['
      '${note('n1', 'Buy milk', false)},'
      '${note('n2', 'Book dentist appointment', true)},'
      '${note('n3', 'Water the plants', false)}]}');
});

final notesApiProvider = Provider<FakeNotesApi>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  Note seed(String id, String title, bool done) => Note(
        id: id,
        title: title,
        done: done,
        updatedAt: DateTime(2026, 12, 21, 18),
      );
  return FakeNotesApi([
    seed('n1', 'Buy milk', false),
    seed('n2', 'Book dentist appointment', true),
    seed('n3', 'Water the plants', false),
  ], () => connectivity.isOnline);
});

// ---- State ----

class OnlineNotifier extends Notifier<bool> {
  @override
  bool build() {
    final connectivity = ref.watch(connectivityProvider);
    final sub = connectivity.changes.listen((online) => state = online);
    ref.onDispose(sub.cancel);
    return connectivity.isOnline;
  }

  void setOffline(bool offline) =>
      ref.read(connectivityProvider).setOnline(!offline);
}

final onlineProvider = NotifierProvider<OnlineNotifier, bool>(
  OnlineNotifier.new,
);

class NotesState {
  const NotesState({
    required this.notes,
    required this.pendingCount,
    required this.savedCount,
    required this.source,
    this.refreshing = false,
  });

  final List<Note> notes;
  final int pendingCount;
  final int savedCount;

  /// Where the notes on screen came from, e.g. "From cache".
  final String source;
  final bool refreshing;

  NotesState copyWith({
    List<Note>? notes,
    int? pendingCount,
    int? savedCount,
    String? source,
    bool? refreshing,
  }) =>
      NotesState(
        notes: notes ?? this.notes,
        pendingCount: pendingCount ?? this.pendingCount,
        savedCount: savedCount ?? this.savedCount,
        source: source ?? this.source,
        refreshing: refreshing ?? this.refreshing,
      );
}

class NotesNotifier extends AsyncNotifier<NotesState> {
  final List<Mutation> _queue = [];
  int _nextId = 4;
  int _nextMutation = 1;
  bool _flushing = false;

  LocalStore get _store => ref.read(localStoreProvider);
  FakeNotesApi get _api => ref.read(notesApiProvider);
  bool get _online => ref.read(connectivityProvider).isOnline;

  @override
  Future<NotesState> build() async {
    // Coming back online: flush the queue, then refresh from the server.
    ref.listen(onlineProvider, (previous, next) {
      if (previous == false && next == true) _backOnline();
      if (previous == true && next == false) {
        final now = _current;
        if (now != null) {
          _set(now.copyWith(refreshing: false, source: 'Offline copy'));
        }
      }
    });

    // Cache-first: return the cached notes right away...
    final cached = decodeNotes(await _store.read());
    if (cached.isNotEmpty) {
      Future.microtask(refresh);
      return NotesState(
        notes: cached,
        pendingCount: 0,
        savedCount: cached.length,
        source: 'From cache',
        refreshing: true,
      );
    }
    // ...and only wait for the network when nothing is cached.
    final fresh = await _api.fetchNotes();
    await _saveLocally(fresh);
    return NotesState(
      notes: fresh,
      pendingCount: 0,
      savedCount: fresh.length,
      source: 'From server',
    );
  }

  NotesState? get _current => state.value;

  void _set(NotesState next) => state = AsyncData(next);

  Future<void> _saveLocally(List<Note> notes) =>
      _store.write(encodeNotes(notes));

  /// Fetches the server copy and merges it with last write wins.
  Future<void> refresh() async {
    final before = _current;
    if (before == null) return;
    if (!_online) {
      _set(before.copyWith(refreshing: false, source: 'Offline copy'));
      return;
    }
    _set(before.copyWith(refreshing: true));
    try {
      final server = await _api.fetchNotes();
      final now = _current!;
      final merged = mergeLastWriteWins(now.notes, server);
      await _saveLocally(merged);
      _set(now.copyWith(
        notes: merged,
        savedCount: merged.length,
        source: 'Synced with server',
        refreshing: false,
      ));
    } on Exception {
      final now = _current!;
      _set(now.copyWith(refreshing: false, source: 'Offline copy'));
    }
  }

  /// Adds a note. Offline: apply locally and queue it.
  /// Online: apply optimistically, then roll back if the save fails.
  Future<String?> addNote(String title) async {
    final text = title.trim();
    final s = _current;
    if (text.isEmpty || s == null) return null;
    final id = 'n${_nextId++}';
    final note = Note(
      id: id,
      title: text,
      done: false,
      updatedAt: DateTime.now(),
      pending: true,
    );
    final mutation = Mutation(
      id: 'm${_nextMutation++}',
      kind: MutationKind.add,
      noteId: id,
      title: text,
    );

    if (!_online) {
      await _queueLocally(mutation, [...s.notes, note]);
      return null;
    }

    _set(s.copyWith(notes: [...s.notes, note]));
    try {
      await _api.apply(mutation);
      await _confirm(id);
      return null;
    } on Exception {
      final now = _current!;
      final rolledBack = now.notes.where((n) => n.id != id).toList();
      _set(now.copyWith(notes: rolledBack));
      return 'Could not save "$text"; change undone';
    }
  }

  /// Toggles done with the same rules as [addNote].
  Future<String?> toggleDone(String id) async {
    final s = _current;
    if (s == null) return null;
    final index = s.notes.indexWhere((n) => n.id == id);
    if (index == -1) return null;
    final old = s.notes[index];
    final changed = old.copyWith(
      done: !old.done,
      updatedAt: DateTime.now(),
      pending: true,
    );
    final mutation = Mutation(
      id: 'm${_nextMutation++}',
      kind: MutationKind.toggle,
      noteId: id,
      done: changed.done,
    );
    List<Note> replace(List<Note> list, Note value) =>
        [for (final n in list) n.id == id ? value : n];

    if (!_online) {
      await _queueLocally(mutation, replace(s.notes, changed));
      return null;
    }

    _set(s.copyWith(notes: replace(s.notes, changed)));
    try {
      await _api.apply(mutation);
      await _confirm(id);
      return null;
    } on Exception {
      // Roll back to the snapshot taken before the change.
      final now = _current!;
      final restored = replace(now.notes, old.copyWith(pending: old.pending));
      _set(now.copyWith(notes: restored));
      return 'Could not save "${old.title}"; change undone';
    }
  }

  Future<void> _queueLocally(Mutation m, List<Note> notes) async {
    _queue.add(m);
    await _saveLocally(notes);
    final now = _current!;
    _set(now.copyWith(
      notes: notes,
      pendingCount: _queue.length,
      savedCount: notes.length,
    ));
  }

  Future<void> _confirm(String noteId) async {
    final now = _current!;
    final notes = [
      for (final n in now.notes)
        n.id == noteId ? n.copyWith(pending: false) : n,
    ];
    await _saveLocally(notes);
    _set(now.copyWith(notes: notes, savedCount: notes.length));
  }

  Future<void> _backOnline() async {
    await flush();
    await refresh();
  }

  /// Sends queued changes in the order they were made. A change leaves
  /// the queue only after the server confirms it.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty && _online) {
        final m = _queue.first;
        try {
          await _api.apply(m);
        } on Exception {
          break; // Keep it queued and try again later.
        }
        _queue.removeAt(0);
        final now = _current!;
        final stillQueued = _queue.any((q) => q.noteId == m.noteId);
        final notes = [
          for (final n in now.notes)
            n.id == m.noteId && !stillQueued ? n.copyWith(pending: false) : n,
        ];
        await _saveLocally(notes);
        _set(now.copyWith(notes: notes, pendingCount: _queue.length));
      }
    } finally {
      _flushing = false;
    }
  }
}

final notesProvider =
    AsyncNotifierProvider<NotesNotifier, NotesState>(NotesNotifier.new);

// ---- UI ----

void main() => runApp(const ProviderScope(child: OfflineNotesApp()));

class OfflineNotesApp extends StatelessWidget {
  const OfflineNotesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF00695C)),
        home: const OfflineNotesScreen(),
      );
}

class OfflineNotesScreen extends ConsumerStatefulWidget {
  const OfflineNotesScreen({super.key});

  @override
  ConsumerState<OfflineNotesScreen> createState() => _OfflineNotesScreenState();
}

class _OfflineNotesScreenState extends ConsumerState<OfflineNotesScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final message =
        await ref.read(notesProvider.notifier).addNote(_controller.text);
    if (_controller.text.trim().isNotEmpty) _controller.clear();
    _show(message);
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(onlineProvider);
    final notes = ref.watch(notesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline notes'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: online
                ? () => ref.read(notesProvider.notifier).refresh()
                : null,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!online)
            Container(
              width: double.infinity,
              color: Colors.amber.shade200,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.cloud_off, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text("You're offline — changes are saved and queued"),
                  ),
                ],
              ),
            ),
          SwitchListTile(
            title: const Text('Simulate offline'),
            value: !online,
            onChanged: (v) => ref.read(onlineProvider.notifier).setOffline(v),
          ),
          SwitchListTile(
            title: const Text('Fail next save'),
            subtitle: const Text('Online only: see an optimistic rollback'),
            value: ref.watch(notesApiProvider).failNext,
            onChanged: online
                ? (v) => setState(() => ref.read(notesApiProvider).failNext = v)
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'New note',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('Add')),
              ],
            ),
          ),
          Expanded(
            child: notes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Could not load notes: $e')),
              data: (s) => Column(
                children: [
                  if (s.refreshing) const LinearProgressIndicator(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        s.refreshing ? '${s.source} · Refreshing…' : s.source,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final n in s.notes)
                          CheckboxListTile(
                            value: n.done,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (_) async => _show(await ref
                                .read(notesProvider.notifier)
                                .toggleDone(n.id)),
                            title: Text(
                              n.title,
                              style: TextStyle(
                                decoration: n.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            secondary: n.pending
                                ? Chip(
                                    label: const Text('pending'),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor:
                                        theme.colorScheme.secondaryContainer,
                                  )
                                : const Icon(Icons.cloud_done_outlined),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pending: ${s.pendingCount}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.storage_outlined, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              'Saved locally: ${s.savedCount} notes, '
                              'schema v$currentSchemaVersion',
                            ),
                          ],
                        ),
                      ],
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

## On screen

The AppBar says "Offline notes", with a refresh icon on the right. At launch the three cached notes "Buy milk", "Book dentist appointment" (checked and struck through), and "Water the plants" appear immediately under the label "From cache · Refreshing…" with a thin progress bar; about a second later the label changes to "Synced with server". Below the AppBar are a "Simulate offline" switch (off at first), a "Fail next save" switch with the subtitle "Online only: see an optimistic rollback", and a "New note" text field with an "Add" button. Each note row has a checkbox on the left and, on the right, either a cloud-done icon (synced) or a "pending" chip. At the bottom, "Pending: 0" sits above a storage row reading "Saved locally: 3 notes, schema v2".

While online, typing a note and tapping Add shows it at once with a "pending" chip, which turns into the cloud-done icon when the fake server confirms it about a second later. Tapping a checkbox flips it immediately and marks it pending until the save is confirmed. If you turn on "Fail next save" and then add or toggle, the change appears at once but is undone about a second later, the switch turns itself off, and a SnackBar says, for example, "Could not save "Water the plants"; change undone".

Turning on "Simulate offline" shows a yellow banner under the AppBar with a cloud-off icon and the text "You're offline — changes are saved and queued". The label above the list changes to "Offline copy", the refresh icon and the "Fail next save" switch are disabled, and Add stays enabled. Each note added while offline appears right away with a "pending" chip, and "Pending: N" goes up by one; ticking a checkbox while offline also marks that note "pending" and adds to the count. The storage row counts every saved note, for example "Saved locally: 5 notes, schema v2" after two offline adds. The mockup shows this offline moment: the banner is visible, the switch is on, "Water plants" and "Read chapter 3" carry "pending" chips, and the bottom reads "Pending: 2" and "Saved locally: 5 notes, schema v2".

Turning "Simulate offline" off hides the banner, sends the queued changes one at a time in order (each note loses its chip as it is confirmed and "Pending" drops), and then refreshes from the server, so the label returns to "Synced with server" and "Pending: 0". The refresh icon runs that server refresh again while online.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `OfflineNotesScreen` as home, so the snippet's `OfflineNotesApp` wrapper is not needed. The app uses the series' shared indigo theme instead of the snippet's teal seed.
- `OfflineNotesScreen`'s AppBar keeps `title: const Text('Offline notes')` and its refresh action, and `LessonInfoButton(lessonId: 85)` is added after the refresh button. That actions list is not `const`, because the refresh button's callback is not a constant. `Note`, `LocalStore`, `NotesApi`, `ConnectivityService`, their fakes, `NotesNotifier` and `OfflineNotesScreen` keep the snippet's names and behavior.
- Local storage, the server and connectivity are the in-memory fakes `InMemoryStore`, `FakeNotesApi` and `FakeConnectivity` behind their interfaces, so the lesson builds for the web.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
// ---- Model and versioned JSON ----

const int currentSchemaVersion = 2;

/// One note. [updatedAt] is used for last-write-wins when syncing.
/// [pending] means a local change has not reached the server yet.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.done,
    required this.updatedAt,
    this.pending = false,
  });

  final String id;
  final String title;
  final bool done;
  final DateTime updatedAt;
  final bool pending;

  Note copyWith({bool? done, DateTime? updatedAt, bool? pending}) => Note(
    id: id,
    title: title,
    done: done ?? this.done,
    updatedAt: updatedAt ?? this.updatedAt,
    pending: pending ?? this.pending,
  );

  /// What goes to local storage and to the server. Pending is only a
  /// local display flag, so it is not written.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'done': done,
    'updatedAt': updatedAt.toIso8601String(),
  };

  /// Reads one note defensively: missing or wrong-typed fields get safe
  /// defaults instead of crashing the load.
  static Note fromJson(Map<String, Object?> json) {
    final updated = json['updatedAt'];
    return Note(
      id: json['id'] is String ? json['id']! as String : '',
      title: json['title'] is String ? json['title']! as String : '(untitled)',
      done: json['done'] is bool ? json['done']! as bool : false,
      updatedAt:
          (updated is String ? DateTime.tryParse(updated) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  /// Schema v1 only stored id and title. New fields get defaults.
  static Note fromV1(Map<String, Object?> json) => Note(
    id: json['id'] is String ? json['id']! as String : '',
    title: json['title'] is String ? json['title']! as String : '(untitled)',
    done: false,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
  );
}

/// Reads saved notes, migrating older schemas. Corrupt data gives an
/// empty list instead of an error.
List<Note> decodeNotes(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return [];
    final version = decoded['schemaVersion'];
    final items = decoded['notes'];
    if (items is! List) return [];
    final maps = items.whereType<Map>().map(
      (m) => m.map((k, v) => MapEntry(k.toString(), v)),
    );
    if (version == 1) return maps.map(Note.fromV1).toList();
    if (version == currentSchemaVersion) {
      return maps.map(Note.fromJson).toList();
    }
    return []; // Unknown future schema: start empty rather than guess.
  } on FormatException {
    return [];
  }
}

/// Always writes the current schema version.
String encodeNotes(List<Note> notes) => jsonEncode({
  'schemaVersion': currentSchemaVersion,
  'notes': [for (final n in notes) n.toJson()],
});

/// A change waiting to be sent to the server.
enum MutationKind { add, toggle }

class Mutation {
  const Mutation({
    required this.id,
    required this.kind,
    required this.noteId,
    this.title,
    this.done,
  });

  final String id;
  final MutationKind kind;
  final String noteId;
  final String? title;
  final bool? done;
}

// ---- Interfaces and web-safe in-memory fakes ----

/// Local storage. A real app could back this with shared_preferences,
/// SQLite, or Drift; the demo uses memory so it builds for web.
abstract interface class LocalStore {
  Future<String?> read();
  Future<void> write(String json);
}

class InMemoryStore implements LocalStore {
  InMemoryStore([this._json]);
  String? _json;

  @override
  Future<String?> read() async => _json;

  @override
  Future<void> write(String json) async => _json = json;
}

/// The remote server.
abstract interface class NotesApi {
  Future<List<Note>> fetchNotes();
  Future<void> apply(Mutation mutation);
}

class OfflineException implements Exception {
  const OfflineException();
  @override
  String toString() => 'Offline';
}

class SaveFailedException implements Exception {
  const SaveFailedException();
  @override
  String toString() => 'Save failed';
}

class FakeNotesApi implements NotesApi {
  FakeNotesApi(this._notes, this._isOnline);

  final List<Note> _notes;
  final bool Function() _isOnline;

  /// Set by the "Fail next save" switch to show a rollback.
  bool failNext = false;

  Future<void> _delay() =>
      Future<void>.delayed(const Duration(milliseconds: 700));

  @override
  Future<List<Note>> fetchNotes() async {
    await _delay();
    if (!_isOnline()) throw const OfflineException();
    return List.of(_notes);
  }

  @override
  Future<void> apply(Mutation m) async {
    await _delay();
    if (!_isOnline()) throw const OfflineException();
    if (failNext) {
      failNext = false;
      throw const SaveFailedException();
    }
    final index = _notes.indexWhere((n) => n.id == m.noteId);
    switch (m.kind) {
      case MutationKind.add:
        // Idempotent: a retried add with the same note id is ignored.
        if (index == -1) {
          _notes.add(
            Note(
              id: m.noteId,
              title: m.title ?? '',
              done: false,
              updatedAt: DateTime.now(),
            ),
          );
        }
      case MutationKind.toggle:
        if (index != -1) {
          _notes[index] = _notes[index].copyWith(done: m.done);
        }
    }
  }
}

/// Connectivity. A real app could implement this with connectivity_plus.
abstract interface class ConnectivityService {
  bool get isOnline;
  Stream<bool> get changes;
}

class FakeConnectivity implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();
  bool _online = true;

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get changes => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }
}

/// Merges local and server notes. Pending local notes are never replaced
/// by the server copy, because their change has not been sent yet.
/// Otherwise the newer updatedAt wins (last write wins).
List<Note> mergeLastWriteWins(List<Note> local, List<Note> server) {
  final localById = {for (final n in local) n.id: n};
  final result = <Note>[];
  final seen = <String>{};
  for (final s in server) {
    seen.add(s.id);
    final l = localById[s.id];
    if (l == null || (!l.pending && s.updatedAt.isAfter(l.updatedAt))) {
      result.add(s);
    } else {
      result.add(l);
    }
  }
  // Keep local notes the server does not know about yet.
  for (final l in local) {
    if (!seen.contains(l.id)) result.add(l);
  }
  return result;
}

// ---- Dependencies ----

final connectivityProvider = Provider<FakeConnectivity>(
  (ref) => FakeConnectivity(),
);

final localStoreProvider = Provider<LocalStore>((ref) {
  // Seed the cache with schema v2 notes saved during an earlier session.
  String note(String id, String title, bool done) => jsonEncode({
    'id': id,
    'title': title,
    'done': done,
    'updatedAt': '2026-12-21T18:00:00.000',
  });
  return InMemoryStore(
    '{"schemaVersion":2,"notes":['
    '${note('n1', 'Buy milk', false)},'
    '${note('n2', 'Book dentist appointment', true)},'
    '${note('n3', 'Water the plants', false)}]}',
  );
});

final notesApiProvider = Provider<FakeNotesApi>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  Note seed(String id, String title, bool done) => Note(
    id: id,
    title: title,
    done: done,
    updatedAt: DateTime(2026, 12, 21, 18),
  );
  return FakeNotesApi([
    seed('n1', 'Buy milk', false),
    seed('n2', 'Book dentist appointment', true),
    seed('n3', 'Water the plants', false),
  ], () => connectivity.isOnline);
});

// ---- State ----

class OnlineNotifier extends Notifier<bool> {
  @override
  bool build() {
    final connectivity = ref.watch(connectivityProvider);
    final sub = connectivity.changes.listen((online) => state = online);
    ref.onDispose(sub.cancel);
    return connectivity.isOnline;
  }

  void setOffline(bool offline) =>
      ref.read(connectivityProvider).setOnline(!offline);
}

final onlineProvider = NotifierProvider<OnlineNotifier, bool>(
  OnlineNotifier.new,
);

class NotesState {
  const NotesState({
    required this.notes,
    required this.pendingCount,
    required this.savedCount,
    required this.source,
    this.refreshing = false,
  });

  final List<Note> notes;
  final int pendingCount;
  final int savedCount;

  /// Where the notes on screen came from, e.g. "From cache".
  final String source;
  final bool refreshing;

  NotesState copyWith({
    List<Note>? notes,
    int? pendingCount,
    int? savedCount,
    String? source,
    bool? refreshing,
  }) => NotesState(
    notes: notes ?? this.notes,
    pendingCount: pendingCount ?? this.pendingCount,
    savedCount: savedCount ?? this.savedCount,
    source: source ?? this.source,
    refreshing: refreshing ?? this.refreshing,
  );
}

class NotesNotifier extends AsyncNotifier<NotesState> {
  final List<Mutation> _queue = [];
  int _nextId = 4;
  int _nextMutation = 1;
  bool _flushing = false;

  LocalStore get _store => ref.read(localStoreProvider);
  FakeNotesApi get _api => ref.read(notesApiProvider);
  bool get _online => ref.read(connectivityProvider).isOnline;

  @override
  Future<NotesState> build() async {
    // Coming back online: flush the queue, then refresh from the server.
    ref.listen(onlineProvider, (previous, next) {
      if (previous == false && next == true) _backOnline();
      if (previous == true && next == false) {
        final now = _current;
        if (now != null) {
          _set(now.copyWith(refreshing: false, source: 'Offline copy'));
        }
      }
    });

    // Cache-first: return the cached notes right away...
    final cached = decodeNotes(await _store.read());
    if (cached.isNotEmpty) {
      Future.microtask(refresh);
      return NotesState(
        notes: cached,
        pendingCount: 0,
        savedCount: cached.length,
        source: 'From cache',
        refreshing: true,
      );
    }
    // ...and only wait for the network when nothing is cached.
    final fresh = await _api.fetchNotes();
    await _saveLocally(fresh);
    return NotesState(
      notes: fresh,
      pendingCount: 0,
      savedCount: fresh.length,
      source: 'From server',
    );
  }

  NotesState? get _current => state.value;

  void _set(NotesState next) => state = AsyncData(next);

  Future<void> _saveLocally(List<Note> notes) =>
      _store.write(encodeNotes(notes));

  /// Fetches the server copy and merges it with last write wins.
  Future<void> refresh() async {
    final before = _current;
    if (before == null) return;
    if (!_online) {
      _set(before.copyWith(refreshing: false, source: 'Offline copy'));
      return;
    }
    _set(before.copyWith(refreshing: true));
    try {
      final server = await _api.fetchNotes();
      final now = _current!;
      final merged = mergeLastWriteWins(now.notes, server);
      await _saveLocally(merged);
      _set(
        now.copyWith(
          notes: merged,
          savedCount: merged.length,
          source: 'Synced with server',
          refreshing: false,
        ),
      );
    } on Exception {
      final now = _current!;
      _set(now.copyWith(refreshing: false, source: 'Offline copy'));
    }
  }

  /// Adds a note. Offline: apply locally and queue it.
  /// Online: apply optimistically, then roll back if the save fails.
  Future<String?> addNote(String title) async {
    final text = title.trim();
    final s = _current;
    if (text.isEmpty || s == null) return null;
    final id = 'n${_nextId++}';
    final note = Note(
      id: id,
      title: text,
      done: false,
      updatedAt: DateTime.now(),
      pending: true,
    );
    final mutation = Mutation(
      id: 'm${_nextMutation++}',
      kind: MutationKind.add,
      noteId: id,
      title: text,
    );

    if (!_online) {
      await _queueLocally(mutation, [...s.notes, note]);
      return null;
    }

    _set(s.copyWith(notes: [...s.notes, note]));
    try {
      await _api.apply(mutation);
      await _confirm(id);
      return null;
    } on Exception {
      final now = _current!;
      final rolledBack = now.notes.where((n) => n.id != id).toList();
      _set(now.copyWith(notes: rolledBack));
      return 'Could not save "$text"; change undone';
    }
  }

  /// Toggles done with the same rules as [addNote].
  Future<String?> toggleDone(String id) async {
    final s = _current;
    if (s == null) return null;
    final index = s.notes.indexWhere((n) => n.id == id);
    if (index == -1) return null;
    final old = s.notes[index];
    final changed = old.copyWith(
      done: !old.done,
      updatedAt: DateTime.now(),
      pending: true,
    );
    final mutation = Mutation(
      id: 'm${_nextMutation++}',
      kind: MutationKind.toggle,
      noteId: id,
      done: changed.done,
    );
    List<Note> replace(List<Note> list, Note value) => [
      for (final n in list) n.id == id ? value : n,
    ];

    if (!_online) {
      await _queueLocally(mutation, replace(s.notes, changed));
      return null;
    }

    _set(s.copyWith(notes: replace(s.notes, changed)));
    try {
      await _api.apply(mutation);
      await _confirm(id);
      return null;
    } on Exception {
      // Roll back to the snapshot taken before the change.
      final now = _current!;
      final restored = replace(now.notes, old.copyWith(pending: old.pending));
      _set(now.copyWith(notes: restored));
      return 'Could not save "${old.title}"; change undone';
    }
  }

  Future<void> _queueLocally(Mutation m, List<Note> notes) async {
    _queue.add(m);
    await _saveLocally(notes);
    final now = _current!;
    _set(
      now.copyWith(
        notes: notes,
        pendingCount: _queue.length,
        savedCount: notes.length,
      ),
    );
  }

  Future<void> _confirm(String noteId) async {
    final now = _current!;
    final notes = [
      for (final n in now.notes)
        n.id == noteId ? n.copyWith(pending: false) : n,
    ];
    await _saveLocally(notes);
    _set(now.copyWith(notes: notes, savedCount: notes.length));
  }

  Future<void> _backOnline() async {
    await flush();
    await refresh();
  }

  /// Sends queued changes in the order they were made. A change leaves
  /// the queue only after the server confirms it.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty && _online) {
        final m = _queue.first;
        try {
          await _api.apply(m);
        } on Exception {
          break; // Keep it queued and try again later.
        }
        _queue.removeAt(0);
        final now = _current!;
        final stillQueued = _queue.any((q) => q.noteId == m.noteId);
        final notes = [
          for (final n in now.notes)
            n.id == m.noteId && !stillQueued ? n.copyWith(pending: false) : n,
        ];
        await _saveLocally(notes);
        _set(now.copyWith(notes: notes, pendingCount: _queue.length));
      }
    } finally {
      _flushing = false;
    }
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, NotesState>(
  NotesNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 85,
  title: 'Track H recap: offline-ready notes',
  notesAsset: '85-offline-notes-recap.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: OfflineNotesScreen()),
);

void main() => runApp(lessonApp);

class OfflineNotesScreen extends ConsumerStatefulWidget {
  const OfflineNotesScreen({super.key});

  @override
  ConsumerState<OfflineNotesScreen> createState() => _OfflineNotesScreenState();
}

class _OfflineNotesScreenState extends ConsumerState<OfflineNotesScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final message = await ref
        .read(notesProvider.notifier)
        .addNote(_controller.text);
    if (_controller.text.trim().isNotEmpty) _controller.clear();
    _show(message);
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(onlineProvider);
    final notes = ref.watch(notesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline notes'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: online
                ? () => ref.read(notesProvider.notifier).refresh()
                : null,
            icon: const Icon(Icons.refresh),
          ),
          LessonInfoButton(lessonId: 85),
        ],
      ),
      body: Column(
        children: [
          if (!online)
            Container(
              width: double.infinity,
              color: Colors.amber.shade200,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.cloud_off, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "You're offline — changes are saved and queued",
                    ),
                  ),
                ],
              ),
            ),
          SwitchListTile(
            title: const Text('Simulate offline'),
            value: !online,
            onChanged: (v) => ref.read(onlineProvider.notifier).setOffline(v),
          ),
          SwitchListTile(
            title: const Text('Fail next save'),
            subtitle: const Text('Online only: see an optimistic rollback'),
            value: ref.watch(notesApiProvider).failNext,
            onChanged: online
                ? (v) => setState(() => ref.read(notesApiProvider).failNext = v)
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'New note',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('Add')),
              ],
            ),
          ),
          Expanded(
            child: notes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Could not load notes: $e')),
              data: (s) => Column(
                children: [
                  if (s.refreshing) const LinearProgressIndicator(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        s.refreshing ? '${s.source} · Refreshing…' : s.source,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final n in s.notes)
                          CheckboxListTile(
                            value: n.done,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (_) async => _show(
                              await ref
                                  .read(notesProvider.notifier)
                                  .toggleDone(n.id),
                            ),
                            title: Text(
                              n.title,
                              style: TextStyle(
                                decoration: n.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            secondary: n.pending
                                ? Chip(
                                    label: const Text('pending'),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor:
                                        theme.colorScheme.secondaryContainer,
                                  )
                                : const Icon(Icons.cloud_done_outlined),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pending: ${s.pendingCount}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.storage_outlined, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              'Saved locally: ${s.savedCount} notes, '
                              'schema v$currentSchemaVersion',
                            ),
                          ],
                        ),
                      ],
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
