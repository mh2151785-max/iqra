// Whether this launch is the first one after the app was taken out of the
// recents.
//
// The owner's rule, 31 December: an app that was in the background comes back
// where he left it, with no launch screen; an app he took out of the recents
// starts again from the beginning - the launch screen, then the main tab - and
// a backgrounded app remembers where he was standing so that a return has
// something to come back to.
//
// The platform answers, because the platform is what knows. The activity writes
// the answer down when the system says the task is gone, and hands it over once,
// here, at the start of the app. It is asked exactly once per launch and the
// answer is cleared as it is read, so one removal is one launch screen.
import 'package:flutter/services.dart';

class LaunchState {
  const LaunchState._();

  static const MethodChannel _channel =
      MethodChannel('app.iqra/notifications');

  /// True when the task was removed from the recents before this launch.
  ///
  /// Set by [load] from the platform, and by a harness directly. The app never
  /// writes it itself.
  static bool taskRemoved = false;

  /// Asks the platform, once, before the first frame.
  ///
  /// A failure is answered "no": a launch screen he did not ask for is worse
  /// than a missing one, and the app still opens.
  static Future<void> load() async {
    try {
      final bool? removed = await _channel
          .invokeMethod<bool>('taskRemoved')
          .timeout(const Duration(seconds: 1), onTimeout: () => null);
      taskRemoved = removed ?? false;
    } catch (_) {
      taskRemoved = false;
    }
  }

  /// Reads the answer and clears it, so a second start in the same process - an
  /// activity the system rebuilt, or a harness - does not show the launch
  /// screen again for the same removal.
  static bool take() {
    final bool was = taskRemoved;
    taskRemoved = false;
    return was;
  }
}
