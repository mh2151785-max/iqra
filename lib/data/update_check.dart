// Whether a newer release of the app is published.
//
// The app is installed from a file, not from a store, so nothing tells a person
// on an old build that a newer one exists. This asks GitHub's public API once a
// day, compares the release's tag against the version the installed package
// reports, and says nothing at all in every other case: offline, rate-limited,
// a 404 while no release exists yet, or a body that is not the JSON we expect.
// A check that can show an error is worse than no check.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/strings.dart';
import '../core/version.dart';

enum UpdateState { unknown, current, update, failed }

class UpdateCheck extends ChangeNotifier {
  UpdateCheck._();
  static final UpdateCheck instance = UpdateCheck._();

  /// The public API, and the permanent link. Neither depends on anything that
  /// exists only in this build: the release is a tag with one asset named
  /// `iqra.apk`, and `releases/latest` resolves to it.
  static const String endpoint =
      'https://api.github.com/repos/mh2151785-max/iqra/releases/latest';
  static const String downloadUrl =
      'https://github.com/mh2151785-max/iqra/releases/latest/download/iqra.apk';

  static const String _kChecked = 'updateCheckedAt';
  /// The last time the network was tried at all, whether or not it answered.
  /// It is what stops a broken connection from becoming a request a second.
  static const String _kAttempt = 'updateAttemptAt';
  /// The version the person said no to. Kept as a version, not a flag: saying
  /// no to 1.3.6 must not hide 1.4.0.
  static const String _kDismissed = 'updateDismissed';

  /// How long a check is good for.
  static const Duration _period = Duration(hours: 24);

  /// How long a failed attempt keeps the next one away.
  static const Duration _retryPeriod = Duration(hours: 1);

  /// The newer version published upstream, or null when there is nothing to
  /// say. Never set to a version that is not newer than this build.
  String? available;

  /// The version the person dismissed. The line stays away for that version
  /// and comes back for a newer one, which is what «إخفاء» means: the notice is
  /// information about a release, not about the app in general.
  String? snoozedVersion;

  /// When it was dismissed. Nothing decides on it - a newer release is what
  /// brings the line back - it is kept so the row can say how long ago.
  DateTime? snoozedUntil;

  /// The clock, so a test can move a day without waiting for one.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// What the last check actually established. The row in More reads this and
  /// nothing else, so it can never claim to be current when the check failed.
  UpdateState state = UpdateState.unknown;

  /// The newest version the check has ever seen, whether or not it is newer.
  String? latestSeen;

  /// What the More row says under «التحديثات».
  String get rowSubtitle {
    switch (state) {
      case UpdateState.update:
        return Tr.t('إصدار جديد متاح: {v}',
            <String, String>{'v': available ?? latestSeen ?? ''});
      case UpdateState.current:
        return Tr.t('أنت على أحدث إصدار');
      case UpdateState.failed:
        return Tr.t('تعذّر الفحص الآن — تحقق من اتصالك');
      case UpdateState.unknown:
        // A row that says «لم يُفحص بعد» tells a person nothing he can use.
        // Before the first check the honest, plain line is the same one the
        // app shows when it knows it is current.
        return Tr.t('التطبيق محدّث');
    }
  }

  /// Whether the line belongs on screen right now.
  bool get showing {
    final String? v = available;
    return v != null && v != snoozedVersion;
  }

