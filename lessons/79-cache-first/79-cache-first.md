# Lesson 79: Cache-first repository

**Date:** Dec 16, 2026

A cache-first repository shows the last saved data right away, then refreshes from the network in the background and updates both the cache and the screen when fresh data arrives. People see content at once instead of a spinner, and the app still shows something when the network is slow or down. With Riverpod, an AsyncNotifier can hand back the cached data first and then replace it with the fresh result.

The order is: read the cache, show it, fetch from the network, write the cache, show the fresh data. If the refresh fails and a cached copy exists, keep showing it with a small "Offline copy" note. Only show a spinner when there is nothing cached yet. The cache and the network both sit behind the repository, so the UI just watches. Today's demo needs Riverpod, so run: flutter pub add flutter_riverpod. The cache and the network are an in-memory fake behind an ArticlesRepository interface, so it builds for the web.

## Key points

- Read cache → emit → fetch remote → write cache → emit.
- If refresh fails and cache exists, keep showing cache with a small "Offline copy" note.
- Only show a spinner when there is no cached data.
- Cache and remote sit behind the repository; the UI just watches.

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

## Code

The tip's snippet, verbatim:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

void main() => runApp(const ProviderScope(child: CacheFirstApp()));

class CacheFirstApp extends StatelessWidget {
  const CacheFirstApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(home: ArticlesScreen());
}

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
```

## On screen

The AppBar says "Cache-first" and has a refresh icon on the right. On the very first launch the cache is empty, so a spinner shows for about a second, then three article titles appear under the label "From network". Tapping "Reopen screen" rebuilds the notifier: the cached list appears immediately under the label "From cache · Refreshing…" with a thin progress bar at the top, and about a second later the label changes to "From network" and a fourth article, "New: syncing in the background", appears. If the "Fail next refresh" switch at the bottom is on, reopening still shows the cached list right away, but after about a second the label reads "Offline copy — refresh failed" and the cached articles stay on screen. The refresh icon in the AppBar runs the same background refresh again.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `ArticlesScreen` as home, so the snippet's `CacheFirstApp` wrapper is not needed.
- `ArticlesScreen`'s AppBar keeps `title: const Text('Cache-first')` and its Refresh action, and adds `const LessonInfoButton(lessonId: 79)` to the actions. The list is not `const`, because the Refresh callback is not a constant. `ArticlesRepository`, `InMemoryArticlesRepository`, `ArticlesNotifier` and `ArticlesScreen` keep the snippet's names and behavior.
- The cache and the network are the in-memory `InMemoryArticlesRepository`, so the lesson builds for the web.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
