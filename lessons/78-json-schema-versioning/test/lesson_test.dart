import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_78_json_schema_versioning/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'JSON schema';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 78);
    expect(lesson.notesAsset, '78-json-schema-versioning.md');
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

  group('78 JSON serialization and schema versioning', () {
    Future<void> pick(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    test('v1 JSON is migrated: no pinned field, defaults applied', () {
      final note = Note.fromJson({'title': 'Buy milk'});
      expect(note.title, 'Buy milk');
      expect(note.pinned, isFalse);
      expect(note.tags, isEmpty);
    });

    test('v2 JSON keeps pinned and tags and ignores unknown fields', () {
      final note = Note.fromJson({
        'schemaVersion': 2,
        'title': 'Read',
        'pinned': true,
        'tags': ['books', 7],
        'color': 'red',
      });
      expect(note.title, 'Read');
      expect(note.pinned, isTrue);
      expect(note.tags, ['books']);
    });

    test('missing title falls back to a default, and saving writes v2', () {
      final note = Note.fromJson({'schemaVersion': 2});
      expect(note.title, '(untitled)');
      expect(note.toJson()['schemaVersion'], 2);
      expect(
        Note.fromJson(const Note(title: 'Plan trip', pinned: true).toJson())
            .pinned,
        isTrue,
      );
    });

    testWidgets('starts with the sample buttons and a prompt', (tester) async {
      await open(tester);
      for (final label in [
        'v1 (old)',
        'v2 (current)',
        'Unknown fields',
        'Corrupt JSON',
      ]) {
        expect(find.widgetWithText(OutlinedButton, label), findsOneWidget);
      }
      expect(find.text('Pick a sample'), findsOneWidget);
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('v1 (old) decodes with defaults and says it was migrated', (
      tester,
    ) async {
      await open(tester);
      await pick(tester, 'v1 (old)');
      expect(find.text('{"title":"Buy milk"}'), findsOneWidget);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(
        find.text('pinned: false\ntags: none\nMigrated from v1'),
        findsOneWidget,
      );
    });

    testWidgets('v2 (current) shows pinned and tags, not migrated', (
      tester,
    ) async {
      await open(tester);
      await pick(tester, 'v2 (current)');
      expect(find.text('Plan trip'), findsOneWidget);
      expect(find.text('pinned: true\ntags: travel'), findsOneWidget);
      expect(find.textContaining('Migrated from v1'), findsNothing);
    });

    testWidgets('unknown fields are ignored', (tester) async {
      await open(tester);
      await pick(tester, 'Unknown fields');
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('pinned: false\ntags: none'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('corrupt JSON shows a friendly message instead of crashing', (
      tester,
    ) async {
      await open(tester);
      await pick(tester, 'v2 (current)');
      await pick(tester, 'Corrupt JSON');
      expect(tester.takeException(), isNull);
      expect(
        find.text('Could not read saved note; using defaults'),
        findsOneWidget,
      );
      expect(find.byType(Card), findsNothing);
      expect(find.text('Plan trip'), findsNothing);
    });
  });
}
