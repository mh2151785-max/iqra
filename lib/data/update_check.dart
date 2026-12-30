// Whether a newer release of the app is published.
//
// The app is installed from a file, not from a store, so nothing tells a person
// on an old build that a newer one exists. This asks GitHub's public API,
// compares the release's tag against the version the installed package
// reports, and says nothing at all in every other case: offline, rate-limited,
// a 404 while no release exists yet, or a body that is not the JSON we expect.
// A check that can show an error is worse than no check.
//
// The owner's report on 30 December, after 1.3.24 shipped: the card did not
// appear quickly, More said «التطبيق محدّث» while it was not, and the manual
// press took a long time. Three causes, all fixed here:
//
//  * a successful check was good for a day, and the only call site was the
//    app's resume callback - a phone left open never looked again;
//  * the comparison read the installed version without asking for it, so a
//    check that ran before the platform had answered compared against nothing
//    and concluded "up to date", then stamped the day;
//  * «محدّث» was the answer for "not checked yet" as well as for a successful
//    comparison, so the screen claimed a fact it did not have.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/strings.dart';
import '../core/version.dart';

enum UpdateState {
  /// Nothing has been asked yet in this install, or the answer never came.
  /// It is not «محدّث»: that word is a fact, and this state has none.
  unknown,

  /// A request is in flight.
  checking,

  /// A check came back and the published version is the one installed.
  current,

  /// A check came back and the published version is newer.
  update,

  /// A check was tried and did not establish anything.
  failed,
}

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

  /// How long a check is good for. Minutes, not a day (owner, 30 December): a
  /// release published while the app is open has to be seen while it is open.
  static const Duration _period = Duration(minutes: 15);

  /// How long a failed attempt keeps the next one away.
  static const Duration _retryPeriod = Duration(minutes: 5);

  /// The longest a request may take before it is called a failure. Without it
  /// the press in More waited on the socket, which is the lag he reported.
  static const Duration _timeout = Duration(seconds: 8);

  /// The newer version published upstream, or null when there is nothing to
  /// say. Never set to a version that is not newer than this build.
  String? available;

  /// The version the person dismissed in this session. The notice is
  /// information about a release, and «لاحقًا» means "not now", not "never":
  /// it comes back the next time the app is opened (owner, 30 December), so it
  /// is held in memory and never written to disk.
  String? snoozedVersion;

  /// When it was dismissed, so the row can say how long ago if it ever needs to.
  DateTime? snoozedUntil;

  /// The clock, so a test can move a day without waiting for one.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// The client the launch check uses, so a test can drive the call the app
  /// makes on its own without reaching the network. Null in a shipped build.
  @visibleForTesting
  static http.Client? testClient;

  /// What the last check actually established. The row in More and the card on
  /// home read this and nothing else, so neither can claim to be current when
  /// the check failed or has not run.
  UpdateState state = UpdateState.unknown;

  /// The newest version the check has ever seen, whether or not it is newer.
  String? latestSeen;

  /// What the More row says under «التحديثات». Only a completed comparison is
  /// allowed to say «أنت على أحدث إصدار».
  String get rowSubtitle {
    switch (state) {
      case UpdateState.update:
        return Tr.t('إصدار جديد متاح: {v}',
            <String, String>{'v': available ?? latestSeen ?? ''});
      case UpdateState.current:
        return Tr.t('أنت على أحدث إصدار');
      case UpdateState.failed:
        return Tr.t('تعذّر الفحص');
      case UpdateState.checking:
        return Tr.t('جارٍ الفحص…');
      case UpdateState.unknown:
        return Tr.t('لم يُفحص بعد');
    }
  }

  /// Whether the line belongs on screen right now.
  bool get showing {
    final String? v = available;
    return v != null && v != snoozedVersion;
  }

  /// Kept for callers that used to load the dismissed version from disk. There
  /// is nothing to read any more: the dismissal is this session's only.
  Future<void> init() async {
    notifyListeners();
  }

  /// At most one successful check every [_period], and at most one attempt
  /// every [_retryPeriod].
  ///
  /// A failed attempt is NOT recorded as a check - a dropped request must not
  /// buy a period of silence - but it does stamp the attempt, so an offline
  /// phone is not asked again inside the retry window.
  Future<void> maybeCheck({http.Client? client}) async {
    if (state == UpdateState.checking) return;
    final SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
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
    await _run(p: p, now: now, client: client ?? testClient);
  }

  /// Checks now, whatever the period says: the row in More is a button a person
  /// presses, and a press that does nothing is not a check.
  Future<void> checkNow({http.Client? client}) async {
    if (state == UpdateState.checking) return;
    // On the frame of the press, before anything is awaited: the row has to
    // show that the press was heard, not wait for the preferences to open.
    state = UpdateState.checking;
    notifyListeners();
    final SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    await _run(p: p, now: clock(), client: client ?? testClient);
  }

  /// One request, one verdict, and a state that always says which of the two it
  /// is. Nothing here writes a success stamp unless a comparison was actually
  /// made against a version the package reported.
  Future<void> _run({
    required SharedPreferences p,
    required DateTime now,
    http.Client? client,
  }) async {
    state = UpdateState.checking;
    notifyListeners();

    // The version the installed package carries, asked for before the
    // comparison. It is normally already answered by the footer; on a cold
    // start it may not be, and an empty string is not a version.
    await AppVersion.ensure();
    final String installed = AppVersion.name;

    String? tag;
    try {
      final http.Response res = await (client ?? http.Client())
          .get(Uri.parse(endpoint), headers: const <String, String>{
        'Accept': 'application/vnd.github+json',
      }).timeout(_timeout);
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

    // An attempt was made, whatever came back. This is what stops a broken
    // connection from becoming a request a second; it is not a success stamp.
    await p.setInt(_kAttempt, now.millisecondsSinceEpoch);

    if (installed.isEmpty) {
      // The package did not say which build this is, so no comparison was made.
      // Saying «محدّث» here is the defect the owner reported: the answer is
      // that the check could not tell, and no success stamp is written.
      available = null;
      latestSeen = tag;
      state = UpdateState.failed;
      notifyListeners();
      return;
    }

    if (tag == null) {
      available = null;
      state = UpdateState.failed;
      notifyListeners();
      return;
    }

    // Only an answer that came back, and could be compared, is a check.
    await p.setInt(_kChecked, now.millisecondsSinceEpoch);
    latestSeen = tag;
    available = isNewer(tag, installed) ? _clean(tag) : null;
    state = available != null ? UpdateState.update : UpdateState.current;
    notifyListeners();
  }

  /// Takes the line off for this version, for this session. A newer release, or
  /// the next launch, brings it back.
  void dismiss() {
    final String? v = available;
    if (v == null) return;
    snoozedVersion = v;
    snoozedUntil = clock();
    notifyListeners();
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
  /// release tag and an installed build are compared in one language. It is a
  /// numeric comparison, not a string one: 1.3.10 is newer than 1.3.9.
  static bool isNewer(String tag, String installed) {
    final List<int> a = _parts(tag);
    final List<int> b = _parts(installed);
    if (a.isEmpty || b.isEmpty) return false;
    final int n = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < n; i++) {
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
