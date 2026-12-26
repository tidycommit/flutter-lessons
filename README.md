# flutter-lessons

Daily Flutter lessons, each with a short explanation and a runnable example.

Every lesson is its own small Flutter project under `lessons/`. Open a lesson
folder and run it, and you get just that lesson's app: the snippet's own
screen and AppBar, plus an info button in the AppBar that opens the lesson
text in a bottom sheet, so you can read the lesson right next to the running
code. The same text sits in the folder as plain markdown, readable on GitHub.

## Run a lesson

You need the Flutter SDK (developed with Flutter 3.47.5 / Dart 3.13).

```sh
cd lessons/24-named-routes
flutter run -d chrome    # run in the browser
flutter run              # or pick a connected device or emulator
```

`flutter run` fetches the packages on first use. The projects are set up for
the web. To run one on a phone or emulator, add the mobile runners once in
that folder with `flutter create --platforms android,ios .` (they are not
committed).

Inside one lesson:

```sh
flutter analyze
flutter test
flutter build web --release
```

## Check every lesson

```sh
scripts/check.sh          # shared package and all lessons
scripts/check.sh 07 34    # only lessons/07-* and lessons/34-*
```

On Windows, use the PowerShell version. It works in Windows PowerShell 5.1
and PowerShell 7 (`pwsh`, also on macOS and Linux):

```powershell
.\scripts\check.ps1          # shared package and all lessons
.\scripts\check.ps1 07 34    # only lessons/07-* and lessons/34-*
```

If the execution policy blocks local scripts, run it like this instead:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/check.ps1
powershell -ExecutionPolicy Bypass -File scripts/check.ps1 07 34
```

Both scripts run `flutter pub get`, `flutter analyze` and `flutter test` in
`packages/lesson_kit` and each lesson project, and print the test count for
each. They exit non-zero if anything fails, including a lesson number that
matches no folder. The repo has no CI, so run one before pushing.

## Folder layout

```
lessons/
  01-hello-app/               One standalone Flutter project per lesson
    01-hello-app.md           Lesson text (bundled as the notes asset)
    pubspec.yaml              Only the packages this lesson needs
    pubspec.lock
    analysis_options.yaml
    lib/main.dart             main(), the lesson info and the example code
    test/lesson_test.dart     Tests for this lesson
    web/                      Web runner from `flutter create`
  ...
  37-shared-dialog/
  38-shared-tabs/
  39-breakpoints/
  40-semantics/
  41-riverpod-counter/
  42-watch-vs-read/
  43-consumer/
  44-async-notifier/
  45-provider-overrides/
  46-keepalive-session/
  47-side-effects/
  48-go-router-basics/
  49-route-params/
  50-shell-route/
  51-auth-redirect/
  52-feature-routes/
  53-deep-links/
  54-dio-basics/
  55-dio-interceptors/
  56-repository-riverpod/
  57-error-mapping/
  58-graphql-post/
  59-feature-flags/
  60-app-shapes/
  61-feature-skeleton/
  62-programmatic-vs-sdui/
  63-test-harness/
  64-method-channel/
  65-logging/
  66-localization/
  67-widget-test-helper/
  68-mocktail/
  69-golden-tests/
  70-e2e-overview/
  71-design-system-checklist/
  72-host-shell/
  73-read-a-feature/
  74-session-ui/
  75-capstone/
  76-shared-preferences/
  77-secure-storage/
  78-json-schema-versioning/
  79-cache-first/
  80-local-tables/
  81-optimistic-ui/
  82-offline-queue/
  83-connectivity-ui/
  84-conflict-resolution/
  85-offline-notes-recap/
  86-implicit-animations/
  87-animated-switcher/
  88-explicit-animations/
  89-hero-transitions/
packages/
  lesson_kit/                 Shared code, used as a path dependency
    lib/src/lesson_info.dart        LessonInfo: id, title, notes asset
    lib/src/lesson_app.dart         LessonApp (MaterialApp + theme) and LessonScope
    lib/src/lesson_info_button.dart Info action that opens the lesson's notes
    lib/src/lesson_notes.dart       Loads the notes asset into a bottom sheet
    lib/src/simple_markdown.dart    Minimal markdown renderer
