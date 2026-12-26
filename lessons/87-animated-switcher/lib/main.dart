import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
