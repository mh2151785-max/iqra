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

/// How the qibla feels as the phone turns - three states, one sentence each.
///
/// The first design encoded the distance in the rhythm: four bands, a tick that
/// got faster the closer he came, and a different shape on the line. He turned
/// it down in one sentence - «الاهتزاز بقي كتير او وصعب الفهم فا مش نعرف» - and
/// he is right: nobody should have to decode a rhythm while turning a phone.
///
/// So there are three states and no more:
///  - far: nothing at all, so the phone is silent until it has something to say;
///  - near (within 12°): a gentle tick, twice a second, which means «you are
///    close» and nothing else;
///  - on the line (within 4°): one clear long pulse, and if he stays there it
///    repeats slowly - a calm beat, not a machine gun.
///
/// He can say what each one means in a sentence, which is the test of it.
({int periodMs, int tickMs, bool silent}) qiblaFeel(double offBy) {
  final double d = offBy.abs();
  if (d <= 4.0) return (periodMs: 1800, tickMs: 110, silent: false);
  if (d <= 12.0) return (periodMs: 520, tickMs: 20, silent: false);
  return (periodMs: 0, tickMs: 0, silent: true);
}
