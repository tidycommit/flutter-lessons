# Lesson 87: AnimatedSwitcher state transitions

**Date:** Dec 24, 2026

Yesterday's implicit animations tween a property of one widget, such as its size or color. `AnimatedSwitcher` handles a different case: the widget itself is replaced by a different widget, for example a spinner that becomes a result, or a number that becomes the next number. Give it a `duration` and a `child`, and whenever the child changes it cross-fades the old child out while the new child fades in. The only thing you manage is the state that decides which child to show.

The catch is how `AnimatedSwitcher` decides that the child changed: it compares the child's **key** and its runtime type. If the new child has the same type and the same key as the old one, it is treated as an update of the same child, and nothing animates. Two children with no key count as having the same key. So if your states are built from the same kind of widget, such as two `Column`s or two `Text`s, give each state its own key, for example `key: ValueKey(status)` or `key: ValueKey(count)`. The demo lets you turn the keys off to see the difference. If you want something other than a cross-fade, pass a `transitionBuilder`, which receives each child and its animation and returns the transition, such as a slide or a scale. One detail worth knowing: `AnimatedSwitcher` builds that transition once, when a child arrives, and reuses it when the child leaves, running the animation backward. A plain `SlideTransition` would therefore send the old child back the way it came in. To make both numbers move upward, the demo's transition checks whether its animation is running forward or in reverse. `AnimatedSwitcher` is great for loading → data, counters, and status labels. This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Key points

- `AnimatedSwitcher(duration: …, child: …)` cross-fades between children by default.
- Keys matter: `AnimatedSwitcher` compares the child's key and runtime type, so give each state `key: ValueKey(status)` or `ValueKey(count)`.
- A custom `transitionBuilder` gives slide or scale transitions.
- Great for loading → data, counters, and status labels.

This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const SwitcherApp());

enum Status { loading, loaded, error }

class SwitcherApp extends StatelessWidget {
  const SwitcherApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    home: const SwitcherScreen(),
  );
}

class SwitcherScreen extends StatefulWidget {
  const SwitcherScreen({super.key});

  @override
  State<SwitcherScreen> createState() => _SwitcherScreenState();
}

class _SwitcherScreenState extends State<SwitcherScreen> {
  Status _status = Status.loading;
  bool _useKeys = true;
  int _count = 0;

  void _setStatus(Status status) => setState(() => _status = status);

  // With keys on, every status gets its own ValueKey, so AnimatedSwitcher
  // sees each change. With keys off, children of the same type are treated
  // as the same child and swap without an animation.
  Key? _statusKey(Status status) => _useKeys ? ValueKey(status) : null;