scripts/
  check.sh                    analyze + test across every project
```

Lessons 01–40 have no third-party runtime packages. From lesson 41 on, the
Riverpod lessons (41 through 47, 56, 57, 59, 61, 63, 74, 75, and 79 through 85) add
`flutter_riverpod`, each to its own `pubspec.yaml` only. Lessons 48 through
53, 61, and 75 add `go_router` the same way. Lessons 54 through 58 add `dio`.
Lesson 66 adds `flutter_localizations` (SDK). Lesson 68 adds `mocktail` as
a dev dependency. Lessons 70 through 73, 76 through 78, and 86 through 89 add no packages.

## Adding a lesson

Each daily lesson is a new folder. For example, a lesson 90 on a Hero
animation, dated 2026-12-27:

1. **Create the project** from the repo root:

   ```sh
   flutter create --empty --platforms web \
     --project-name lesson_90_hero lessons/90-hero
   cd lessons/90-hero
   rm -rf README.md .idea *.iml
   cp ../89-hero-transitions/analysis_options.yaml .
   ```

2. **pubspec.yaml:** set the description to `"Lesson 90: Hero animation"`,
   then add the shared package and the notes asset:

   ```yaml
   dependencies:
     flutter:
       sdk: flutter
     lesson_kit:
       path: ../../packages/lesson_kit

   flutter:
     uses-material-design: true
     assets:
       - 90-hero.md
   ```

   Add any package the lesson needs here (`flutter pub add <name>`), and
   mention that command in the lesson text.

3. **Text:** add `90-hero.md`. Start it with `# Lesson 90: Hero animation`
   (the test checks that this heading matches the lesson info), then a
   `**Date:**` line, the explanation, the original snippet verbatim under
   `## Code`, a `## How it is adapted in this app` note, and the final
   `lib/main.dart` (after the imports) under `## Example`.

4. **lib/main.dart:**

   ```dart
   import 'package:flutter/material.dart';

   import 'package:lesson_kit/lesson_kit.dart';

   /// This lesson, as the info button and the notes heading see it.
   const lesson = LessonInfo(
     id: 90,
     title: 'Hero animation',
     notesAsset: '90-hero.md',
   );

   /// The whole lesson app; `main` runs it and the tests pump it.
   const lessonApp = LessonApp(lesson: lesson, home: Lesson90Hero());

   void main() => runApp(lessonApp);

   class Lesson90Hero extends StatelessWidget {
     const Lesson90Hero({super.key});

     @override
     Widget build(BuildContext context) {
       return Scaffold(
         appBar: AppBar(
           title: const Text('Hero Tip'), // exactly as in the snippet
           actions: const [LessonInfoButton(lessonId: 90)],
         ),
         body: const Placeholder(),
       );
     }
   }
   ```

5. **test/lesson_test.dart:** copy it from a recent lesson and set
   `expectedAppBarTitle` to the snippet's AppBar title. The shared tests check
   the lesson info, the AppBar (title, default colors, info action, no back
   arrow on the first screen), and that the notes open with the right
   heading. Add tests for what the lesson teaches below them.

6. In `web/index.html` and `web/manifest.json`, set the title to
   `Lesson 90`.

7. Run `flutter analyze && flutter test` in the folder (or
   `scripts/check.sh 90`), then `flutter run -d chrome` to try it.

### The AppBar rule

Each lesson uses its snippet's own AppBar, with the info action added.

- The first screen returns the snippet's `Scaffold` with the AppBar exactly
  as written: the same title text and any styling such as `backgroundColor`
  or `foregroundColor`. The only addition is
  `actions: const [LessonInfoButton(lessonId: NN)]`. If the snippet already
  has actions, add the info button to that list. Leave the list non-const
  when another action's callback is not a constant (lesson 44's reload
  button).
- The first screen is the app's home, so it has no back arrow, as in the
  snippet. Screens the lesson pushes itself keep their snippet AppBar and
  its back arrow; they don't need the info action.
