# Lesson 84: Conflict resolution basics

**Date:** Dec 21, 2026

When the same note is edited in two places, the two copies can disagree. Maybe you changed the title on your phone while offline, and meanwhile another device changed the body and saved it to the server. When the phone syncs, the app has a conflict: two versions of one record, and neither is simply "the" note. To even notice this, each copy carries a version number or an updatedAt timestamp, so the app can tell that both sides changed since they last agreed.

There are two simple ways to settle it. Last write wins compares the timestamps and keeps the whole newer record, throwing the older one away. It is easy to build, but it can quietly lose edits: if the server copy is newer, your offline title change disappears. Field merge keeps more. It starts from the version both copies began with (the base) and, field by field, takes the local value if the local copy changed that field, otherwise the server value. That needs per-field change tracking, meaning you compare each field against the base. And when both sides changed the same field to different values, neither rule is safe, so the best answer is to ask the user which one to keep.

The demo shows one note with three fields: title, body, and pinned. Two cards, "Local (offline edit)" and "Server", show each copy with its time, and changed fields are bold with a "changed" label. Small buttons edit either copy, and each edit gives that copy a later time. A SegmentedButton picks "Last write wins" or "Field merge", and "Resolve" shows a "Result" card plus one line explaining what was kept or lost. The copies are plain in-memory Dart objects, so the lesson builds for web. State lives in a Riverpod Notifier. To add Riverpod, run: flutter pub add flutter_riverpod

## Key points

- Detect a conflict with a version number or `updatedAt` per copy.
- Last write wins: compare timestamps, keep the newer whole record.
- Field merge: keep local changes to fields the server did not change, and vice versa.
- When both sides changed the same field, neither rule is safe, so ask the user.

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

/// One copy of a note. [updatedAt] tells us which copy was written last,
/// which is how a sync can detect that two copies disagree.
class Note {
  const Note({
    required this.title,
    required this.body,
    required this.pinned,
    required this.updatedAt,
  });

  final String title;
  final String body;
  final bool pinned;
  final DateTime updatedAt;

