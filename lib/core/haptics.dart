// The tick under the finger.
//
// HapticFeedback.selectionClick goes through the view's own haptic feedback,
// which a device with "touch vibration" switched off simply drops - the counter
// then feels dead even though the code ran. The vibrator does not consult that
// setting, so that is the first route and the framework call is the fallback.
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

/// What the platform said when it was asked to vibrate.
///
/// "ok" is the only answer that means he felt something. The others are the
/// three ways a phone feels nothing, named so the screen can say which one it
/// is instead of leaving him to guess.
enum HapticResult { ok, noVibrator, refused, noChannel }

/// A short tick. Never throws: a device without a vibrator still counts.
///
/// 30 ms at full amplitude by default. The old 22 at 200 of 255 was below what a
/// small motor, or one whose intensity is turned down, renders as anything.
Future<HapticResult> hapticTick({int ms = 30}) async {
  try {
    final String? answer =
        await _channel.invokeMethod<String>('vibrate', <String, int>{'ms': ms});
    switch (answer) {
      case 'ok':
        return HapticResult.ok;
      case 'no_vibrator':
        return HapticResult.noVibrator;
      default:
        return HapticResult.refused;
    }
  } catch (_) {
    // No platform answer at all: the framework route is the only thing left,
    // and it follows the system's own touch-vibration setting.
    await HapticFeedback.selectionClick();
    return HapticResult.noChannel;
  }
}

/// What this device can do, so a screen can say it in one line.
Future<({bool has, bool silent})> hapticsState() async {
  try {
    final Map<String, dynamic>? r =
        await _channel.invokeMapMethod<String, dynamic>('hapticsState');
    return (has: r?['has'] == true, silent: r?['silent'] == true);
  } catch (_) {
    return (has: true, silent: false);
  }
}

/// Whether the device would feel a tick right now. The vibrator ignores the
/// touch-vibration setting, so a silent ringer is the one thing that silences
/// it - and a man who chose اهتزاز and feels nothing deserves to be told that
/// rather than to conclude the counter is broken.
Future<bool> hapticsBlocked() async {
  try {
    return await _channel.invokeMethod<bool>('hapticsBlocked') ?? false;
  } catch (_) {
    return false;
  }
}

/// How the qibla feels as the phone turns.
///
/// The owner's reason for making this mandatory is an accessibility one: «لو
/// لقدر الله في حد اعمي يعرف القبله». One tick at the line is not enough for
/// that - it makes a blind reader sweep, stop, wait and sweep again with no way
/// to tell whether they are getting warmer. So the phone ticks on a period that
/// encodes the distance: the closer the bearing, the faster the tick. On the
/// line the tick changes shape instead of speeding up - a single long pulse on a
/// slow beat, which cannot be confused with "nearly there".
///
/// The bands are wide where a person sweeps fast and narrow near the line, so a
/// hand can converge without hunting: 900 ms at more than fifty degrees, then
/// 550, 320, 180, and the long pulse on the line. Monotonic by construction, and
/// [qiblaFeel] is pure so the test can prove the ordering rather than trust it.
({int periodMs, int tickMs, bool onLine}) qiblaFeel(double offBy) {
  final double d = offBy.abs();
  if (d <= 2.0) return (periodMs: 1200, tickMs: 90, onLine: true);
  if (d <= 10.0) return (periodMs: 180, tickMs: 22, onLine: false);
  if (d <= 25.0) return (periodMs: 320, tickMs: 22, onLine: false);
  if (d <= 50.0) return (periodMs: 550, tickMs: 22, onLine: false);
  return (periodMs: 900, tickMs: 22, onLine: false);
}
