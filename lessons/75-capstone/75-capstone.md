# Lesson 75: Capstone mini feature

**Date:** Dec 4, 2026

You made it to the last lesson. Today's demo is a tiny "Ideas" feature that uses almost everything from Phase 2 in one place: design tokens with shared AppButton and AppTextField, a Riverpod AsyncNotifier on top of a repository interface, a fake repository swapped in through ProviderScope (it plays the role of a fake Dio), go_router paths /capstone and /capstone/:id, an alert on error, a SnackBar on success, and a feature flag that shows or hides an "Experimental" chip.

The big idea is that every piece has one job and can be replaced: widgets only use tokens, the notifier only talks to the interface, the routes live in one feature list, and the app decides which repository and flag values to use. Try adding the idea "boom" to see the error alert. A real app would also add dio; this demo's fake repository needs no network, so it is not added.

Add the packages first: `flutter pub add flutter_riverpod go_router`

## Key points

- One small "Ideas" feature uses tokens with shared `AppButton` and `AppTextField`, a Riverpod `AsyncNotifier` on a repository interface, a fake repository swapped in through `ProviderScope`, and go_router paths `/capstone` and `/capstone/:id`.
- It also shows an alert on error, a SnackBar on success, and a feature flag for an "Experimental" chip.
- Every piece has one job and can be replaced: widgets only use tokens, the notifier only talks to the interface, the routes live in one feature list, and the app decides which repository and flag values to use.
- Try adding the idea "boom" to see the error alert.

This lesson needs `flutter_riverpod` and `go_router`. Each lesson is its own project, so if they are not already in this folder's `pubspec.yaml`, add them:

```sh
flutter pub add flutter_riverpod go_router
```

## Acceptance checklist

- [ ] No magic colors in the feature widgets
- [ ] No `print`
- [ ] Loading / error / data handled
- [ ] Repository overridable
- [ ] Routes composed as a feature list

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// 1. Tokens + shared widgets
class Tokens {
  static const gap = 12.0;
  static const brand = Color(0xFF3F51B5);
}

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Tokens.brand,
          minimumSize: const Size(120, 48),
        ),
        onPressed: onPressed,
        child: Text(label),
      );
}

class AppTextField extends StatelessWidget {
  const AppTextField(
      {super.key, required this.controller, required this.label, this.error});
  final TextEditingController controller;
  final String label;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          border: const OutlineInputBorder(),
        ),
      );
}

// 2. Repository interface + fake (stands in for Dio)
class Idea {
  const Idea(this.id, this.title);
  final int id;
  final String title;
}

abstract class IdeaRepository {
  Future<List<Idea>> list();
  Future<Idea> add(String title);
}

class FakeIdeaRepository implements IdeaRepository {
  final _items = <Idea>[const Idea(1, 'Dark mode'), const Idea(2, 'Offline notes')];
  static const _delay = Duration(milliseconds: 300);

  @override
  Future<List<Idea>> list() async {
    await Future<void>.delayed(_delay);
    return List.of(_items);
  }

  @override
  Future<Idea> add(String title) async {
    await Future<void>.delayed(_delay);
    if (title.toLowerCase() == 'boom') throw Exception('Server said no');
    final idea = Idea(_items.length + 1, title);
    _items.add(idea);
    return idea;
  }
}

final repoProvider =
    Provider<IdeaRepository>((ref) => throw UnimplementedError());
final experimentalProvider = Provider<bool>((ref) => false);

class IdeasNotifier extends AsyncNotifier<List<Idea>> {
  @override
  Future<List<Idea>> build() => ref.read(repoProvider).list();

  Future<void> add(String title) async {
    await ref.read(repoProvider).add(title);
    ref.invalidateSelf();
    await future;
  }
}

final ideasProvider =
    AsyncNotifierProvider<IdeasNotifier, List<Idea>>(IdeasNotifier.new);

// 4. Routes as a feature list
class CapstoneRoutes {
  static List<RouteBase> get routes => [
        GoRoute(
          path: '/capstone',
          builder: (context, state) => const IdeasPage(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  IdeaDetail(id: int.parse(state.pathParameters['id']!)),
            ),
          ],
        ),
      ];
}

