import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_80_local_tables/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Local tables';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 80);
    expect(lesson.notesAsset, '80-local-tables.md');
  });

  test('the notes start with the lesson heading', () {
    final firstLine = File(lesson.notesAsset).readAsLinesSync().first;
    expect(firstLine, '# ${lesson.heading}');
  });

  testWidgets("opens with its snippet's AppBar and the info button", (
    tester,
  ) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect((appBar.title! as Text).data, expectedAppBarTitle);
    // All snippets use default AppBar styling.
    expect(appBar.backgroundColor, isNull);
    expect(appBar.foregroundColor, isNull);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Lesson notes'),
      ),
      findsOneWidget,
    );
    // The lesson is the app's first screen, so there is nothing to go
    // back to.
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('the info button shows the lesson notes', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Lesson notes'));
    await tester.pumpAndSettle();
    expect(find.text(lesson.heading), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
  });

  group('80 Relational local data mindset', () {
    List<String> titles(WidgetTester tester) => tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((t) => (t.title! as Text).data!)
        .toList();

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
    }

    test('FakeNotesDb filters by notebook and sorts', () {
      final db = FakeNotesDb();
      expect(db.notebooks().map((b) => b.name), ['Work', 'Personal']);
      expect(db.queryNotes(), hasLength(5));
      expect(db.queryNotes().first.note.title, 'Release notes draft');
      final work = db.queryNotes(notebookId: 1);
      expect(work, hasLength(3));
      expect(work.every((n) => n.notebookName == 'Work'), isTrue);
      final byTitle = db.queryNotes(byTitle: true).map((n) => n.note.title);
      expect(byTitle.first, 'Code review checklist');
      db.insertNote(notebookId: 2, title: 'New note 1');
      expect(db.queryNotes(notebookId: 2), hasLength(3));
    });

    test('the Drift query text follows the filter and sort', () {
      expect(
        driftQueryFor(const NotesQuery()),
        'select(notes)\n  ..orderBy([\n    (n) => OrderingTerm.desc(n.createdAt),\n  ]);',
      );
      final filtered = driftQueryFor(
        const NotesQuery(notebookId: 2, byTitle: true),
      );
      expect(filtered, contains('..where((n) => n.notebookId.equals(2))'));
      expect(filtered, contains('OrderingTerm.asc(n.title)'));
    });

    testWidgets('starts with all notes, newest first', (tester) async {
      await open(tester);
      for (final label in ['All', 'Work', 'Personal']) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }
      expect(find.text('Sort:'), findsOneWidget);
      expect(titles(tester), [
        'Release notes draft',
        'Weekend hike plan',
        'Code review checklist',
        'Grocery list',
        'Sprint planning',
      ]);
      expect(find.text('Equivalent Drift query'), findsOneWidget);
      expect(find.textContaining('OrderingTerm.desc(n.createdAt)'), findsOneWidget);
    });

    testWidgets('notebook chips filter the list and the query', (tester) async {
      await open(tester);
      await tapText(tester, 'Work');
      expect(titles(tester), [
        'Release notes draft',
        'Code review checklist',
        'Sprint planning',
      ]);
      expect(
        find.textContaining('..where((n) => n.notebookId.equals(1))'),
        findsOneWidget,
      );
      await tapText(tester, 'Personal');
      expect(titles(tester), ['Weekend hike plan', 'Grocery list']);
      expect(
        find.textContaining('..where((n) => n.notebookId.equals(2))'),
        findsOneWidget,
      );
      await tapText(tester, 'All');
      expect(titles(tester), hasLength(5));
      expect(find.textContaining('..where('), findsNothing);
    });

    testWidgets('Title sort orders A to Z', (tester) async {
      await open(tester);
      await tapText(tester, 'Title');
      expect(titles(tester), [
        'Code review checklist',
        'Grocery list',
        'Release notes draft',
        'Sprint planning',
        'Weekend hike plan',
      ]);
      expect(find.textContaining('OrderingTerm.asc(n.title)'), findsOneWidget);
      await tapText(tester, 'Newest');
      expect(titles(tester).first, 'Release notes draft');
    });

    testWidgets('Add note inserts into the selected notebook', (tester) async {
      await open(tester);
      await tapText(tester, 'Personal');
      await tapText(tester, 'Add note');
      expect(titles(tester).first, 'New note 1');
      expect(titles(tester), hasLength(3));
      await tapText(tester, 'All');
      await tapText(tester, 'Add note');
      await tapText(tester, 'Work');
      expect(titles(tester), contains('New note 2'));
      expect(titles(tester), isNot(contains('New note 1')));
    });
  });
}