- If a snippet has no AppBar, don't invent a title. Ask the teacher for one.
- If the snippet's own `MaterialApp` is the lesson (named routes in lesson
  24 and 63, `ThemeData` in lesson 32, `MaterialApp.router` for `go_router`
  in lessons 48 through 53 and 61, or localizations in lesson 66), keep it,
  and wrap it in `LessonScope(lesson: lesson, child: ...)` instead of using
  `LessonApp`, so
  the info button can still find the notes. The first screen still has the
  info button and no back arrow: the lesson is the whole app, so there is
  no outer lessons list to pop. Screens the router pushes keep their own
  way back (`context.pop()`, or `context.go('/')` when the snippet says so).
- Do not const-call a widget whose constructor asserts on its arguments.
  `NavigationBar` and `BottomNavigationBar` are not const constructors for
  that reason. Keep a const list literal for the arguments that can be
  const, such as `destinations: const [...]` in lesson 46 or `items: const
  [...]` in lesson 50.
- Lesson-local helpers that illustrate an idea, such as lesson 31's
  `AppButton`, lesson 33's `AppTokens`, lesson 35's `AppTextField` and
  `PhoneNumberFormatter`, lesson 36's `AppAlert`, lesson 37's
  `showAppConfirmDialog`, lesson 38's `AppTabs`, lesson 39's `breakpointFor`,
  lesson 40's `StarRating`, lessons 41–43's `Counter` and `counterProvider`,
  lesson 43's `StaticHeader`, lesson 44's `FakeItems`, lesson 45's
  `TodoRepository`, lesson 46's `Session`, lesson 47's `LoadStatus`, or
  lesson 49's `fruitColors`, lesson 50's `AppShell` and `TabPage`,
  lesson 51's sign-in flag, lesson 52's `HomeRoutes` and `OrdersRoutes`,
  lesson 53's `LinkBox`, lesson 54's `PostRepository`, lesson 55's
  `FlakyAdapter`, lesson 56's `PostsRepository` and `Post`, lesson 57's
  `AppFailure` and `fromDio`, lesson 58's `FakeGraphQlAdapter` and
  `fetchHeroName`, lesson 59's `FeatureFlags`, lesson 60's `AppShape`,
  lesson 61's `NotesRepository` and `NotesRoutes`, lesson 62's `inflate`,
  lesson 63's `DataSetNotifier`, lesson 64's `DeviceInfoApi`,
  `ChannelDeviceInfoApi` and `FakeDeviceInfoApi`, lesson 65's `AppLog`,
  lesson 66's `AppStrings`, lesson 67's `testApp` and `SampleCounter`,
  lesson 68's `TodoRepository` and `TodoNotifier`, lesson 69's
  `MyCard`, lesson 70's `E2eLesson`, lesson 71's `UiChecklist`, lesson 72's
  `HostShell`, lesson 73's `FeatureStep` and `steps`, lesson 74's
  `SessionNotifier` and `sessionProvider`, lesson 75's `Tokens`,
  `AppButton`, `AppTextField`, `Idea`, `IdeaRepository`, `FakeIdeaRepository`
  and `CapstoneRoutes`, lesson 76's `KeyValueStore` and
  `MemoryKeyValueStore`, lesson 77's `SecureTokenStore` and
  `InMemorySecureTokenStore`, lesson 78's `Note`, lesson 79's
  `ArticlesRepository`, `InMemoryArticlesRepository` and `ArticlesNotifier`,
  lesson 80's `NotesDb`, `FakeNotesDb` and `NotesQueryNotifier`, lesson 81's
  `FakeTasksApi` and `TasksNotifier`, or lesson 82's `FakeServer`,
  `QueueStore`, `InMemoryQueueStore` and `NotesQueueNotifier`, lesson 83's
  `ConnectivityService`, `FakeConnectivity` and `OnlineStatus`, lesson 84's
  `lastWriteWins`, `fieldMerge` and `ConflictNotifier`, lesson 85's
  `LocalStore`, `FakeNotesApi`, `mergeLastWriteWins` and `NotesNotifier`,
  lesson 87's `_SlideUpTransition`, lesson 88's two controllers, or lesson 89's
  `Place`, `places` and `PlaceBlock`, live in the lesson's
  own `main.dart`. Since
  every lesson is its own project, two lessons can use the same name.
