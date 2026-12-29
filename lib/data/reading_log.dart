// What was read, by day.
//
// The weekly summary is not a score and not a streak: it answers "how much did
// I read this week" with the pages that were actually on screen. So the log
// keeps a page once per day - turning back and forth over the same page does
// not count twice - and keeps sixty days, which is enough for a week and for a
// month's glance without becoming a history of everything.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/clock.dart';

class ReadingLog extends ChangeNotifier {
  ReadingLog._();
  static final ReadingLog instance = ReadingLog._();

  static const String _key = 'readingLog';
  static const int _keepDays = 60;

  /// Day key (yyyy-mm-dd) to the pages seen that day.
  final Map<String, Set<int>> _byDay = <String, Set<int>>{};

  /// The first day the log has anything for. A week of data means a week of
  /// use, not seven days that happened to have a page in them: a week of
  /// silence is still a week, and a card that waits for seven busy days may
  /// never appear at all.
  String? _since;

  Future<void> init() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    _since = p.getString('${_key}Since');
    final String? raw = p.getString(_key);
    if (raw == null || raw.isEmpty) return;
    try {
      final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
      m.forEach((String day, dynamic pages) {
        _byDay[day] = <int>{
          for (final dynamic x in (pages as List<dynamic>)) (x as num).toInt(),
        };
      });
      notifyListeners();
    } catch (_) {
      _byDay.clear();
    }
  }

  /// Empties the log. For tests, and for a backup restore that replaces it.
  @visibleForTesting
  void clearForTest() {
    _byDay.clear();
    _since = null;
    notifyListeners();
  }

  static String dayKey(DateTime at) =>
      '${at.year.toString().padLeft(4, '0')}-'
      '${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')}';

  /// A page was on screen. Called from the one place a position is saved, so
  /// every way of turning a page counts and nothing has to remember to log.
  Future<void> record(int page, {DateTime? at}) async {
    final DateTime now = at ?? appNow();
    final String key = dayKey(now);
    _since ??= key;
    final Set<int> pages = _byDay.putIfAbsent(key, () => <int>{});
    if (!pages.add(page)) return;
    _trim(now);
    notifyListeners();
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString('${_key}Since', _since ?? key);
    await p.setString(
      _key,
      jsonEncode(<String, List<int>>{
        for (final MapEntry<String, Set<int>> e in _byDay.entries)
          e.key: e.value.toList()..sort(),
      }),
    );
  }

  void _trim(DateTime now) {
    final DateTime floor = now.subtract(const Duration(days: _keepDays));
    _byDay.removeWhere((String day, _) {
      final DateTime? d = DateTime.tryParse(day);
      return d == null || d.isBefore(floor);
    });
  }

  /// The last seven days, today included.
  List<({String day, int pages})> week(DateTime now) {
    final List<({String day, int pages})> out = <({String day, int pages})>[];
    for (int i = 6; i >= 0; i--) {
      final String key = dayKey(now.subtract(Duration(days: i)));
      out.add((day: key, pages: _byDay[key]?.length ?? 0));
    }
    return out;
  }

  /// Whether there is a week to summarise: seven days of the log, with the
  /// oldest of them inside this week. Before that the card does not exist at
  /// all rather than showing a week of zeros.
  bool hasWeek(DateTime now) {
    final String? since = _since;
    if (since == null) return false;
    return since.compareTo(dayKey(now.subtract(const Duration(days: 6)))) <= 0;
  }
}
