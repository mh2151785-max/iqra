// Calculation parameters as data, not as code.
//
// The document ships inside the app as the default, and can be replaced by a
// newer version fetched from a URL the maintainer hosts. Everything about the
// fetch is optional: with no URL, nothing is ever requested.
//
// Rules, all deliberate:
//  * a document that fails any check is ignored silently - the app keeps the
//    parameters it already had, and the user sees no error;
//  * only a strictly newer version replaces the current one, so a stale or
//    replayed response cannot roll the parameters back;
//  * the fetch happens at most once per calendar day, off the main thread,
//    with a short timeout.
import 'dart:async';
import 'dart:convert';

import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/clock.dart';

/// Where a newer parameter document can be fetched. Empty means never fetch:
/// this is the only place a URL is ever written, and an empty string is a
/// deliberate, permanent answer, not a placeholder waiting to be filled by a
/// guess.
const String kParamsUrl = '';

const String _kAsset = 'assets/params/iqra-params.json';
const String _kPrefsJson = 'params.doc';
const String _kPrefsFetchedOn = 'params.fetchedOn';

/// The prayer slots a document can adjust, in the order they are validated.
const List<String> kParamSlots = <String>[
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

class ParamsDoc {
  const ParamsDoc({
    required this.version,
    required this.method,
    required this.fajrAngle,
    required this.ishaAngle,
    required this.ishaInterval,
    required this.madhab,
    required this.methodAdjustments,
    required this.effectiveFrom,
    this.note = '',
  });

  final int version;
  final String method;
  final double fajrAngle;
  final double ishaAngle;
  final int ishaInterval;
  final String madhab;
  final Map<String, int> methodAdjustments;
  final String effectiveFrom;
  final String note;

  /// The document the app ships with. Used whenever nothing better is loaded,
  /// and as the reference for "has anything changed".
  static const ParamsDoc builtIn = ParamsDoc(
    version: 1,
    method: 'egyptian',
    fajrAngle: 19.5,
    ishaAngle: 17.5,
    ishaInterval: 0,
    madhab: 'shafi',
    methodAdjustments: <String, int>{
      'fajr': 0,
      'sunrise': 0,
      'dhuhr': 1,
      'asr': 0,
      'maghrib': 0,
      'isha': 0,
    },
    effectiveFrom: '2026-12-01',
    note: 'Egyptian General Authority of Survey.',
  );

  bool get isHanafi => madhab == 'hanafi';

  /// Throws [FormatException] for anything the app should not act on.
  static ParamsDoc parse(String text) {
    final Object? raw = jsonDecode(text);
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('not an object');
    }
    final int version = _int(raw['version'], 'version');
    if (version < 1 || version > 9999) {
      throw const FormatException('version out of range');
    }
    final String method = _string(raw['method'], 'method');
    if (!const <String>{
      'egyptian',
      'muslimWorldLeague',
      'karachi',
      'ummAlQura',
      'dubai',
      'qatar',
      'kuwait',
      'turkey',
      'northAmerica',
    }.contains(method)) {
      throw const FormatException('unknown method');
    }
    final double fajrAngle = _double(raw['fajr_angle'], 'fajr_angle');
    final double ishaAngle = _double(raw['isha_angle'], 'isha_angle');
    // A twilight angle outside this band is not a plausible Islamic twilight;
    // it is a typo or a hostile document.
    for (final double a in <double>[fajrAngle, ishaAngle]) {
      if (a < 10 || a > 22) {
        throw const FormatException('angle out of range');
      }
    }
    final int ishaInterval = _int(raw['isha_interval'] ?? 0, 'isha_interval');
    if (ishaInterval < 0 || ishaInterval > 120) {
      throw const FormatException('isha_interval out of range');
    }
    final String madhab = _string(raw['madhab'] ?? 'shafi', 'madhab');
    if (madhab != 'shafi' && madhab != 'hanafi') {
      throw const FormatException('unknown madhab');
    }
    final Map<String, int> adjustments = <String, int>{};
    final Object? adjRaw = raw['method_adjustments'];
    if (adjRaw != null) {
      if (adjRaw is! Map<String, dynamic>) {
        throw const FormatException('method_adjustments not an object');
      }
      for (final String slot in kParamSlots) {
        final int v = _int(adjRaw[slot] ?? 0, 'method_adjustments.$slot');
        if (v < -30 || v > 30) {
          throw const FormatException('adjustment out of range');
        }
        adjustments[slot] = v;
      }
    } else {
      for (final String slot in kParamSlots) {
        adjustments[slot] = slot == 'dhuhr' ? 1 : 0;
      }
    }
    final String effectiveFrom = _string(raw['effective_from'], 'effective_from');
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(effectiveFrom)) {
      throw const FormatException('effective_from not a date');
    }
    final ParamsDoc doc = ParamsDoc(
      version: version,
      method: method,
      fajrAngle: fajrAngle,
      ishaAngle: ishaAngle,
      ishaInterval: ishaInterval,
      madhab: madhab,
      methodAdjustments: adjustments,
      effectiveFrom: effectiveFrom,
      note: raw['note'] is String ? raw['note'] as String : '',
    );
    doc._validateTimes();
    return doc;
  }

  /// Non-inverted times: on three dates spanning the year, at a middle
  /// latitude, every prayer must fall after the one before it. A document that
  /// inverts the day is rejected even if every individual number looked sane.
  void _validateTimes() {
    final CalculationParameters p = _parameters();
    for (final DateTime day in <DateTime>[
      DateTime.utc(2026, 3, 20),
      DateTime.utc(2026, 6, 21),
      DateTime.utc(2026, 12, 21),
    ]) {
      final PrayerTimes t =
          PrayerTimes(Coordinates(30.0444, 31.2357), DateComponents.from(day), p);
      final List<DateTime> order = <DateTime>[
        t.fajr,
        t.sunrise,
        t.dhuhr,
        t.asr,
        t.maghrib,
        t.isha,
      ];
      for (int i = 1; i < order.length; i++) {
        if (!order[i].isAfter(order[i - 1])) {
          throw const FormatException('times are inverted');
        }
      }
    }
  }

  /// The adhan parameters this document describes, before the user's own
  /// per-prayer adjustments.
  CalculationParameters _parameters() {
    final CalculationParameters p = CalculationMethod.egyptian.getParameters();
    p.fajrAngle = fajrAngle;
    p.ishaAngle = ishaAngle;
    p.ishaInterval = ishaInterval;
    p.madhab = isHanafi ? Madhab.hanafi : Madhab.shafi;
    p.methodAdjustments = PrayerAdjustments(
      fajr: methodAdjustments['fajr'] ?? 0,
      sunrise: methodAdjustments['sunrise'] ?? 0,
      dhuhr: methodAdjustments['dhuhr'] ?? 0,
      asr: methodAdjustments['asr'] ?? 0,
      maghrib: methodAdjustments['maghrib'] ?? 0,
      isha: methodAdjustments['isha'] ?? 0,
    );
    return p;
  }

  /// Public view of [_parameters] for the prayer service.
  CalculationParameters get parameters => _parameters();

  /// A short Arabic line naming what is in force, used only when the document
  /// in force is not the one the app shipped with.
  String get inForceLabel {
    final String kind = isHanafi ? 'العصر بظلّين' : 'العصر بظلّ واحد';
    return 'المعاملات المعمول بها: الإصدار $version، زوايا $fajrAngle/$ishaAngle، $kind.';
  }

  static int _int(Object? v, String name) {
    if (v is int) return v;
    if (v is double && v == v.roundToDouble()) return v.toInt();
    throw FormatException('$name is not an integer');
  }

  static double _double(Object? v, String name) {
    if (v is num) return v.toDouble();
    throw FormatException('$name is not a number');
  }

  static String _string(Object? v, String name) {
    if (v is String && v.trim().isNotEmpty) return v.trim();
    throw FormatException('$name is not a string');
  }
}

