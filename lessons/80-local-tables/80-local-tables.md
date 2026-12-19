# Lesson 80: Relational local data mindset

**Date:** Dec 17, 2026

A key-value store is great for simple settings, but once your data has structure and relationships, like notes that belong to notebooks or tasks that have due dates, you want a relational database. SQLite stores data as rows in tables, and Drift is a typed Dart layer on top of SQLite: it generates table classes and lets you write queries in Dart. The key habit is to think in tables, rows, and queries: filter rows with `where`, sort them with `orderBy`, limit them with `limit`, and connect related tables with a join.

Each table has typed columns and a primary key (`id`), and a relationship is stored as a foreign key, such as `notes.notebookId` pointing at a notebook's `id`. Keep the database behind a repository or interface so the UI never writes queries itself; it just asks for "notes in this notebook, sorted by title". In a real app you would add `drift` and `drift_flutter` (or `sqflite`), but they need native SQLite or code generation, so this demo puts a `NotesDb` interface in front of an in-memory `FakeNotesDb` with the same query-style API. That way it runs on the web. The list state uses a Riverpod `Notifier`, so run: flutter pub add flutter_riverpod. The grey box at the bottom shows the Drift query that matches the current filter and sort, so you can see how each tap translates into a query.

## Key points

- Tables have typed columns and a primary key (`id`).
- Queries are declarative: `where`, `orderBy`, `limit`.
- Relationships use a foreign key (`notes.notebookId`).
- Keep the database behind a repository; the UI never writes SQL.

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---- Rows: what a table row looks like ----

class NotebookRow {
  const NotebookRow({required this.id, required this.name});
  final int id;
  final String name;
}

class NoteRow {
  const NoteRow({
    required this.id,
    required this.notebookId, // foreign key -> notebooks.id
    required this.title,
    required this.createdAt,
  });
  final int id;
  final int notebookId;
  final String title;
  final DateTime createdAt;
}

/// A note joined with its notebook's name (like a SQL JOIN result).
class NoteWithNotebook {
  const NoteWithNotebook(this.note, this.notebookName);
  final NoteRow note;
  final String notebookName;
}

// ---- Database behind an interface ----
// A real app would implement this with Drift or sqflite. The in-memory fake
// keeps the same query-style API (filter, sort, join), so the lesson runs on
// the web without native SQLite or code generation.

abstract class NotesDb {
  List<NotebookRow> notebooks();
  List<NoteWithNotebook> queryNotes({int? notebookId, bool byTitle = false});
  NoteRow insertNote({required int notebookId, required String title});
}

class FakeNotesDb implements NotesDb {
  FakeNotesDb() {
    final base = DateTime(2026, 12, 10, 9);
    _insert(notebookId: 1, title: 'Sprint planning', createdAt: base);
    _insert(
      notebookId: 2,
      title: 'Grocery list',
      createdAt: base.add(const Duration(days: 1)),
    );
    _insert(
      notebookId: 1,
      title: 'Code review checklist',
      createdAt: base.add(const Duration(days: 2)),
    );
    _insert(
      notebookId: 2,
      title: 'Weekend hike plan',
      createdAt: base.add(const Duration(days: 3)),
    );
    _insert(
      notebookId: 1,
      title: 'Release notes draft',
      createdAt: base.add(const Duration(days: 4)),
    );
  }

  final _notebooks = const [
    NotebookRow(id: 1, name: 'Work'),
    NotebookRow(id: 2, name: 'Personal'),
  ];
  final _notes = <NoteRow>[];
  int _nextId = 1;
  DateTime _clock = DateTime(2026, 12, 15, 9);

  @override
  List<NotebookRow> notebooks() => List.of(_notebooks);

  @override
  List<NoteWithNotebook> queryNotes({int? notebookId, bool byTitle = false}) {
    // WHERE: keep rows whose notebookId matches (or all rows when null).
    final rows = _notes
        .where((n) => notebookId == null || n.notebookId == notebookId)
        .toList();
    // ORDER BY: title A–Z, or newest first.
    rows.sort(
      byTitle
          ? (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase())
          : (a, b) => b.createdAt.compareTo(a.createdAt),
    );
    // JOIN: look up each note's notebook name.
    return [
      for (final n in rows)
        NoteWithNotebook(
          n,
          _notebooks.firstWhere((b) => b.id == n.notebookId).name,
        ),
    ];
  }

