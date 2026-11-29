import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 66,
  title: 'Localization basics',
  notesAsset: '66-localization.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
///
/// The snippet's own [MaterialApp] keeps locale, delegates, and
/// supported locales. A [LessonScope] around it lets the info button
/// find the notes.
const lessonApp = LessonScope(lesson: lesson, child: L10nDemoApp());

void main() => runApp(lessonApp);

const strings = <String, Map<String, String>>{
  'en': {'title': 'Notes', 'add': 'Add note'},
  'es': {'title': 'Notas', 'add': 'Añadir nota'},
};

class AppStrings {
  AppStrings(this.locale);
  final Locale locale;

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));

  String get(String key) => strings[locale.languageCode]![key]!;
  String get notesTitle => get('title');
  String get addNote => get('add');
}

class L10nDemoApp extends StatefulWidget {
  const L10nDemoApp({super.key});

  @override
  State<L10nDemoApp> createState() => _L10nDemoAppState();
}

class _L10nDemoAppState extends State<L10nDemoApp> {
  Locale _locale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: L10nPage(
        locale: _locale,
        onLocale: (l) => setState(() => _locale = l),
      ),
    );
  }
}

class L10nPage extends StatelessWidget {
  const L10nPage({super.key, required this.locale, required this.onLocale});
  final Locale locale;
  final ValueChanged<Locale> onLocale;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('l10n'),
        actions: const [LessonInfoButton(lessonId: 66)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.notesTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () {}, child: Text(s.addNote)),
            const SizedBox(height: 24),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'es', label: Text('ES')),
              ],
              selected: {locale.languageCode},
              onSelectionChanged: (v) => onLocale(Locale(v.first)),
            ),
          ],
        ),
      ),
    );
  }
}
