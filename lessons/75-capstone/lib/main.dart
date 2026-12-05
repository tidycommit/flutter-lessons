import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