  Note copyWith({
    String? title,
    String? body,
    bool? pinned,
    DateTime? updatedAt,
  }) =>
      Note(
        title: title ?? this.title,
        body: body ?? this.body,
        pinned: pinned ?? this.pinned,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

enum Strategy { lastWriteWins, fieldMerge }

// ---- Conflict resolution ----

/// Keeps the whole record with the newest timestamp and drops the other.
Note lastWriteWins(Note local, Note server) =>
    local.updatedAt.isAfter(server.updatedAt) ? local : server;

/// Per field: take the local value if the local copy changed it from
/// [base], otherwise take the server value.
///
/// When both sides changed the same field to different values, this still
/// prefers local. A real app should notice that case and ask the user.
Note fieldMerge(Note base, Note local, Note server) {
  final newest = local.updatedAt.isAfter(server.updatedAt)
      ? local.updatedAt
      : server.updatedAt;
  return Note(
    title: local.title != base.title ? local.title : server.title,
    body: local.body != base.body ? local.body : server.body,
    pinned: local.pinned != base.pinned ? local.pinned : server.pinned,
    updatedAt: newest,
  );
}

String _joinFields(List<String> fields) {
  if (fields.length <= 1) return fields.join();
  return '${fields.sublist(0, fields.length - 1).join(', ')} and ${fields.last}';
}

/// One plain-English line about what the chosen strategy kept or lost.
String explain(Strategy strategy, Note base, Note local, Note server) {
  final localChanged = <String>[
    if (local.title != base.title) 'title',
    if (local.body != base.body) 'body',
    if (local.pinned != base.pinned) 'pinned',
  ];
  final serverChanged = <String>[
    if (server.title != base.title) 'title',
    if (server.body != base.body) 'body',
    if (server.pinned != base.pinned) 'pinned',
  ];

  if (strategy == Strategy.lastWriteWins) {
    final localWins = local.updatedAt.isAfter(server.updatedAt);
    final winner = localWins ? 'Local' : 'Server';
    final loser = localWins ? 'server' : 'local';
    final dropped = localWins ? serverChanged : localChanged;
    if (dropped.isEmpty) return '$winner was newer; nothing was lost';
    return '$winner was newer; $loser ${_joinFields(dropped)} '
        '${dropped.length == 1 ? 'change' : 'changes'} lost';
  }

  final both = localChanged.where(serverChanged.contains).toList();
  final clashes = both.where((field) {
    switch (field) {
      case 'title':
        return local.title != server.title;
      case 'body':
        return local.body != server.body;
      default:
        return local.pinned != server.pinned;
    }
  }).toList();

  final parts = <String>[
    for (final f in localChanged)
      if (!clashes.contains(f)) 'local $f',
    for (final f in serverChanged)
      if (!localChanged.contains(f)) 'server $f',
    for (final f in clashes) 'local $f (both changed it)',
  ];
  if (clashes.isNotEmpty) {
    return 'Both changed the ${_joinFields(clashes)}; ask the user. '
        'For now: ${parts.join(' + ')}';
  }
  if (parts.isEmpty) return 'Merged: neither side changed anything';
  return 'Merged: ${parts.join(' + ')}';
}

// ---- State ----

class ConflictState {
  const ConflictState({
    required this.base,
    required this.local,
    required this.server,
    required this.strategy,
    this.result,
    this.explanation,
  });

  /// The version both copies started from, before they went apart.
  final Note base;
  final Note local;
  final Note server;
  final Strategy strategy;
  final Note? result;
  final String? explanation;
}

class ConflictNotifier extends Notifier<ConflictState> {
  // A pretend clock so every edit gets a later, predictable time.
  DateTime _clock = DateTime(2026, 12, 21, 10, 20);

  DateTime _tick() {
    _clock = _clock.add(const Duration(minutes: 3));
    return _clock;
  }

  @override
  ConflictState build() {
    _clock = DateTime(2026, 12, 21, 10, 20);
    final base = Note(
      title: 'Groceries',
      body: 'Milk and eggs',
      pinned: false,
      updatedAt: DateTime(2026, 12, 21, 9),
    );
    return ConflictState(
      base: base,
      // Edited offline on this device: the title changed.
      local: base.copyWith(
        title: 'Weekend groceries',
        updatedAt: DateTime(2026, 12, 21, 10, 5),
      ),
      // Edited on another device and saved to the server: the body changed.
      server: base.copyWith(
        body: 'Milk, eggs and bread',
        updatedAt: DateTime(2026, 12, 21, 10, 12),
      ),
      strategy: Strategy.lastWriteWins,
    );
  }

  /// Any edit clears an old result, because it no longer matches the copies.
  void _update({Note? local, Note? server, Strategy? strategy}) {
    state = ConflictState(
      base: state.base,
      local: local ?? state.local,
      server: server ?? state.server,
      strategy: strategy ?? state.strategy,
    );
  }

  void editLocalTitle() => _update(
        local: state.local.copyWith(
          title: state.local.title == 'Weekend groceries'
              ? 'Groceries'
              : 'Weekend groceries',
          updatedAt: _tick(),
        ),
      );

  void toggleLocalPinned() => _update(
        local: state.local.copyWith(
          pinned: !state.local.pinned,
          updatedAt: _tick(),
        ),
      );

  void editServerBody() => _update(
        server: state.server.copyWith(
          body: state.server.body == 'Milk, eggs and bread'
              ? 'Milk and eggs'
              : 'Milk, eggs and bread',
          updatedAt: _tick(),
        ),
      );

  void editServerTitle() => _update(
        server: state.server.copyWith(
          title: state.server.title == 'Groceries'
              ? 'Shopping list'
              : 'Groceries',
          updatedAt: _tick(),
        ),
      );

  void chooseStrategy(Strategy strategy) => _update(strategy: strategy);

  void resolve() {
    final s = state;
    final result = s.strategy == Strategy.lastWriteWins
        ? lastWriteWins(s.local, s.server)
        : fieldMerge(s.base, s.local, s.server);
    state = ConflictState(
      base: s.base,
      local: s.local,
      server: s.server,
      strategy: s.strategy,
      result: result,
      explanation: explain(s.strategy, s.base, s.local, s.server),
    );
  }

  void reset() => state = build();
}

final conflictProvider =
    NotifierProvider<ConflictNotifier, ConflictState>(ConflictNotifier.new);

// ---- UI ----

String formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

void main() => runApp(const ProviderScope(child: ConflictsApp()));

class ConflictsApp extends StatelessWidget {
  const ConflictsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF673AB7)),
        home: const ConflictsScreen(),
      );
}

