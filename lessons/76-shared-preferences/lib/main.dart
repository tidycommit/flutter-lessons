import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
