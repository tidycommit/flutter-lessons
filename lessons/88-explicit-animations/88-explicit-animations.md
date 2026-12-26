# Lesson 88: Explicit animations with AnimationController

**Date:** Dec 25, 2026

The last two lessons let a widget animate itself toward a new value. Explicit animations are for when you want to be in charge of the motion: play it, pause it, run it backward, or loop it. The object that gives you that control is an `AnimationController`. You create one in a `State`, give it a `vsync` and a `duration`, and then call `forward()`, `reverse()`, `repeat(reverse: true)`, or `stop()`. Over its duration the controller's value moves from 0.0 to 1.0, and anything listening to it redraws as that value changes.

The `vsync` comes from a ticker provider mixin on the `State`. `SingleTickerProviderStateMixin` is enough when there is one controller; this demo has two, a looping pulse and a bar you control, so it uses `TickerProviderStateMixin`. `AnimatedBuilder` listens to a controller and rebuilds only the subtree in its `builder`, which keeps the rest of the screen still. Pass the widget that does not change as the `child`, and the builder receives it instead of recreating it every frame. `FadeTransition` and `ScaleTransition` are ready-made listeners if a fade or a scale is all you need. Always call `controller.dispose()` in `dispose()` for every controller, because a controller holds a ticker that keeps asking for frames after the screen is gone. This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Key points

- `AnimationController(vsync: this, duration: …)`.
- `forward()`, `reverse()`, `repeat(reverse: true)`, `stop()`.
- `AnimatedBuilder(animation: controller, builder: …)` rebuilds only the animated subtree.
- Use `TickerProviderStateMixin` when a `State` has two controllers, and dispose every controller.

This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const ControllerApp());

class ControllerApp extends StatelessWidget {
  const ControllerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    home: const ControllerScreen(),
  );
}

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({super.key});

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen>
    with TickerProviderStateMixin {
  // Two controllers, so this State uses TickerProviderStateMixin.
  // SingleTickerProviderStateMixin can drive only one ticker.

  // Pulses on its own: the value goes 0 -> 1 -> 0 -> 1 ... forever.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  // Driven by the buttons: Play, Pause, and Reverse.
  late final AnimationController _bar = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void dispose() {
    // Always dispose controllers, or their tickers keep running.
    _pulse.dispose();
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controller')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Pulsing circle: scale goes from 1.0 to 1.3 and back.
            // The box is sized for the largest scale so the layout
            // around the circle does not move.
            SizedBox(
              width: 120,
              height: 120,
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_pulse.value);
                    return Transform.scale(scale: 1 + 0.3 * t, child: child);
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // 2. Progress bar: its fill and the percentage are the
            // controller's value, from 0.0 to 1.0.
            AnimatedBuilder(
              animation: _bar,
              builder: (context, child) {
                final percent = (_bar.value * 100).round();
                return Column(
                  children: [
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 260,
                      child: LinearProgressIndicator(
                        value: _bar.value,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _bar.forward(),
                  child: const Text('Play'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.stop(),
                  child: const Text('Pause'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.reverse(),
                  child: const Text('Reverse'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

## On screen

The AppBar says "Controller". Centered below it is an indigo circle that gently pulses larger and smaller in a loop, growing from its normal size to 1.3 times that size and back, about 800 ms each way. Below the circle is a percentage label, then a horizontal progress bar that fills from left to right, and under the bar are three buttons in a row: "Play", "Pause", and "Reverse". At first the bar is empty and the label reads "0%". Tapping "Play" starts the bar filling; the fill and the percentage climb together, and after 2 seconds the bar is full and the label reads "100%". Tapping "Pause" freezes the bar and the percentage wherever they are. Tapping "Play" again continues from that spot. Tapping "Reverse" runs the bar backward, so it empties toward the left and the percentage counts down to "0%". The circle keeps pulsing the whole time, whichever button you tap. The mockup shows the moment after "Play", with the bar 45% filled, the label reading "45%", and the circle partway through a pulse.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `ControllerScreen` as home, so the snippet's `ControllerApp` wrapper is not needed.
- `ControllerScreen`'s AppBar keeps `title: const Text('Controller')` and gets `actions: const [LessonInfoButton(lessonId: 88)]`. `ControllerScreen` and its state, with both controllers and their `dispose()`, keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 88,
  title: 'Explicit animations with AnimationController',
  notesAsset: '88-explicit-animations.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: ControllerScreen());

void main() => runApp(lessonApp);

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({super.key});

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen>
    with TickerProviderStateMixin {
  // Two controllers, so this State uses TickerProviderStateMixin.
  // SingleTickerProviderStateMixin can drive only one ticker.

  // Pulses on its own: the value goes 0 -> 1 -> 0 -> 1 ... forever.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  // Driven by the buttons: Play, Pause, and Reverse.
  late final AnimationController _bar = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void dispose() {
    // Always dispose controllers, or their tickers keep running.
    _pulse.dispose();
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controller'),
        actions: const [LessonInfoButton(lessonId: 88)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Pulsing circle: scale goes from 1.0 to 1.3 and back.
            // The box is sized for the largest scale so the layout
            // around the circle does not move.
            SizedBox(
              width: 120,
              height: 120,
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_pulse.value);
                    return Transform.scale(scale: 1 + 0.3 * t, child: child);
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // 2. Progress bar: its fill and the percentage are the
            // controller's value, from 0.0 to 1.0.
            AnimatedBuilder(
              animation: _bar,
              builder: (context, child) {
                final percent = (_bar.value * 100).round();
                return Column(
                  children: [
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 260,
                      child: LinearProgressIndicator(
                        value: _bar.value,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _bar.forward(),
                  child: const Text('Play'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.stop(),
                  child: const Text('Pause'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.reverse(),
                  child: const Text('Reverse'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```
