# Lesson 89: Hero transitions

**Date:** Dec 26, 2026

Yesterday you drove an animation yourself with an `AnimationController`. A `Hero` is different: Flutter runs the animation for you when you move between screens. Wrap the shared widget on the first screen in a `Hero`, wrap the matching widget on the next screen in another `Hero`, and give both the same `tag`. When you `Navigator.push` the detail screen, the widget appears to fly from its place in the list to its place on the detail screen, growing or shrinking along the way. Popping back flies it home again.

The tag is how Flutter pairs the two widgets, so it has to be the same on both screens and unique among the heroes on any one screen. A pattern like `'place-${place.id}'` does both: each item gets its own tag, and the list and the detail use that same tag for that item. Two heroes with the same tag on one screen throw an error. Keep the hero child visually similar on both screens, such as the same colored block and icon at two sizes, so the flight reads as one object changing size instead of one picture swapping for another. This works with `Navigator.push` and with route transitions in general. This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Key points

- `Hero(tag: 'place-$id', child: …)` on both the list and the detail screen.
- Works with `Navigator.push` and with route transitions in general.
- Keep the hero child visually similar on both screens.
- Use unique tags per item; duplicate tags on one screen throw.

This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const HeroApp());

class HeroApp extends StatelessWidget {
  const HeroApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    home: const PlacesScreen(),
  );
}

class Place {
  const Place({
    required this.id,
    required this.title,
    required this.color,
    required this.icon,
    required this.description,
  });

  final String id;
  final String title;
  final Color color;
  final IconData icon;
  final String description;
}

const places = [
  Place(
    id: 'forest',
    title: 'Forest',
    color: Color(0xFF2E7D32),
    icon: Icons.forest,
    description:
        'Tall pines, a soft floor of needles, and trails that stay cool even at noon.',
  ),
  Place(
    id: 'ocean',
    title: 'Ocean',
    color: Color(0xFF1565C0),
    icon: Icons.water,
    description:
        'Open water, rolling waves, and a horizon that never seems to end.',
  ),
  Place(
    id: 'desert',
    title: 'Desert',
    color: Color(0xFFEF6C00),
    icon: Icons.wb_sunny,
    description:
        'Warm sand, wide skies, and long shadows once the sun starts to set.',
  ),
  Place(
    id: 'city',
    title: 'City',
    color: Color(0xFF6A1B9A),
    icon: Icons.location_city,
    description:
        'Busy streets, bright windows, and a skyline that lights up after dark.',
  ),
];

// The shared element. Both screens draw this same block, so the flight
// looks like one square growing into the banner.
class PlaceBlock extends StatelessWidget {
  const PlaceBlock({
    super.key,
    required this.place,
    required this.iconSize,
    this.width,
    this.height,
  });

  final Place place;
  final double iconSize;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: place.color,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(place.icon, color: Colors.white, size: iconSize),
    );
  }
}

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hero')),
      body: ListView(
        children: [
          for (final place in places)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Hero(
                // Same tag on the list and on the detail screen.
                // Each place has its own id, so tags stay unique here.
                tag: 'place-${place.id}',
                child: PlaceBlock(
                  place: place,
                  width: 56,
                  height: 56,
                  iconSize: 28,
                ),
              ),
              title: Text(place.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => PlaceDetailScreen(place: place),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(place.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Hero(
            tag: 'place-${place.id}',
            child: PlaceBlock(
              place: place,
              height: 220,
              iconSize: 88,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            place.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            place.description,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
```

## On screen

The first screen's AppBar says "Hero". Below it is a list of four rows. Each row has a rounded colored square on the left with a white icon, the place name beside it, and a chevron on the right: a green square with trees labeled "Forest", a blue square with waves labeled "Ocean", an orange square with a sun labeled "Desert", and a purple square with buildings labeled "City". Tapping a row pushes a detail screen. During the push, that row's colored square flies from the list and grows into a large banner at the top of the detail screen, and the icon grows with it. The detail screen's AppBar shows a back arrow and the place name, for example "Forest". Under the banner is the place name as a heading and a short description, such as "Tall pines, a soft floor of needles, and trails that stay cool even at noon." Tapping the back arrow pops the detail screen, and the banner shrinks back into that place's square in the list. The mockup shows the list screen before any row is tapped.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `PlacesScreen` as home, so the snippet's `HeroApp` wrapper is not needed.
- `PlacesScreen`'s AppBar keeps `title: const Text('Hero')` and gets `actions: const [LessonInfoButton(lessonId: 89)]`. The pushed `PlaceDetailScreen` keeps its own AppBar with the place name and its back arrow. `Place`, `places`, `PlaceBlock`, `PlacesScreen` and `PlaceDetailScreen` keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 89,
  title: 'Hero transitions',
  notesAsset: '89-hero-transitions.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: PlacesScreen());

void main() => runApp(lessonApp);

class Place {
  const Place({
    required this.id,
    required this.title,
    required this.color,
    required this.icon,
    required this.description,
  });

  final String id;
  final String title;
  final Color color;
  final IconData icon;
  final String description;
}

const places = [
  Place(
    id: 'forest',
    title: 'Forest',
    color: Color(0xFF2E7D32),
    icon: Icons.forest,
    description: 'Tall pines, a soft floor of needles, and trails that stay cool even at noon.',
  ),
  Place(
    id: 'ocean',
    title: 'Ocean',
    color: Color(0xFF1565C0),
    icon: Icons.water,
    description:
        'Open water, rolling waves, and a horizon that never seems to end.',
  ),
  Place(
    id: 'desert',
    title: 'Desert',
    color: Color(0xFFEF6C00),
    icon: Icons.wb_sunny,
    description:
        'Warm sand, wide skies, and long shadows once the sun starts to set.',
  ),
  Place(
    id: 'city',
    title: 'City',
    color: Color(0xFF6A1B9A),
    icon: Icons.location_city,
    description: 'Busy streets, bright windows, and a skyline that lights up after dark.',
  ),
];

// The shared element. Both screens draw this same block, so the flight
// looks like one square growing into the banner.
class PlaceBlock extends StatelessWidget {
  const PlaceBlock({
    super.key,
    required this.place,
    required this.iconSize,
    this.width,
    this.height,
  });

  final Place place;
  final double iconSize;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: place.color,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(place.icon, color: Colors.white, size: iconSize),
    );
  }
}

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hero'),
        actions: const [LessonInfoButton(lessonId: 89)],
      ),
      body: ListView(
        children: [
          for (final place in places)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Hero(
                // Same tag on the list and on the detail screen.
                // Each place has its own id, so tags stay unique here.
                tag: 'place-${place.id}',
                child: PlaceBlock(
                  place: place,
                  width: 56,
                  height: 56,
                  iconSize: 28,
                ),
              ),
              title: Text(place.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => PlaceDetailScreen(place: place),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(place.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Hero(
            tag: 'place-${place.id}',
            child: PlaceBlock(place: place, height: 220, iconSize: 88),
          ),
          const SizedBox(height: 20),
          Text(place.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(place.description, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
```