  Widget _statusChild() {
    switch (_status) {
      case Status.loading:
        return CircularProgressIndicator(key: _statusKey(_status));
      case Status.loaded:
        // Loaded and error use the same widget type (a Column), so only
        // the keys tell them apart.
        return Column(
          key: _statusKey(_status),
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_circle, size: 64, color: Colors.green),
            SizedBox(height: 8),
            Text('Loaded', style: TextStyle(fontSize: 22)),
          ],
        );
      case Status.error:
        return Column(
          key: _statusKey(_status),
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.error, size: 64, color: Colors.red),
            SizedBox(height: 8),
            Text('Something went wrong', style: TextStyle(fontSize: 22)),
          ],
        );
    }
  }

  // Custom transition for the counter: the new number slides up from
  // below, and the old number keeps sliding up and out of view.
  Widget _slideUp(Widget child, Animation<double> animation) {
    return _SlideUpTransition(animation: animation, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Switcher')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Three buttons that set the status.
            Wrap(
              spacing: 8,
              children: [
                for (final status in Status.values)
                  _status == status
                      ? FilledButton(
                          onPressed: () => _setStatus(status),
                          child: Text(_label(status)),
                        )
                      : OutlinedButton(
                          onPressed: () => _setStatus(status),
                          child: Text(_label(status)),
                        ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Use keys', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Switch(
                  value: _useKeys,
                  onChanged: (value) => setState(() => _useKeys = value),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. Status display: cross-fades between states by default.
            SizedBox(
              height: 120,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _statusChild(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(indent: 48, endIndent: 48),
            const SizedBox(height: 16),

            // 2. Counter: a custom transitionBuilder slides the digits.
            SizedBox(
              height: 64,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: _slideUp,
                child: Text(
                  '$_count',
                  key: ValueKey(_count),
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => setState(() => _count++),
              child: const Text('+1'),
            ),
          ],
        ),
      ),
    );
  }

  String _label(Status status) => switch (status) {
    Status.loading => 'Loading',
    Status.loaded => 'Loaded',
    Status.error => 'Error',
  };
}

/// Slides its child based on the direction of [animation].
///
/// AnimatedSwitcher builds this once, when the child arrives, and reuses it
/// when the child leaves, running the same animation backward. So the
/// direction is chosen from the animation's status while it runs:
/// - forward (arriving): offset goes from (0, 1) up to (0, 0);
/// - reverse (leaving): offset goes from (0, 0) up to (0, -1).
class _SlideUpTransition extends AnimatedWidget {
  const _SlideUpTransition({
    required Animation<double> animation,
    required this.child,
  }) : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = listenable as Animation<double>;
    final leaving = animation.status == AnimationStatus.reverse;
    final dy = leaving ? animation.value - 1 : 1 - animation.value;
    return ClipRect(
      child: FractionalTranslation(translation: Offset(0, dy), child: child),
    );
  }
}
```

## On screen

The AppBar says "Switcher". Below it, centered, are three status buttons in a row, "Loading", "Loaded", and "Error", with the button for the current status filled in and the other two outlined. Under them is a "Use keys" label with a switch, which is on at first. Below that is the status display, then a thin divider, a large counter number, and a "+1" button. At first the status is Loading, so the display shows a spinning circle, and the counter reads "0". Tapping "Loaded" cross-fades the spinner into a green check icon with "Loaded" under it; tapping "Error" cross-fades that into a red error icon with "Something went wrong" under it; and tapping "Loading" cross-fades back to the spinner. Each fade takes 300 ms. Turning "Use keys" off removes the keys from the status display: switching between "Loaded" and "Something went wrong" then swaps instantly with no fade, because both are built from the same kind of widget (a `Column`) and have no key. Switching to or from "Loading" still counts as a change, because the spinner is a different kind of widget, but it is not a full cross-fade: the old display disappears at once and the new one fades in. Turning "Use keys" back on brings the cross-fades back. Each tap on "+1" increases the counter by one, and the number slides upward as it changes: the new number slides up into place from below while the old number slides up and out of view, and the digits are clipped so they never spill outside the counter's area. The mockup shows the "Error" state with "Use keys" on, halfway through the slide from "1" to "2": the bottom part of the old "1" is still visible at the top of the counter area, and the top part of the new "2" is coming in from below.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `SwitcherScreen` as home, so the snippet's `SwitcherApp` wrapper is not needed.
- `SwitcherScreen`'s AppBar keeps `title: const Text('Switcher')` and gets `actions: const [LessonInfoButton(lessonId: 87)]`. `Status`, `SwitcherScreen` and `_SlideUpTransition` keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 87,
  title: 'AnimatedSwitcher state transitions',
  notesAsset: '87-animated-switcher.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: SwitcherScreen());

void main() => runApp(lessonApp);

enum Status { loading, loaded, error }

class SwitcherScreen extends StatefulWidget {
  const SwitcherScreen({super.key});

  @override
  State<SwitcherScreen> createState() => _SwitcherScreenState();
}

class _SwitcherScreenState extends State<SwitcherScreen> {
  Status _status = Status.loading;
  bool _useKeys = true;
  int _count = 0;

  void _setStatus(Status status) => setState(() => _status = status);

  // With keys on, every status gets its own ValueKey, so AnimatedSwitcher
  // sees each change. With keys off, children of the same type are treated
  // as the same child and swap without an animation.
  Key? _statusKey(Status status) => _useKeys ? ValueKey(status) : null;

  Widget _statusChild() {
    switch (_status) {
      case Status.loading:
        return CircularProgressIndicator(key: _statusKey(_status));
      case Status.loaded:
        // Loaded and error use the same widget type (a Column), so only
        // the keys tell them apart.
        return Column(
          key: _statusKey(_status),
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.check_circle, size: 64, color: Colors.green),
            SizedBox(height: 8),
            Text('Loaded', style: TextStyle(fontSize: 22)),
          ],
        );
      case Status.error:
        return Column(
          key: _statusKey(_status),
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.error, size: 64, color: Colors.red),
            SizedBox(height: 8),
            Text('Something went wrong', style: TextStyle(fontSize: 22)),
          ],
        );
    }
  }

  // Custom transition for the counter: the new number slides up from
  // below, and the old number keeps sliding up and out of view.
  Widget _slideUp(Widget child, Animation<double> animation) {
    return _SlideUpTransition(animation: animation, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Switcher'),
        actions: const [LessonInfoButton(lessonId: 87)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Three buttons that set the status.
            Wrap(
              spacing: 8,
              children: [
                for (final status in Status.values)
                  _status == status
                      ? FilledButton(
                          onPressed: () => _setStatus(status),
                          child: Text(_label(status)),
                        )
                      : OutlinedButton(
                          onPressed: () => _setStatus(status),
                          child: Text(_label(status)),
                        ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Use keys', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Switch(
                  value: _useKeys,
                  onChanged: (value) => setState(() => _useKeys = value),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. Status display: cross-fades between states by default.
            SizedBox(
              height: 120,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _statusChild(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(indent: 48, endIndent: 48),
            const SizedBox(height: 16),

            // 2. Counter: a custom transitionBuilder slides the digits.
            SizedBox(
              height: 64,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: _slideUp,
                child: Text(
                  '$_count',
                  key: ValueKey(_count),
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => setState(() => _count++),
              child: const Text('+1'),
            ),
          ],
        ),
      ),
    );
  }

  String _label(Status status) => switch (status) {
    Status.loading => 'Loading',
    Status.loaded => 'Loaded',
    Status.error => 'Error',
  };
}

/// Slides its child based on the direction of [animation].
///
/// AnimatedSwitcher builds this once, when the child arrives, and reuses it
/// when the child leaves, running the same animation backward. So the
/// direction is chosen from the animation's status while it runs:
/// - forward (arriving): offset goes from (0, 1) up to (0, 0);
/// - reverse (leaving): offset goes from (0, 0) up to (0, -1).
class _SlideUpTransition extends AnimatedWidget {
  const _SlideUpTransition({
    required Animation<double> animation,
    required this.child,
  }) : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = listenable as Animation<double>;
    final leaving = animation.status == AnimationStatus.reverse;
    final dy = leaving ? animation.value - 1 : 1 - animation.value;
    return ClipRect(
      child: FractionalTranslation(translation: Offset(0, dy), child: child),
    );
  }
}
```
