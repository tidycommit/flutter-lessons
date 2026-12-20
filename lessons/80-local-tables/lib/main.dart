import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
