import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
