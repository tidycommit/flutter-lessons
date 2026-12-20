import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_76_shared_preferences/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Settings store';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 76);
    expect(lesson.notesAsset, '76-shared-preferences.md');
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

  group('76 Key-value settings with shared_preferences', () {
    bool switchValue(WidgetTester tester, String label) => tester
        .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label))
        .value;

    test('MemoryKeyValueStore reads, writes and removes values', () async {
      final KeyValueStore store = MemoryKeyValueStore();
      expect(await store.getBool(Keys.dark), isNull);
      await store.setBool(Keys.dark, true);
      await store.setString(Keys.name, 'Alex');
      expect(await store.getBool(Keys.dark), isTrue);
      expect(await store.getString(Keys.name), 'Alex');
      await store.remove(Keys.name);
      expect(await store.getString(Keys.name), isNull);
    });

    testWidgets('loads the seeded display name from the store', (tester) async {
      await open(tester);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Compact list'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Display name'), findsOneWidget);
      expect(find.text('Alex'), findsOneWidget);
      expect(find.text('Loaded from store: Display name = Alex'), findsOneWidget);
      expect(switchValue(tester, 'Dark mode'), isFalse);
      expect(switchValue(tester, 'Compact list'), isFalse);
    });

    testWidgets('saving the name writes it and Reload reads it back', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Sam');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Saved: Display name = Sam'), findsOneWidget);
      await tester.tap(find.text('Reload from store'));
      await tester.pumpAndSettle();
      expect(find.text('Loaded from store: Display name = Sam'), findsOneWidget);
      expect(find.text('Sam'), findsOneWidget);
    });

    testWidgets('switches are written and survive a reload', (tester) async {
      await open(tester);
      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compact list'));
      await tester.pumpAndSettle();
      expect(switchValue(tester, 'Dark mode'), isTrue);
      expect(switchValue(tester, 'Compact list'), isTrue);
      await tester.tap(find.text('Reload from store'));
      await tester.pumpAndSettle();
      expect(switchValue(tester, 'Dark mode'), isTrue);
      expect(switchValue(tester, 'Compact list'), isTrue);
      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload from store'));
      await tester.pumpAndSettle();
      expect(switchValue(tester, 'Dark mode'), isFalse);
      expect(switchValue(tester, 'Compact list'), isTrue);
    });
  });
}