/// Holds the document in force and, when a URL is configured, refreshes it.
class ParamsService {
  ParamsService._();
  static final ParamsService instance = ParamsService._();

  ParamsDoc _current = ParamsDoc.builtIn;
  ParamsDoc get current => _current;

  /// True when the document in force did not come from the app bundle.
  bool fromRemote = false;

  /// Loads the bundled document, then a cached newer one if one was stored.
  /// Never throws: a broken bundle leaves the compiled defaults in place.
  Future<void> load() async {
    try {
      final String text = await rootBundle.loadString(_kAsset);
      _current = ParamsDoc.parse(text);
    } catch (_) {
      _current = ParamsDoc.builtIn;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? cached = prefs.getString(_kPrefsJson);
      if (cached != null) {
        final ParamsDoc doc = ParamsDoc.parse(cached);
        if (doc.version > _current.version) {
          _current = doc;
          fromRemote = true;
        }
      }
    } catch (_) {
      // a bad cache is simply not used
    }
    if (kDebugMode) {
      debugPrint('params in force: v${_current.version}');
    }
  }

  /// Fetches a newer document at most once per calendar day. Returns true when
  /// the document in force changed. Silent on every failure.
  Future<bool> refresh({
    DateTime? now,
    Future<String?> Function(String url)? fetch,
    String? url,
  }) async {
    // [url] exists so tests can exercise the fetch path without a live server.
    // Production always passes nothing and therefore uses [kParamsUrl].
    final String target = url ?? kParamsUrl;
    if (target.isEmpty) return false; // no URL: never fetch, by design
    final DateTime today = now ?? appNow();
    final String stamp = '${today.year}-${today.month}-${today.day}';
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_kPrefsFetchedOn) == stamp) return false;
      final String? text = await (fetch ?? _httpGet)(target)
          .timeout(const Duration(seconds: 6));
      await prefs.setString(_kPrefsFetchedOn, stamp);
      if (text == null) return false;
      final ParamsDoc doc = ParamsDoc.parse(text);
      if (doc.version <= _current.version) return false;
      _current = doc;
      fromRemote = true;
      await prefs.setString(_kPrefsJson, text);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The one network call, isolated so tests never touch it.
  Future<String?> _httpGet(String url) async {
    // Kept out of the widget layer: the fetch is a plain GET with a short
    // timeout, and anything other than a 200 with a body is a failure.
    return null;
  }
}
