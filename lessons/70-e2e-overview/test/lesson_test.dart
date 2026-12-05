import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_70_e2e_overview/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'E2E flows';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 70);
    expect(lesson.notesAsset, '70-e2e-overview.md');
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

  group('70 End-to-end UI flows', () {
    testWidgets('shows the YAML and the integration_test sketches', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('YAML-style flow'), findsOneWidget);
      expect(find.text('integration_test (Dart)'), findsOneWidget);
      expect(find.text(E2eLesson.yamlFlow), findsOneWidget);
      expect(find.text(E2eLesson.dartFlow), findsOneWidget);
      expect(find.textContaining('assertVisible: "Alpha"'), findsOneWidget);
      expect(find.textContaining('tester.tap'), findsOneWidget);
      expect(
        find.text(
          'Few critical paths. Share login as a helper. Most tests stay unit/widget.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the sketches are selectable text', (tester) async {
      await open(tester);
      expect(find.byType(SelectableText), findsNWidgets(2));
    });
  });
}
