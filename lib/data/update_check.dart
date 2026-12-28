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
  static const String _kSnoozedVersion = 'updateSnoozedVersion';
  static const String _kSnoozedUntil = 'updateSnoozedUntil';

  /// How long a check is good for.
  static const Duration _period = Duration(hours: 24);

  /// The newer version published upstream, or null when there is nothing to
  /// say. Never set to a version that is not newer than this build.
  String? available;

  /// The version the person put off, and the moment the card is allowed back.
  /// «لاحقًا» means later, not never: on a build distributed outside any store,
  /// a card that can be dismissed for good lets a person sit on an old version
  /// until they forget the app exists, which is the whole reason this notice
  /// exists. The version is kept only as a tie-break, so putting off one
  /// release does not silence a different, newer one.
  String? snoozedVersion;
  DateTime? snoozedUntil;

  /// How long «لاحقًا» lasts.
  static const Duration snoozeFor = Duration(days: 3);

  /// The clock, so a test can let three days pass without waiting for them.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  bool _snoozed(String version) {
    if (snoozedVersion != version) return false;
    final DateTime? until = snoozedUntil;
    if (until == null) return false;
    return clock().isBefore(until);
  }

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
        return Tr.t('لم يُفحص بعد');
    }
  }

  /// Whether the line belongs on screen right now.
  bool get showing {
    final String? v = available;
    return v != null && !_snoozed(v);
  }

  /// Reads what was already dismissed. Cheap, and safe to call on every start.
  Future<void> init() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      _readSnooze(p);
    } catch (_) {
      snoozedVersion = null;
      snoozedUntil = null;
    }
    notifyListeners();
  }

  /// At most one request a day, and none at all on the first day.
  ///
  /// A fresh install has no stored timestamp, so this writes today's and
  /// returns without asking: a new user is not greeted with an update notice
  /// before they have read a page. Every outcome - including a failure - writes
  /// the timestamp, so a broken network cannot turn into a retry loop.
  Future<void> maybeCheck({http.Client? client}) async {
    SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    _readSnooze(p);
    final DateTime now = clock();
    final int last = p.getInt(_kChecked) ?? 0;
    if (last == 0) {
      await p.setInt(_kChecked, now.millisecondsSinceEpoch);
      notifyListeners();
      return;
    }
    final DateTime lastAt = DateTime.fromMillisecondsSinceEpoch(last);
    if (now.difference(lastAt) < _period) return;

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
    await p.setInt(_kChecked, now.millisecondsSinceEpoch);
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
    _readSnooze(p);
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

  /// Puts the line off for three days. It comes back on its own if the app is
  /// still on an older version by then.
  Future<void> dismiss() async {
    final String? v = available;
    if (v == null) return;
    snoozedVersion = v;
    snoozedUntil = clock().add(snoozeFor);
    notifyListeners();
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_kSnoozedVersion, v);
      await p.setInt(_kSnoozedUntil, snoozedUntil!.millisecondsSinceEpoch);
    } catch (_) {
      // The snooze still holds for this session.
    }
  }

  void _readSnooze(SharedPreferences p) {
    snoozedVersion = p.getString(_kSnoozedVersion);
    final int until = p.getInt(_kSnoozedUntil) ?? 0;
    snoozedUntil =
        until == 0 ? null : DateTime.fromMillisecondsSinceEpoch(until);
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
