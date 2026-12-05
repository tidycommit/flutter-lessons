import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_75_capstone/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lesson_kit/lesson_kit.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Capstone';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 75);
    expect(lesson.notesAsset, '75-capstone.md');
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

  group('75 Capstone mini feature', () {
    testWidgets('shows the chip, the form and the two fake ideas', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Experimental'), findsOneWidget);
      expect(find.text('New idea'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Add idea'), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Offline notes'), findsOneWidget);
    });

    testWidgets('shows a spinner while the ideas load', (tester) async {
      await tester.pumpWidget(lessonApp);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('an empty title shows a validation message', (tester) async {
      await open(tester);
      await tester.tap(find.text('Add idea'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a title'), findsOneWidget);
      expect(find.text('Idea saved'), findsNothing);
    });

    testWidgets('a real title shows a SnackBar and a new row', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Widgets');
      await tester.tap(find.text('Add idea'));
      await tester.pumpAndSettle();
      expect(find.text('Idea saved'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Widgets'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(find.text('Enter a title'), findsNothing);
    });

    testWidgets('"boom" opens the Could not save alert', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'boom');
      await tester.tap(find.text('Add idea'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save'), findsOneWidget);
      expect(find.textContaining('Server said no'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save'), findsNothing);
      expect(find.widgetWithText(ListTile, 'boom'), findsNothing);
      expect(find.text('Idea saved'), findsNothing);
    });

    testWidgets('a row opens /capstone/:id with a back arrow', (tester) async {
      await open(tester);
      await tester.tap(find.text('Offline notes'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Idea'), findsOneWidget);
      expect(find.text('Offline notes'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byTooltip('Lesson notes'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('an unknown id shows Not found', (tester) async {
      await open(tester);
      final router = GoRouter.of(tester.element(find.byType(IdeasPage)));
      router.go('/capstone/99');
      await tester.pumpAndSettle();
      expect(find.text('Not found'), findsOneWidget);
    });

    testWidgets('the repository and the flag can be overridden', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repoProvider.overrideWithValue(FakeIdeaRepository()),
            experimentalProvider.overrideWithValue(false),
          ],
          child: LessonScope(
            lesson: lesson,
            child: MaterialApp.router(
              routerConfig: GoRouter(
                initialLocation: '/capstone',
                routes: CapstoneRoutes.routes,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Experimental'), findsNothing);
      expect(find.text('Dark mode'), findsOneWidget);
    });

    test('the fake repository adds ideas with the next id', () async {
      final repo = FakeIdeaRepository();
      final idea = await repo.add('Widgets');
      expect(idea.id, 3);
      expect((await repo.list()).map((i) => i.title), [
        'Dark mode',
        'Offline notes',
        'Widgets',
      ]);
      expect(() => repo.add('BOOM'), throwsException);
    });
  });
}