final router = GoRouter(initialLocation: '/capstone', routes: CapstoneRoutes.routes);

void main() => runApp(
      ProviderScope(
        overrides: [
          repoProvider.overrideWithValue(FakeIdeaRepository()), // 3. fake
          experimentalProvider.overrideWithValue(true), // 6. flag on
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

class IdeasPage extends ConsumerStatefulWidget {
  const IdeasPage({super.key});

  @override
  ConsumerState<IdeasPage> createState() => _IdeasPageState();
}

class _IdeasPageState extends ConsumerState<IdeasPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _controller.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a title');
      return;
    }
    setState(() => _error = null);
    try {
      await ref.read(ideasProvider.notifier).add(title);
      if (!mounted) return;
      _controller.clear();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Idea saved')));
    } catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Could not save'),
          content: Text('$e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ideas = ref.watch(ideasProvider);
    final experimental = ref.watch(experimentalProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Capstone')),
      body: Padding(
        padding: const EdgeInsets.all(Tokens.gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (experimental) const Chip(label: Text('Experimental')),
            AppTextField(controller: _controller, label: 'New idea', error: _error),
            const SizedBox(height: Tokens.gap),
            AppButton(label: 'Add idea', onPressed: _save),
            const SizedBox(height: Tokens.gap),
            Expanded(
              child: ideas.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Could not load: $e')),
                data: (items) => ListView(
                  children: [
                    for (final i in items)
                      ListTile(
                        title: Text(i.title),
                        onTap: () => context.push('/capstone/${i.id}'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IdeaDetail extends ConsumerWidget {
  const IdeaDetail({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(ideasProvider).value ?? const <Idea>[];
    final idea = items.where((i) => i.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Idea')),
      body: Center(child: Text(idea?.title ?? 'Not found')),
    );
  }
}
```

## On screen

A "Capstone" AppBar. Below it an "Experimental" chip, a "New idea" text field with an "Add idea" button, then a list with "Dark mode" and "Offline notes" (a spinner shows briefly while loading). Tapping Add idea with an empty field shows "Enter a title" under the field; adding a real title shows an "Idea saved" SnackBar and the new row appears; adding "boom" opens a "Could not save" alert with OK. Tapping a row pushes an "Idea" screen showing that idea's title, with a back arrow.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp.router` stays, wrapped in `ProviderScope` and `LessonScope` so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`. A `Lesson75Capstone` widget replaces the snippet's `main` and top-level `router`: it creates a fresh `GoRouter`, `FakeIdeaRepository` and `ProviderScope` on each mount, so tests can open the app more than once, the same pattern as lessons 48–53 and 61. It keeps the snippet's two overrides.
- `IdeasPage`'s AppBar keeps `title: const Text('Capstone')` and gets `actions: const [LessonInfoButton(lessonId: 75)]`. The `Idea` detail screen keeps its snippet AppBar and the back arrow go_router gives it, with no info action. Everything else keeps the snippet's names and behavior.
- A real app would also add `dio` and put a Dio-backed class behind `IdeaRepository`. This demo's `FakeIdeaRepository` needs no network, so `dio` is not added.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 75,
  title: 'Capstone mini feature',
  notesAsset: '75-capstone.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
///
/// The project owns a nested `MaterialApp.router`, so the snippet's
/// `/capstone` paths stay inside this lesson. A [LessonScope] around it lets
/// the info button find the notes. Each mount builds its own [GoRouter],
/// [ProviderScope] and fake repository so a test can open the app more than
/// once.
const lessonApp = LessonScope(lesson: lesson, child: Lesson75Capstone());

void main() => runApp(lessonApp);

// 1. Tokens + shared widgets
class Tokens {
  static const gap = 12.0;
  static const brand = Color(0xFF3F51B5);
}

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: Tokens.brand,
      minimumSize: const Size(120, 48),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.error,
  });
  final TextEditingController controller;
  final String label;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      border: const OutlineInputBorder(),
    ),
  );
}

// 2. Repository interface + fake (stands in for Dio)
class Idea {
  const Idea(this.id, this.title);
  final int id;
  final String title;
}

abstract class IdeaRepository {
  Future<List<Idea>> list();
  Future<Idea> add(String title);
}

class FakeIdeaRepository implements IdeaRepository {
  final _items = <Idea>[
    const Idea(1, 'Dark mode'),
    const Idea(2, 'Offline notes'),
  ];
  static const _delay = Duration(milliseconds: 300);

  @override
  Future<List<Idea>> list() async {
    await Future<void>.delayed(_delay);
    return List.of(_items);
  }

  @override
  Future<Idea> add(String title) async {
    await Future<void>.delayed(_delay);
    if (title.toLowerCase() == 'boom') throw Exception('Server said no');
    final idea = Idea(_items.length + 1, title);
    _items.add(idea);
    return idea;
  }
}

final repoProvider = Provider<IdeaRepository>(
  (ref) => throw UnimplementedError(),
);
final experimentalProvider = Provider<bool>((ref) => false);

class IdeasNotifier extends AsyncNotifier<List<Idea>> {
  @override
  Future<List<Idea>> build() => ref.read(repoProvider).list();

  Future<void> add(String title) async {
    await ref.read(repoProvider).add(title);
    ref.invalidateSelf();
    await future;
  }
}

final ideasProvider = AsyncNotifierProvider<IdeasNotifier, List<Idea>>(
  IdeasNotifier.new,
);

// 4. Routes as a feature list
class CapstoneRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: '/capstone',
      builder: (context, state) => const IdeasPage(),
      routes: [
        GoRoute(
          path: ':id',
          builder: (context, state) =>
              IdeaDetail(id: int.parse(state.pathParameters['id']!)),
        ),
      ],
    ),
  ];
}

/// The host: picks the repository and the flag, and mounts the feature
/// routes. Features never create their own app in production; this lesson
/// does it only so it runs on its own.
class Lesson75Capstone extends StatefulWidget {
  const Lesson75Capstone({super.key});

  @override
  State<Lesson75Capstone> createState() => _Lesson75CapstoneState();
}

class _Lesson75CapstoneState extends State<Lesson75Capstone> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/capstone',
    routes: CapstoneRoutes.routes,
  );
  final _repository = FakeIdeaRepository();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        repoProvider.overrideWithValue(_repository), // 3. fake
        experimentalProvider.overrideWithValue(true), // 6. flag on
      ],
      child: MaterialApp.router(routerConfig: _router),
    );
  }
}

class IdeasPage extends ConsumerStatefulWidget {
  const IdeasPage({super.key});

  @override
  ConsumerState<IdeasPage> createState() => _IdeasPageState();
}

class _IdeasPageState extends ConsumerState<IdeasPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _controller.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a title');
      return;
    }
    setState(() => _error = null);
    try {
      await ref.read(ideasProvider.notifier).add(title);
      if (!mounted) return;
      _controller.clear();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Idea saved')));
    } catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Could not save'),
          content: Text('$e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ideas = ref.watch(ideasProvider);
    final experimental = ref.watch(experimentalProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capstone'),
        actions: const [LessonInfoButton(lessonId: 75)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(Tokens.gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (experimental) const Chip(label: Text('Experimental')),
            AppTextField(
              controller: _controller,
              label: 'New idea',
              error: _error,
            ),
            const SizedBox(height: Tokens.gap),
            AppButton(label: 'Add idea', onPressed: _save),
            const SizedBox(height: Tokens.gap),
            Expanded(
              child: ideas.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Could not load: $e')),
                data: (items) => ListView(
                  children: [
                    for (final i in items)
                      ListTile(
                        title: Text(i.title),
                        onTap: () => context.push('/capstone/${i.id}'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IdeaDetail extends ConsumerWidget {
  const IdeaDetail({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(ideasProvider).value ?? const <Idea>[];
    final idea = items.where((i) => i.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Idea')),
      body: Center(child: Text(idea?.title ?? 'Not found')),
    );
  }
}
```