  NoteRow _insert({
    required int notebookId,
    required String title,
    required DateTime createdAt,
  }) {
    final row = NoteRow(
      id: _nextId++,
      notebookId: notebookId,
      title: title,
      createdAt: createdAt,
    );
    _notes.add(row);
    return row;
  }

  @override
  NoteRow insertNote({required int notebookId, required String title}) {
    _clock = _clock.add(const Duration(hours: 1));
    return _insert(notebookId: notebookId, title: title, createdAt: _clock);
  }
}

final notesDbProvider = Provider<NotesDb>((ref) => FakeNotesDb());

// ---- State: the current filter and sort ----

class NotesQuery {
  const NotesQuery({this.notebookId, this.byTitle = false, this.revision = 0});
  final int? notebookId; // null = All
  final bool byTitle;

  /// Bumped after an insert so the list re-runs the query.
  final int revision;
}

class NotesQueryNotifier extends Notifier<NotesQuery> {
  int _added = 0;

  @override
  NotesQuery build() => const NotesQuery();

  void selectNotebook(int? id) => state = NotesQuery(
    notebookId: id,
    byTitle: state.byTitle,
    revision: state.revision,
  );

  void setByTitle(bool byTitle) => state = NotesQuery(
    notebookId: state.notebookId,
    byTitle: byTitle,
    revision: state.revision,
  );

  void addNote() {
    // "All" selected -> add to the default notebook, Work (id 1).
    final notebookId = state.notebookId ?? 1;
    _added++;
    ref
        .read(notesDbProvider)
        .insertNote(notebookId: notebookId, title: 'New note $_added');
    state = NotesQuery(
      notebookId: state.notebookId,
      byTitle: state.byTitle,
      revision: state.revision + 1,
    );
  }
}

final notesQueryProvider = NotifierProvider<NotesQueryNotifier, NotesQuery>(
  NotesQueryNotifier.new,
);

/// The Drift query that does the same thing, shown for learning.
String driftQueryFor(NotesQuery q) {
  final lines = <String>['select(notes)'];
  if (q.notebookId != null) {
    lines.add('  ..where((n) => n.notebookId.equals(ID))'
        .replaceFirst('ID', q.notebookId.toString()));
  }
  lines.add(
    q.byTitle
        ? '  ..orderBy([\n    (n) => OrderingTerm.asc(n.title),\n  ]);'
        : '  ..orderBy([\n    (n) => OrderingTerm.desc(n.createdAt),\n  ]);',
  );
  return lines.join('\n');
}

// ---- UI ----

void main() => runApp(const ProviderScope(child: LocalTablesApp()));

