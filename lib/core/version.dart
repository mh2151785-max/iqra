// The version the installed package actually carries.
//
// It is asked of the platform, never typed into the source: the About page,
// the footer and the bug report all read this one place, because a version
// that can drift from the package is worse than no version at all. A number
// in a Dart file is a number that has to be remembered at every build.
import 'dart:async';

import 'package:flutter/services.dart';

class AppVersion {
  AppVersion._();

  static const MethodChannel _channel = MethodChannel('app.iqra/notifications');

  /// What the package calls itself, exactly as the platform reports it. Empty
  /// until [ensure] has answered, and empty for ever if the platform does
  /// not.
  static String name = '';
  static String code = '';

  static Future<void>? _pending;

  /// The retry's timer, held so it can be cancelled. A timer left pending
  /// after the widget tree is gone is a test failure and, on a phone, a
  /// callback that asks a dead channel for a number nobody will read.
  static Timer? _retry;

  /// How many labels are waiting for the number. The retry is only worth
  /// scheduling while something is on screen to show it: a footer disposed
  /// while the first ask was still in flight used to leave the retry behind,
  /// because cancelling a timer that had not been created yet cancels nothing.
  static int _waiting = 0;

  /// Asks the platform, and asks once more if the first answer is silence.
  ///
  /// The channel is answered by the activity. On a cold start the first ask
  /// can land before there is a package to report, and a silent answer used to
  /// be cached for the life of the process: the footer would then stay
  /// versionless for that whole session while looking perfectly correct in a
  /// harness that stubs the value. So a failure is not an answer here - the
  /// cached future is dropped and one retry is made before giving up.
  static Future<void> ensure() async {
    if (name.isNotEmpty) return;
    await (_pending ??= _load());
    if (name.isNotEmpty) return;
    _pending = null;
    if (_waiting == 0) return;
    final Completer<void> wait = Completer<void>();
    _retry?.cancel();
    _retry = Timer(const Duration(milliseconds: 400), () {
      if (!wait.isCompleted) wait.complete();
    });
    await wait.future;
    _retry = null;
    await (_pending ??= _load());
    if (name.isEmpty) _pending = null;
  }

  /// Reads the package's version again, whatever was cached.
  ///
  /// The About page prints the version of the build it is inside, so it asks
  /// the package each time it opens. The cache exists for the footer and the
  /// bug report, which must not wait on the platform; it must not become the
  /// answer for a screen that is asked to show the current one.
  static Future<void> refresh() async {
    name = '';
    code = '';
    _pending = null;
    await ensure();
  }

  static Future<void> _load() async {
    try {
      final Map<String, dynamic>? v = await _channel
          .invokeMapMethod<String, dynamic>('appVersion');
      name = (v?['name'] ?? '').toString();
      code = (v?['code'] ?? '').toString();
    } catch (_) {
      // No answer. An empty version prints as nothing rather than as a guess.
    }
  }

  /// Drops a retry that has not fired yet. The footer calls this when it is
  /// disposed: the retry exists to fill that label, so with no label there is
  /// nothing to wait for.
  static void footerMounted() => _waiting++;

  static void footerDisposed() {
    if (_waiting > 0) _waiting--;
    cancelRetry();
  }

  static void cancelRetry() {
    _retry?.cancel();
    _retry = null;
  }

  /// The name with the build number beside it when the platform answered,
  /// otherwise nothing at all.
  static String get label =>
      name.isEmpty ? '' : (code.isEmpty ? name : '$name ($code)');
}
