import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

// ---- Repository: cache + remote, both in memory so it runs on the web ----

abstract class ArticlesRepository {
  Future<List<String>> readCache();
  Future<void> writeCache(List<String> articles);
  Future<List<String>> fetchRemote();
}

class InMemoryArticlesRepository implements ArticlesRepository {
  final List<String> _cache = [];
  int _fetches = 0;

  /// Controlled by the "Fail next refresh" switch.
  bool failNextRefresh = false;

  @override
  Future<List<String>> readCache() async => List.of(_cache);

  @override
  Future<void> writeCache(List<String> articles) async {
    _cache
      ..clear()
      ..addAll(articles);
  }

  @override
  Future<List<String>> fetchRemote() async {
    await Future<void>.delayed(const Duration(seconds: 1)); // fake network
    if (failNextRefresh) throw Exception('Network unavailable');
    _fetches++;
    return [
      'Getting started with local storage',
      'Designing an offline-first app',
      'Caching basics',
      if (_fetches > 1) 'New: syncing in the background',
    ];
  }
}

final articlesRepositoryProvider = Provider<ArticlesRepository>(
  (ref) => InMemoryArticlesRepository(),
);

// ---- State ----

enum Source { cache, network }

class ArticlesState {
  const ArticlesState(
    this.articles, {
    required this.source,
    this.refreshing = false,
    this.refreshFailed = false,
  });

  final List<String> articles;
  final Source source;
  final bool refreshing;
  final bool refreshFailed;

  ArticlesState copyWith({bool? refreshing, bool? refreshFailed}) =>
      ArticlesState(
        articles,
        source: source,
        refreshing: refreshing ?? this.refreshing,
        refreshFailed: refreshFailed ?? this.refreshFailed,
      );
}

// ---- Notifier: cache first, then refresh in the background ----

class ArticlesNotifier extends AsyncNotifier<ArticlesState> {
  bool _disposed = false;

  @override
  Future<ArticlesState> build() async {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    final repo = ref.read(articlesRepositoryProvider);
    final cached = await repo.readCache();
    if (cached.isEmpty) {
      // Nothing saved yet: the only time we show a spinner.
      final fresh = await repo.fetchRemote();
      await repo.writeCache(fresh);
      return ArticlesState(fresh, source: Source.network);
    }
    unawaited(_refresh());
    return ArticlesState(cached, source: Source.cache, refreshing: true);
  }

  Future<void> _refresh() async {
    final repo = ref.read(articlesRepositoryProvider);
    try {
      final fresh = await repo.fetchRemote();
      await repo.writeCache(fresh);
      if (_disposed) return;
      state = AsyncData(ArticlesState(fresh, source: Source.network));
    } catch (_) {
      if (_disposed) return;
      final current = state.value;
      if (current != null) {
        // Keep showing the cached copy, with a note.
        state = AsyncData(
          current.copyWith(refreshing: false, refreshFailed: true),
        );
      }
    }
  }

  Future<void> refresh() async {
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(current.copyWith(refreshing: true, refreshFailed: false));
    await _refresh();
  }
}

final articlesProvider = AsyncNotifierProvider<ArticlesNotifier, ArticlesState>(
  ArticlesNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 79,
  title: 'Cache-first repository',
  notesAsset: '79-cache-first.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: ArticlesScreen()),
);

void main() => runApp(lessonApp);

class ArticlesScreen extends ConsumerStatefulWidget {
  const ArticlesScreen({super.key});

  @override
  ConsumerState<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends ConsumerState<ArticlesScreen> {
  bool _failNext = false;

  void _reopen() {
    // Rebuild the notifier, as if the screen were opened again.
    ref.invalidate(articlesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final articles = ref.watch(articlesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cache-first'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(articlesProvider.notifier).refresh(),
          ),
          const LessonInfoButton(lessonId: 79),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: articles.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load articles'),
                    TextButton(
                      onPressed: () => ref.invalidate(articlesProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
              data: (s) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.refreshing) const LinearProgressIndicator(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      s.refreshing
                          ? 'From cache · Refreshing…'
                          : s.refreshFailed
                          ? 'Offline copy — refresh failed'
                          : s.source == Source.cache
                          ? 'From cache'
                          : 'From network',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final title in s.articles)
                          ListTile(
                            leading: const Icon(Icons.article_outlined),
                            title: Text(title),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                FilledButton.tonal(
                  onPressed: _reopen,
                  child: const Text('Reopen screen'),
                ),
                SwitchListTile(
                  title: const Text('Fail next refresh'),
                  value: _failNext,
                  onChanged: (v) {
                    setState(() => _failNext = v);
                    final repo = ref.read(articlesRepositoryProvider);
                    if (repo is InMemoryArticlesRepository) {
                      repo.failNextRefresh = v;
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
