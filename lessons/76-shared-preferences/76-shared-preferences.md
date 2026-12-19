# Lesson 76: Key-value settings with shared_preferences

**Date:** Dec 13, 2026

Welcome to Phase 3, where we polish real-world apps. Track H is about local storage, and we start small: settings like dark mode, an onboarding flag, or a display name that should survive a restart. In a real app you'd use shared_preferences for that, but don't call it straight from your widgets. Wrap it in a tiny KeyValueStore interface instead. Then tests and demos can swap in an in-memory fake, and if you ever change storage engines, only one class changes.

Remember that every read and write is async, keep your keys as static const strings in one place, and store only small values (bigger data belongs in a database, which we'll reach in lesson 80). Today's demo uses a web-safe in-memory store, so it runs anywhere. In a real app, add the package with: flutter pub add shared_preferences, and use the PrefsKeyValueStore sketch in the comments (it wraps SharedPreferencesAsync). The demo needs no packages.

## Key points

- `abstract class KeyValueStore` with `getBool` / `setBool` / `getString` / `setString` / `remove`.
- `PrefsKeyValueStore` wraps `SharedPreferencesAsync` (real app); `MemoryKeyValueStore` is the fake used here.
- Keep keys as `static const` strings in one place.
- Store only small settings; bigger data belongs in a database (lesson 80).

This lesson needs no packages. In a real app, add `shared_preferences` and put `PrefsKeyValueStore` (the commented sketch in the code) behind `KeyValueStore`:

```sh
flutter pub add shared_preferences
```

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

abstract class KeyValueStore {
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

class MemoryKeyValueStore implements KeyValueStore {
  final _data = <String, Object>{};
  @override
  Future<bool?> getBool(String key) async => _data[key] as bool?;
  @override
  Future<void> setBool(String key, bool value) async => _data[key] = value;
  @override
  Future<String?> getString(String key) async => _data[key] as String?;
  @override
  Future<void> setString(String key, String value) async => _data[key] = value;
  @override
  Future<void> remove(String key) async => _data.remove(key);
}

// Real app (needs: flutter pub add shared_preferences):
// class PrefsKeyValueStore implements KeyValueStore {
//   final _prefs = SharedPreferencesAsync();
//   @override
//   Future<bool?> getBool(String key) => _prefs.getBool(key);
//   ...
// }

class Keys {
  static const dark = 'dark_mode';
  static const compact = 'compact_list';
  static const name = 'display_name';
}

void main() => runApp(const MaterialApp(home: SettingsPage()));

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final KeyValueStore store = MemoryKeyValueStore();
  final nameController = TextEditingController();
  bool dark = false;
  bool compact = false;
  String savedName = '';
  String status = 'Not loaded yet';

  @override
  void initState() {
    super.initState();
    _seedAndLoad();
  }

  Future<void> _seedAndLoad() async {
    await store.setString(Keys.name, 'Alex');
    await _reload();
  }

  Future<void> _reload() async {
    final d = await store.getBool(Keys.dark) ?? false;
    final c = await store.getBool(Keys.compact) ?? false;
    final n = await store.getString(Keys.name) ?? '';
    if (!mounted) return;
    setState(() {
      dark = d;
      compact = c;
      savedName = n;
      nameController.text = n;
      status = 'Loaded from store: Display name = $n';
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings store')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            value: dark,
            onChanged: (v) async {
              await store.setBool(Keys.dark, v);
              setState(() => dark = v);
            },
          ),
          SwitchListTile(
            title: const Text('Compact list'),
            value: compact,
            onChanged: (v) async {
              await store.setBool(Keys.compact, v);
              setState(() => compact = v);
            },
          ),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () async {
                await store.setString(Keys.name, nameController.text);
                setState(() {
                  savedName = nameController.text;
                  status = 'Saved: Display name = $savedName';
                });
              },
              child: const Text('Save'),
            ),
          ),
          const SizedBox(height: 16),
          Text(status),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _reload,
            child: const Text('Reload from store'),
          ),
        ],
      ),
    );
  }
}
```

## On screen

The AppBar says "Settings store". Below it are two switch rows, "Dark mode" and "Compact list", a "Display name" text field showing "Alex" with a Save button, a status line "Loaded from store: Display name = Alex", and a "Reload from store" button. Toggling a switch or tapping Save writes to the in-memory store; tapping Reload re-reads it and updates the status line and the switches.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `SettingsPage` as home.
- `SettingsPage`'s AppBar keeps `title: const Text('Settings store')` and gets `actions: const [LessonInfoButton(lessonId: 76)]`. `KeyValueStore`, `MemoryKeyValueStore`, `Keys` and `SettingsPage` keep the snippet's names and behavior.
- The store is the in-memory `MemoryKeyValueStore`, so the lesson runs on the web and on phones without a plugin. `shared_preferences` is not added; the commented `PrefsKeyValueStore` sketch shows how a real app would wrap `SharedPreferencesAsync`.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
abstract class KeyValueStore {
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

class MemoryKeyValueStore implements KeyValueStore {
  final _data = <String, Object>{};
  @override
  Future<bool?> getBool(String key) async => _data[key] as bool?;
  @override
  Future<void> setBool(String key, bool value) async => _data[key] = value;
  @override
  Future<String?> getString(String key) async => _data[key] as String?;
  @override
  Future<void> setString(String key, String value) async => _data[key] = value;
  @override
  Future<void> remove(String key) async => _data.remove(key);
}

// Real app (needs: flutter pub add shared_preferences):
// class PrefsKeyValueStore implements KeyValueStore {
//   final _prefs = SharedPreferencesAsync();
//   @override
//   Future<bool?> getBool(String key) => _prefs.getBool(key);
//   ...
// }

class Keys {
  static const dark = 'dark_mode';
  static const compact = 'compact_list';
  static const name = 'display_name';
}

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 76,
  title: 'Key-value settings with shared_preferences',
  notesAsset: '76-shared-preferences.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: SettingsPage());

void main() => runApp(lessonApp);

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final KeyValueStore store = MemoryKeyValueStore();
  final nameController = TextEditingController();
  bool dark = false;
  bool compact = false;
  String savedName = '';
  String status = 'Not loaded yet';

  @override
  void initState() {
    super.initState();
    _seedAndLoad();
  }

  Future<void> _seedAndLoad() async {
    await store.setString(Keys.name, 'Alex');
    await _reload();
  }

  Future<void> _reload() async {
    final d = await store.getBool(Keys.dark) ?? false;
    final c = await store.getBool(Keys.compact) ?? false;
    final n = await store.getString(Keys.name) ?? '';
    if (!mounted) return;
    setState(() {
      dark = d;
      compact = c;
      savedName = n;
      nameController.text = n;
      status = 'Loaded from store: Display name = $n';
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings store'),
        actions: const [LessonInfoButton(lessonId: 76)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            value: dark,
            onChanged: (v) async {
              await store.setBool(Keys.dark, v);
              setState(() => dark = v);
            },
          ),
          SwitchListTile(
            title: const Text('Compact list'),
            value: compact,
            onChanged: (v) async {
              await store.setBool(Keys.compact, v);
              setState(() => compact = v);
            },
          ),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () async {
                await store.setString(Keys.name, nameController.text);
                setState(() {
                  savedName = nameController.text;
                  status = 'Saved: Display name = $savedName';
                });
              },
              child: const Text('Save'),
            ),
          ),
          const SizedBox(height: 16),
          Text(status),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _reload,
            child: const Text('Reload from store'),
          ),
        ],
      ),
    );
  }
}
```