class LocalTablesApp extends StatelessWidget {
  const LocalTablesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF673AB7)),
    home: const NotesScreen(),
  );
}

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(notesQueryProvider);
    final db = ref.watch(notesDbProvider);
    final notifier = ref.read(notesQueryProvider.notifier);
    final notes = db.queryNotes(notebookId: q.notebookId, byTitle: q.byTitle);
    final notebooks = db.notebooks();

    return Scaffold(
      appBar: AppBar(title: const Text('Local tables')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: q.notebookId == null,
                  onSelected: (_) => notifier.selectNotebook(null),
                ),
                for (final b in notebooks)
                  ChoiceChip(
                    label: Text(b.name),
                    selected: q.notebookId == b.id,
                    onSelected: (_) => notifier.selectNotebook(b.id),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Text('Sort:'),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Newest')),
                    ButtonSegment(value: true, label: Text('Title')),
                  ],
                  selected: {q.byTitle},
                  onSelectionChanged: (s) => notifier.setByTitle(s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(child: Text('No notes in this notebook'))
                : ListView(
                    children: [
                      for (final item in notes)
                        ListTile(
                          leading: const Icon(Icons.note_outlined),
                          title: Text(item.note.title),
                          trailing: Chip(
                            label: Text(item.notebookName),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: FilledButton.icon(
              onPressed: notifier.addNote,
              icon: const Icon(Icons.add),
              label: const Text('Add note'),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Equivalent Drift query',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  driftQueryFor(q),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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

The AppBar says "Local tables". Below it is a row of notebook filter chips, "All", "Work", and "Personal", with "All" selected at first, then a "Sort:" label with a Newest / Title toggle set to "Newest". The list shows all five notes, newest first: "Release notes draft" (Work), "Weekend hike plan" (Personal), "Code review checklist" (Work), "Grocery list" (Personal), and "Sprint planning" (Work), each with a small notebook label on the right. At the bottom are an "Add note" button and a grey box titled "Equivalent Drift query" showing `select(notes)` followed by an `orderBy` on `createdAt` descending. Tapping "Work" keeps only the three Work notes and adds `..where((n) => n.notebookId.equals(1))` to the query box; "Personal" shows the two Personal notes with `equals(2)`; "All" removes the `where` line. Switching the sort to "Title" reorders the list A to Z and changes the query to `OrderingTerm.asc(n.title)`. Tapping "Add note" inserts a new row named "New note 1", "New note 2", and so on, into the selected notebook, or into "Work" when "All" is selected, and the list updates right away in the current sort order.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `NotesScreen` as home, so the snippet's `LocalTablesApp` wrapper is not needed. The app uses the series' shared indigo theme instead of the snippet's purple seed.
- `NotesScreen`'s AppBar keeps `title: const Text('Local tables')` and gets `actions: const [LessonInfoButton(lessonId: 80)]`. `NotesDb`, `FakeNotesDb`, `NotesQueryNotifier` and `NotesScreen` keep the snippet's names and behavior.
- The database is the in-memory `FakeNotesDb` behind the `NotesDb` interface, so the lesson runs on the web without native SQLite or code generation. `drift` and `sqflite` are not added; the grey box shows the equivalent Drift query.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
// ---- Rows: what a table row looks like ----

class NotebookRow {
  const NotebookRow({required this.id, required this.name});
  final int id;
  final String name;
}

class NoteRow {
  const NoteRow({
    required this.id,
    required this.notebookId, // foreign key -> notebooks.id
    required this.title,
    required this.createdAt,
  });
  final int id;
  final int notebookId;
  final String title;
  final DateTime createdAt;
}

/// A note joined with its notebook's name (like a SQL JOIN result).
class NoteWithNotebook {
  const NoteWithNotebook(this.note, this.notebookName);
  final NoteRow note;
  final String notebookName;
}

// ---- Database behind an interface ----
// A real app would implement this with Drift or sqflite. The in-memory fake
// keeps the same query-style API (filter, sort, join), so the lesson runs on
// the web without native SQLite or code generation.

abstract class NotesDb {
  List<NotebookRow> notebooks();
  List<NoteWithNotebook> queryNotes({int? notebookId, bool byTitle = false});
  NoteRow insertNote({required int notebookId, required String title});
}

class FakeNotesDb implements NotesDb {
  FakeNotesDb() {
    final base = DateTime(2026, 12, 10, 9);
    _insert(notebookId: 1, title: 'Sprint planning', createdAt: base);
    _insert(
      notebookId: 2,
      title: 'Grocery list',
      createdAt: base.add(const Duration(days: 1)),
    );
    _insert(
      notebookId: 1,
      title: 'Code review checklist',
      createdAt: base.add(const Duration(days: 2)),
    );
    _insert(
      notebookId: 2,
      title: 'Weekend hike plan',
      createdAt: base.add(const Duration(days: 3)),
    );
    _insert(
      notebookId: 1,
      title: 'Release notes draft',
      createdAt: base.add(const Duration(days: 4)),
    );
  }

  final _notebooks = const [
    NotebookRow(id: 1, name: 'Work'),
    NotebookRow(id: 2, name: 'Personal'),
  ];
  final _notes = <NoteRow>[];
  int _nextId = 1;
  DateTime _clock = DateTime(2026, 12, 15, 9);

  @override
  List<NotebookRow> notebooks() => List.of(_notebooks);

  @override
  List<NoteWithNotebook> queryNotes({int? notebookId, bool byTitle = false}) {
    // WHERE: keep rows whose notebookId matches (or all rows when null).
    final rows = _notes
        .where((n) => notebookId == null || n.notebookId == notebookId)
        .toList();
    // ORDER BY: title A–Z, or newest first.
    rows.sort(
      byTitle
          ? (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase())
          : (a, b) => b.createdAt.compareTo(a.createdAt),
    );
    // JOIN: look up each note's notebook name.
    return [
      for (final n in rows)
        NoteWithNotebook(
          n,
          _notebooks.firstWhere((b) => b.id == n.notebookId).name,
        ),
    ];
  }

  NoteRow _insert({
    required int notebookId,
    required String title,
    required DateTime createdAt,
  }) {
    final row = NoteRow(
      id: _nextId++,
      notebookId: notebookId,
      title: title,
      createdAt: createdAt,
    );
    _notes.add(row);
    return row;
  }

  @override
  NoteRow insertNote({required int notebookId, required String title}) {
    _clock = _clock.add(const Duration(hours: 1));
    return _insert(notebookId: notebookId, title: title, createdAt: _clock);
  }
}

final notesDbProvider = Provider<NotesDb>((ref) => FakeNotesDb());

// ---- State: the current filter and sort ----

class NotesQuery {
  const NotesQuery({this.notebookId, this.byTitle = false, this.revision = 0});
  final int? notebookId; // null = All
  final bool byTitle;

  /// Bumped after an insert so the list re-runs the query.
  final int revision;
}

class NotesQueryNotifier extends Notifier<NotesQuery> {
  int _added = 0;

  @override
  NotesQuery build() => const NotesQuery();

  void selectNotebook(int? id) => state = NotesQuery(
    notebookId: id,
    byTitle: state.byTitle,
    revision: state.revision,
  );

  void setByTitle(bool byTitle) => state = NotesQuery(
    notebookId: state.notebookId,
    byTitle: byTitle,
    revision: state.revision,
  );

  void addNote() {
    // "All" selected -> add to the default notebook, Work (id 1).
    final notebookId = state.notebookId ?? 1;
    _added++;
    ref
        .read(notesDbProvider)
        .insertNote(notebookId: notebookId, title: 'New note $_added');
    state = NotesQuery(
      notebookId: state.notebookId,
      byTitle: state.byTitle,
      revision: state.revision + 1,
    );
  }
}

final notesQueryProvider = NotifierProvider<NotesQueryNotifier, NotesQuery>(
  NotesQueryNotifier.new,
);

/// The Drift query that does the same thing, shown for learning.
String driftQueryFor(NotesQuery q) {
  final lines = <String>['select(notes)'];
  if (q.notebookId != null) {
    lines.add(
      '  ..where((n) => n.notebookId.equals(ID))'.replaceFirst(
        'ID',
        q.notebookId.toString(),
      ),
    );
  }
  lines.add(
    q.byTitle
        ? '  ..orderBy([\n    (n) => OrderingTerm.asc(n.title),\n  ]);'
        : '  ..orderBy([\n    (n) => OrderingTerm.desc(n.createdAt),\n  ]);',
  );
  return lines.join('\n');
}

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 80,
  title: 'Relational local data mindset',
  notesAsset: '80-local-tables.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: NotesScreen()),
);

void main() => runApp(lessonApp);

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(notesQueryProvider);
    final db = ref.watch(notesDbProvider);
    final notifier = ref.read(notesQueryProvider.notifier);
    final notes = db.queryNotes(notebookId: q.notebookId, byTitle: q.byTitle);
    final notebooks = db.notebooks();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local tables'),
        actions: const [LessonInfoButton(lessonId: 80)],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: q.notebookId == null,
                  onSelected: (_) => notifier.selectNotebook(null),
                ),
                for (final b in notebooks)
                  ChoiceChip(
                    label: Text(b.name),
                    selected: q.notebookId == b.id,
                    onSelected: (_) => notifier.selectNotebook(b.id),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Text('Sort:'),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Newest')),
                    ButtonSegment(value: true, label: Text('Title')),
                  ],
                  selected: {q.byTitle},
                  onSelectionChanged: (s) => notifier.setByTitle(s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(child: Text('No notes in this notebook'))
                : ListView(
                    children: [
                      for (final item in notes)
                        ListTile(
                          leading: const Icon(Icons.note_outlined),
                          title: Text(item.note.title),
                          trailing: Chip(
                            label: Text(item.notebookName),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: FilledButton.icon(
              onPressed: notifier.addNote,
              icon: const Icon(Icons.add),
              label: const Text('Add note'),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Equivalent Drift query',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  driftQueryFor(q),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