  /// Reads what was already dismissed. Cheap, and safe to call on every start.
  Future<void> init() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      _readDismissed(p);
    } catch (_) {
      snoozedVersion = null;
    }
    notifyListeners();
  }

  /// At most one successful check a day, and at most one attempt an hour.
  ///
  /// A fresh install asks on its first launch: the card blocks nothing, so
  /// there is no reason to keep the truth from a new user. A failed attempt is
  /// NOT recorded as a check - a dropped request must not buy a day of silence -
  /// but it does stamp the attempt, so an offline phone is not asked again
  /// inside the same hour.
  Future<void> maybeCheck({http.Client? client}) async {
    SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    _readDismissed(p);
    final DateTime now = clock();
    final int last = p.getInt(_kChecked) ?? 0;
    if (last != 0) {
      final DateTime lastAt = DateTime.fromMillisecondsSinceEpoch(last);
      if (now.difference(lastAt) < _period) return;
    }
    final int attempt = p.getInt(_kAttempt) ?? 0;
    if (attempt != 0) {
      final DateTime attemptAt = DateTime.fromMillisecondsSinceEpoch(attempt);
      if (now.difference(attemptAt) < _retryPeriod) return;
    }
    await p.setInt(_kAttempt, now.millisecondsSinceEpoch);

    String? tag;
    try {
      final http.Response res = await (client ?? http.Client())
          .get(Uri.parse(endpoint), headers: const <String, String>{
        'Accept': 'application/vnd.github+json',
      });
      if (res.statusCode == 200) {
        final Object? body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          final Object? t = body['tag_name'];
          if (t is String && t.trim().isNotEmpty) tag = t.trim();
        }
      }
    } catch (_) {
      // Offline, rate-limited, malformed, a timeout: all the same answer.
      tag = null;
    }
    // Only an answer that came back is a check. A failure leaves the day's
    // stamp alone and is throttled by the attempt stamp instead.
    if (tag != null) await p.setInt(_kChecked, now.millisecondsSinceEpoch);
    final String installed = AppVersion.name;
    available = (tag != null && installed.isNotEmpty && isNewer(tag, installed))
        ? _clean(tag)
        : null;
    notifyListeners();
  }

  /// Checks now, whatever the 24-hour period says: the row in More is a button
  /// a person presses, and a press that does nothing is not a check. Every
  /// outcome still writes the timestamp, so a failure cannot become a loop.
  Future<void> checkNow({http.Client? client}) async {
    SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    _readDismissed(p);
    String? tag;
    try {
      final http.Response res = await (client ?? http.Client())
          .get(Uri.parse(endpoint), headers: const <String, String>{
        'Accept': 'application/vnd.github+json',
      });
      if (res.statusCode == 200) {
        final Object? body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          final Object? t = body['tag_name'];
          if (t is String && t.trim().isNotEmpty) tag = t.trim();
        }
      }
    } catch (_) {
      tag = null;
    }
    await p.setInt(_kChecked, clock().millisecondsSinceEpoch);
    final String installed = AppVersion.name;
    available = (tag != null && installed.isNotEmpty && isNewer(tag, installed))
        ? _clean(tag)
        : null;
    latestSeen = tag;
    state = available != null
        ? UpdateState.update
        : (tag == null ? UpdateState.failed : UpdateState.current);
    notifyListeners();
  }

  /// Takes the line off for this version. A newer release brings it back.
  Future<void> dismiss() async {
    final String? v = available;
    if (v == null) return;
    snoozedVersion = v;
    snoozedUntil = clock();
    notifyListeners();
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_kDismissed, v);
    } catch (_) {
      // The dismissal still holds for this session.
    }
  }

  void _readDismissed(SharedPreferences p) {
    snoozedVersion = p.getString(_kDismissed);
  }

  /// A leading «v» and a build suffix are both dropped, so a tag, a tag
  /// without its v and a tag with a +build number all mean one version.
  static String _clean(String tag) {
    String s = tag.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final int plus = s.indexOf('+');
    if (plus >= 0) s = s.substring(0, plus);
    return s;
  }

  /// Whether [tag] names a version newer than [installed], compared as dotted
  /// numbers - the same string the About page reads from the package, so a
  /// release tag and an installed build are compared in one language.
  static bool isNewer(String tag, String installed) {
    final List<int> a = _parts(tag);
    final List<int> b = _parts(installed);
    if (a.isEmpty || b.isEmpty) return false;
    for (int i = 0; i < 3; i++) {
      final int x = i < a.length ? a[i] : 0;
      final int y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  static List<int> _parts(String v) {
    final String s = _clean(v);
    if (s.isEmpty) return const <int>[];
    final List<int> out = <int>[];
    for (final String part in s.split('.')) {
      final Match? m = RegExp(r'\d+').firstMatch(part);
      out.add(m == null ? 0 : int.parse(m.group(0)!));
    }
    return out;
  }
}