class ConflictsScreen extends ConsumerWidget {
  const ConflictsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(conflictProvider);
    final n = ref.read(conflictProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conflicts'),
        actions: [
          IconButton(
            tooltip: 'Reset',
            onPressed: n.reset,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          NoteCard(
            label: 'Local (offline edit)',
            icon: Icons.phone_android,
            note: s.local,
            base: s.base,
            buttons: [
              OutlinedButton(
                onPressed: n.editLocalTitle,
                child: const Text('Edit local title'),
              ),
              OutlinedButton(
                onPressed: n.toggleLocalPinned,
                child: const Text('Toggle local pin'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NoteCard(
            label: 'Server',
            icon: Icons.cloud_outlined,
            note: s.server,
            base: s.base,
            buttons: [
              OutlinedButton(
                onPressed: n.editServerBody,
                child: const Text('Edit server body'),
              ),
              OutlinedButton(
                onPressed: n.editServerTitle,
                child: const Text('Edit server title'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<Strategy>(
            segments: const [
              ButtonSegment(
                value: Strategy.lastWriteWins,
                label: Text('Last write wins'),
              ),
              ButtonSegment(
                value: Strategy.fieldMerge,
                label: Text('Field merge'),
              ),
            ],
            selected: {s.strategy},
            onSelectionChanged: (set) => n.chooseStrategy(set.first),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: n.resolve,
            icon: const Icon(Icons.merge_type),
            label: const Text('Resolve'),
          ),
          if (s.result != null) ...[
            const SizedBox(height: 12),
            NoteCard(
              label: 'Result',
              icon: Icons.check_circle_outline,
              note: s.result!,
              base: s.base,
              highlight: true,
            ),
            const SizedBox(height: 8),
            Text(
              s.explanation ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shows one copy of the note. Fields that differ from the base version
/// are marked "changed" so you can see where the copies disagree.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.label,
    required this.icon,
    required this.note,
    required this.base,
    this.buttons = const [],
    this.highlight = false,
  });

  final String label;
  final IconData icon;
  final Note note;
  final Note base;
  final List<Widget> buttons;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: highlight ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label, style: theme.textTheme.titleMedium),
                ),
                Text(
                  formatTime(note.updatedAt),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            _field(context, 'Title', note.title, note.title != base.title),
            _field(context, 'Body', note.body, note.body != base.body),
            _field(
              context,
              'Pinned',
              note.pinned ? 'yes' : 'no',
              note.pinned != base.pinned,
            ),
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: buttons),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String name, String value, bool changed) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(name, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: changed ? FontWeight.bold : null,
              ),
            ),
          ),
          if (changed)
            Text(
              'changed',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.tertiary,
              ),
            ),
        ],
      ),
    );
  }
}
```

## On screen

The AppBar says "Conflicts", with a reset icon on the right. At first there are two cards and no result. The "Local (offline edit)" card shows 10:05 AM, Title "Weekend groceries" in bold marked "changed", Body "Milk and eggs", Pinned "no", and the buttons "Edit local title" and "Toggle local pin". The "Server" card shows 10:12 AM, Title "Groceries", Body "Milk, eggs and bread" in bold marked "changed", Pinned "no", and the buttons "Edit server body" and "Edit server title". Below them the toggle has "Last write wins" selected, then a "Resolve" button.

Tapping "Resolve" with "Last write wins" adds a highlighted "Result" card that copies the server version (Title "Groceries", Body "Milk, eggs and bread", 10:12 AM), with the line "Server was newer; local title change lost". Choosing "Field merge" clears the old result; tapping "Resolve" again shows a Result with Title "Weekend groceries" and Body "Milk, eggs and bread", both marked "changed", and the line "Merged: local title + server body". This is the moment in the mockup.

The edit buttons let you try other cases. "Edit local title" switches the local title between "Weekend groceries" and "Groceries" and moves the local time later; "Toggle local pin" flips the local pinned value; "Edit server body" switches the server body between "Milk, eggs and bread" and "Milk and eggs"; "Edit server title" switches the server title between "Groceries" and "Shopping list". Each edit also clears the result. If you make the local copy newer than the server and resolve with "Last write wins", the line becomes something like "Local was newer; server body change lost". If you tap "Edit server title" so both sides changed the title, "Field merge" then "Resolve" shows "Both changed the title; ask the user. For now: local title + server body". The reset icon returns everything to the starting conflict.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `ConflictsScreen` as home, so the snippet's `ConflictsApp` wrapper is not needed. The app uses the series' shared indigo theme instead of the snippet's purple seed.
- `ConflictsScreen`'s AppBar keeps `title: const Text('Conflicts')` and its reset action, and `LessonInfoButton(lessonId: 84)` is added after the reset button. That actions list is not `const`, because the reset button's callback is not a constant. `Note`, `lastWriteWins`, `fieldMerge`, `explain`, `ConflictNotifier`, `ConflictsScreen` and `NoteCard` keep the snippet's names and behavior.
- The note copies are plain in-memory Dart objects, so the lesson builds for the web.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
// ---- Model ----

/// One copy of a note. [updatedAt] tells us which copy was written last,
/// which is how a sync can detect that two copies disagree.
class Note {
  const Note({
    required this.title,
    required this.body,
    required this.pinned,
    required this.updatedAt,
  });

  final String title;
  final String body;
  final bool pinned;
  final DateTime updatedAt;

  Note copyWith({
    String? title,
    String? body,
    bool? pinned,
    DateTime? updatedAt,
  }) => Note(
    title: title ?? this.title,
    body: body ?? this.body,
    pinned: pinned ?? this.pinned,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

enum Strategy { lastWriteWins, fieldMerge }

// ---- Conflict resolution ----

/// Keeps the whole record with the newest timestamp and drops the other.
Note lastWriteWins(Note local, Note server) =>
    local.updatedAt.isAfter(server.updatedAt) ? local : server;

/// Per field: take the local value if the local copy changed it from
/// [base], otherwise take the server value.
///
/// When both sides changed the same field to different values, this still
/// prefers local. A real app should notice that case and ask the user.
Note fieldMerge(Note base, Note local, Note server) {
  final newest = local.updatedAt.isAfter(server.updatedAt)
      ? local.updatedAt
      : server.updatedAt;
  return Note(
    title: local.title != base.title ? local.title : server.title,
    body: local.body != base.body ? local.body : server.body,
    pinned: local.pinned != base.pinned ? local.pinned : server.pinned,
    updatedAt: newest,
  );
}

String _joinFields(List<String> fields) {
  if (fields.length <= 1) return fields.join();
  return '${fields.sublist(0, fields.length - 1).join(', ')} and ${fields.last}';
}

/// One plain-English line about what the chosen strategy kept or lost.
String explain(Strategy strategy, Note base, Note local, Note server) {
  final localChanged = <String>[
    if (local.title != base.title) 'title',
    if (local.body != base.body) 'body',
    if (local.pinned != base.pinned) 'pinned',
  ];
  final serverChanged = <String>[
    if (server.title != base.title) 'title',
    if (server.body != base.body) 'body',
    if (server.pinned != base.pinned) 'pinned',
  ];

  if (strategy == Strategy.lastWriteWins) {
    final localWins = local.updatedAt.isAfter(server.updatedAt);
    final winner = localWins ? 'Local' : 'Server';
    final loser = localWins ? 'server' : 'local';
    final dropped = localWins ? serverChanged : localChanged;
    if (dropped.isEmpty) return '$winner was newer; nothing was lost';
    return '$winner was newer; $loser ${_joinFields(dropped)} '
        '${dropped.length == 1 ? 'change' : 'changes'} lost';
  }

  final both = localChanged.where(serverChanged.contains).toList();
  final clashes = both.where((field) {
    switch (field) {
      case 'title':
        return local.title != server.title;
      case 'body':
        return local.body != server.body;
      default:
        return local.pinned != server.pinned;
    }
  }).toList();

  final parts = <String>[
    for (final f in localChanged)
      if (!clashes.contains(f)) 'local $f',
    for (final f in serverChanged)
      if (!localChanged.contains(f)) 'server $f',
    for (final f in clashes) 'local $f (both changed it)',
  ];
  if (clashes.isNotEmpty) {
    return 'Both changed the ${_joinFields(clashes)}; ask the user. '
        'For now: ${parts.join(' + ')}';
  }
  if (parts.isEmpty) return 'Merged: neither side changed anything';
  return 'Merged: ${parts.join(' + ')}';
}

// ---- State ----

class ConflictState {
  const ConflictState({
    required this.base,
    required this.local,
    required this.server,
    required this.strategy,
    this.result,
    this.explanation,
  });

  /// The version both copies started from, before they went apart.
  final Note base;
  final Note local;
  final Note server;
  final Strategy strategy;
  final Note? result;
  final String? explanation;
}

class ConflictNotifier extends Notifier<ConflictState> {
  // A pretend clock so every edit gets a later, predictable time.
  DateTime _clock = DateTime(2026, 12, 21, 10, 20);

  DateTime _tick() {
    _clock = _clock.add(const Duration(minutes: 3));
    return _clock;
  }

  @override
  ConflictState build() {
    _clock = DateTime(2026, 12, 21, 10, 20);
    final base = Note(
      title: 'Groceries',
      body: 'Milk and eggs',
      pinned: false,
      updatedAt: DateTime(2026, 12, 21, 9),
    );
    return ConflictState(
      base: base,
      // Edited offline on this device: the title changed.
      local: base.copyWith(
        title: 'Weekend groceries',
        updatedAt: DateTime(2026, 12, 21, 10, 5),
      ),
      // Edited on another device and saved to the server: the body changed.
      server: base.copyWith(
        body: 'Milk, eggs and bread',
        updatedAt: DateTime(2026, 12, 21, 10, 12),
      ),
      strategy: Strategy.lastWriteWins,
    );
  }

  /// Any edit clears an old result, because it no longer matches the copies.
  void _update({Note? local, Note? server, Strategy? strategy}) {
    state = ConflictState(
      base: state.base,
      local: local ?? state.local,
      server: server ?? state.server,
      strategy: strategy ?? state.strategy,
    );
  }

  void editLocalTitle() => _update(
    local: state.local.copyWith(
      title: state.local.title == 'Weekend groceries'
          ? 'Groceries'
          : 'Weekend groceries',
      updatedAt: _tick(),
    ),
  );

  void toggleLocalPinned() => _update(
    local: state.local.copyWith(
      pinned: !state.local.pinned,
      updatedAt: _tick(),
    ),
  );

  void editServerBody() => _update(
    server: state.server.copyWith(
      body: state.server.body == 'Milk, eggs and bread'
          ? 'Milk and eggs'
          : 'Milk, eggs and bread',
      updatedAt: _tick(),
    ),
  );

  void editServerTitle() => _update(
    server: state.server.copyWith(
      title: state.server.title == 'Groceries' ? 'Shopping list' : 'Groceries',
      updatedAt: _tick(),
    ),
  );

  void chooseStrategy(Strategy strategy) => _update(strategy: strategy);

  void resolve() {
    final s = state;
    final result = s.strategy == Strategy.lastWriteWins
        ? lastWriteWins(s.local, s.server)
        : fieldMerge(s.base, s.local, s.server);
    state = ConflictState(
      base: s.base,
      local: s.local,
      server: s.server,
      strategy: s.strategy,
      result: result,
      explanation: explain(s.strategy, s.base, s.local, s.server),
    );
  }

  void reset() => state = build();
}

final conflictProvider = NotifierProvider<ConflictNotifier, ConflictState>(
  ConflictNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 84,
  title: 'Conflict resolution basics',
  notesAsset: '84-conflict-resolution.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: ConflictsScreen()),
);

void main() => runApp(lessonApp);

String formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

class ConflictsScreen extends ConsumerWidget {
  const ConflictsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(conflictProvider);
    final n = ref.read(conflictProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conflicts'),
        actions: [
          IconButton(
            tooltip: 'Reset',
            onPressed: n.reset,
            icon: const Icon(Icons.restart_alt),
          ),
          LessonInfoButton(lessonId: 84),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          NoteCard(
            label: 'Local (offline edit)',
            icon: Icons.phone_android,
            note: s.local,
            base: s.base,
            buttons: [
              OutlinedButton(
                onPressed: n.editLocalTitle,
                child: const Text('Edit local title'),
              ),
              OutlinedButton(
                onPressed: n.toggleLocalPinned,
                child: const Text('Toggle local pin'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NoteCard(
            label: 'Server',
            icon: Icons.cloud_outlined,
            note: s.server,
            base: s.base,
            buttons: [
              OutlinedButton(
                onPressed: n.editServerBody,
                child: const Text('Edit server body'),
              ),
              OutlinedButton(
                onPressed: n.editServerTitle,
                child: const Text('Edit server title'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<Strategy>(
            segments: const [
              ButtonSegment(
                value: Strategy.lastWriteWins,
                label: Text('Last write wins'),
              ),
              ButtonSegment(
                value: Strategy.fieldMerge,
                label: Text('Field merge'),
              ),
            ],
            selected: {s.strategy},
            onSelectionChanged: (set) => n.chooseStrategy(set.first),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: n.resolve,
            icon: const Icon(Icons.merge_type),
            label: const Text('Resolve'),
          ),
          if (s.result != null) ...[
            const SizedBox(height: 12),
            NoteCard(
              label: 'Result',
              icon: Icons.check_circle_outline,
              note: s.result!,
              base: s.base,
              highlight: true,
            ),
            const SizedBox(height: 8),
            Text(
              s.explanation ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shows one copy of the note. Fields that differ from the base version
/// are marked "changed" so you can see where the copies disagree.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.label,
    required this.icon,
    required this.note,
    required this.base,
    this.buttons = const [],
    this.highlight = false,
  });

  final String label;
  final IconData icon;
  final Note note;
  final Note base;
  final List<Widget> buttons;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: highlight ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label, style: theme.textTheme.titleMedium),
                ),
                Text(
                  formatTime(note.updatedAt),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            _field(context, 'Title', note.title, note.title != base.title),
            _field(context, 'Body', note.body, note.body != base.body),
            _field(
              context,
              'Pinned',
              note.pinned ? 'yes' : 'no',
              note.pinned != base.pinned,
            ),
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: buttons),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String name, String value, bool changed) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(name, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: changed ? FontWeight.bold : null,
              ),
            ),
          ),
          if (changed)
            Text(
              'changed',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.tertiary,
              ),
            ),
        ],
      ),
    );
  }
}
```
