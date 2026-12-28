// The tick under the finger.
//
// HapticFeedback.selectionClick goes through the view's own haptic feedback,
// which a device with "touch vibration" switched off simply drops - the counter
// then feels dead even though the code ran. The vibrator does not consult that
// setting, so that is the first route and the framework call is the fallback.
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

/// A short tick. Never throws: a device without a vibrator still counts.
Future<void> hapticTick({int ms = 22}) async {
  try {
    await _channel.invokeMethod<void>('vibrate', <String, int>{'ms': ms});
  } catch (_) {
    await HapticFeedback.selectionClick();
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
