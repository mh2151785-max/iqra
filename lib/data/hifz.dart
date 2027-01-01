// Hifz: what he is memorising, and when to review it.
//
// A hifz item is a range of ayahs inside one surah - the unit people actually
// memorise ("al-Baqarah 1-5", "al-Mulk whole"). It carries its own state, the
// last time it was reviewed and the next time it is due. Review intervals are
// spaced: one day after the first pass, then doubling, capped at a month, and
// any "needs review" puts it back to tomorrow. Nothing here is content: the
// ayahs come from the database, and a range that does not exist in the surah
// cannot be created.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/strings.dart';

DateTime hifzDateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

enum HifzState {
  /// Started, not held yet.
  learning,

  /// Held, and in the review rotation.
  memorised,

  /// Slipping; comes back tomorrow.
  needsReview,
}

extension HifzStateAr on HifzState {
  /// The state as a key for Tr.t. It used to be the sentence itself, which is
  /// how «قيد الحفظ» reached an English screen: a literal that is already in the
  /// translation table passes a coverage test and still renders untranslated
  /// when nothing asks for the translation.
  String get label => switch (this) {
        HifzState.learning => kHifzLearning,
        HifzState.memorised => kHifzMemorised,
        HifzState.needsReview => kHifzNeedsReview,
      };
}

class HifzItem {
  HifzItem({
    required this.id,
    required this.surah,
    required this.fromAyah,
    required this.toAyah,
    required this.state,
    required this.addedAt,
    this.memorisedAt,
    this.lastReviewedAt,
    this.nextReviewAt,
    this.reviews = 0,
  });

  final String id;
  final int surah;
  final int fromAyah;
  final int toAyah;
  HifzState state;
  final DateTime addedAt;

  /// The day this range was first held. Null while it is still being learnt.
  /// It is what the log prints, and it never moves: a later review is not a
  /// second memorisation.
  DateTime? memorisedAt;
  DateTime? lastReviewedAt;
  DateTime? nextReviewAt;
  int reviews;

  int get ayahCount => toAyah - fromAyah + 1;

  /// Days past due, from the date it was set for. The app reports the gap; it
  /// never moves the date to make itself look on time.
  int daysOverdue(DateTime today) {
    final DateTime? next = nextReviewAt;
    if (next == null) return 0;
    final int d = hifzDateOnly(today).difference(next).inDays;
    return d > 0 ? d : 0;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'surah': surah,
        'from': fromAyah,
        'to': toAyah,
        'state': state.name,
        'added': addedAt.toIso8601String(),
        'memorised': memorisedAt?.toIso8601String(),
        'reviewed': lastReviewedAt?.toIso8601String(),
        'next': nextReviewAt?.toIso8601String(),
        'reviews': reviews,
      };

  static HifzItem? fromJson(Map<String, dynamic> m) {
    try {
      final String stateName = m['state'] as String? ?? 'learning';
      final HifzState state = HifzState.values.firstWhere(
        (HifzState s) => s.name == stateName,
        orElse: () => HifzState.learning,
      );
      final int from = m['from'] as int;
      final int to = m['to'] as int;
      if (to < from) return null;
      return HifzItem(
        id: m['id'] as String,
        surah: m['surah'] as int,
        fromAyah: from,
        toAyah: to,
        state: state,
        addedAt: hifzDateOnly(DateTime.parse(m['added'] as String)),
        // A record written before this field existed still has its history:
        // the day it was last reviewed was the day it was held.
        memorisedAt: m['memorised'] != null
            ? hifzDateOnly(DateTime.parse(m['memorised'] as String))
            : (state == HifzState.learning || m['reviewed'] == null
                ? null
                : hifzDateOnly(DateTime.parse(m['reviewed'] as String))),
        lastReviewedAt: m['reviewed'] == null
            ? null
            : hifzDateOnly(DateTime.parse(m['reviewed'] as String)),
        nextReviewAt: m['next'] == null
            ? null
            : hifzDateOnly(DateTime.parse(m['next'] as String)),
        reviews: (m['reviews'] as int?) ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// What one surah has held, and what is left of it.
@immutable
class HifzSurahProgress {
  const HifzSurahProgress({
    required this.surah,
    required this.held,
    required this.total,
    required this.ranges,
  });

  final int surah;

  /// Ayahs held, counted from the ranges that have been memorised.
  final int held;
  final int total;

  /// How many ranges of this surah are in the log.
  final int ranges;

  int get remaining => total - held;
  bool get complete => remaining <= 0;
  bool get started => held > 0;

  /// «حفظت ٧ من ٢٨٦» - the numbers only; the page owns the words.
  @override
  String toString() => 'HifzSurahProgress($surah: $held/$total)';
}

class Hifz extends ChangeNotifier {
  Hifz._();
  static final Hifz instance = Hifz._();
  static const String _key = 'hifz';

  /// Spacing: 1 day, then doubling, capped here.
  /// The longest gap in [spacingDays], kept named for the page that prints it.
  static const int maxIntervalDays = 30;

  /// The clock, so the review schedule can be tested with the date moved.
  DateTime Function() clock = DateTime.now;

  List<HifzItem> items = const [];
  bool _loaded = false;

  /// Ids are the clock plus a counter: two ranges added inside the same
  /// microsecond (a frozen test clock, or a fast double tap) must not collide.
  static int _seq = 0;

  DateTime get today => hifzDateOnly(clock());

  /// Drops the record held in memory so the next [init] reads the store again.
  /// For tests that reload from a store they just rewrote; nothing in the app
  /// calls it.
  void debugForgetInMemory() {
    items = const <HifzItem>[];
    _loaded = false;
  }

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final out = <HifzItem>[];
        for (final e in jsonDecode(raw) as List<dynamic>) {
          final item = HifzItem.fromJson((e as Map).cast<String, dynamic>());
          if (item != null) out.add(item);
        }
        items = out;
      } catch (_) {
        // a corrupt record is dropped rather than crashing the screen
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Due today or overdue, oldest first. A learning item is never "due": it is
  /// not held yet, so there is nothing to review.
  List<HifzItem> get due {
    final out = items
        .where((HifzItem i) =>
            i.state != HifzState.learning &&
            i.nextReviewAt != null &&
            !i.nextReviewAt!.isAfter(today))
        .toList()
      ..sort((HifzItem a, HifzItem b) =>
          a.nextReviewAt!.compareTo(b.nextReviewAt!));
    return out;
  }

  List<HifzItem> get learning =>
      items.where((HifzItem i) => i.state == HifzState.learning).toList();

  List<HifzItem> get memorised =>
      items.where((HifzItem i) => i.state == HifzState.memorised).toList();

  HifzItem? byRange(int surah, int from, int to) {
    for (final HifzItem i in items) {
      if (i.surah == surah && i.fromAyah == from && i.toAyah == to) return i;
    }
    return null;
  }

  /// Overlap, not equality: memorising 1-5 and then 3-9 would double-count
  /// ayahs 3-5 in the progress, so the second range is refused.
  HifzItem? overlapping(int surah, int from, int to) {
    for (final HifzItem i in items) {
      if (i.surah != surah) continue;
      if (from <= i.toAyah && to >= i.fromAyah) return i;
    }
    return null;
  }

  Future<HifzItem> add({
    required int surah,
    required int fromAyah,
    required int toAyah,
    required int surahAyahCount,
    HifzState state = HifzState.learning,
  }) async {
    if (fromAyah < 1 || toAyah > surahAyahCount || toAyah < fromAyah) {
      throw ArgumentError('range outside the surah');
    }
    final HifzItem item = HifzItem(
      id: '${clock().microsecondsSinceEpoch}-${_seq++}',
      surah: surah,
      fromAyah: fromAyah,
      toAyah: toAyah,
      state: state,
      addedAt: today,
      // A range can be added already held (a range he memorised before the app
      // kept this). It belongs in the log from that day, not from never.
      memorisedAt: state == HifzState.learning ? null : today,
      nextReviewAt: state == HifzState.learning ? null : _nextFrom(today, 0),
    );
    items = <HifzItem>[item, ...items];
    await _save();
    return item;
  }

  /// "I have it": starts or advances the review spacing.
  Future<void> markMemorised(String id) async {
    final HifzItem? item = _find(id);
    if (item == null) return;
    item.state = HifzState.memorised;
    item.memorisedAt ??= today;
    item.lastReviewedAt = today;
    item.nextReviewAt = _nextFrom(today, item.reviews);
    item.reviews += 1;
    await _save();
  }

  /// "It slipped": back to tomorrow, and the spacing restarts.
  Future<void> markNeedsReview(String id) async {
    final HifzItem? item = _find(id);
    if (item == null) return;
    item.state = HifzState.needsReview;
    item.lastReviewedAt = today;
    item.reviews = 0;
    item.nextReviewAt = today.add(const Duration(days: 1));
    await _save();
  }

  /// A review that went well, without changing the state's meaning.
  Future<void> reviewed(String id) async {
    final HifzItem? item = _find(id);
    if (item == null) return;
    item.lastReviewedAt = today;
    item.nextReviewAt = _nextFrom(today, item.reviews);
    item.reviews += 1;
    if (item.state == HifzState.needsReview) item.state = HifzState.memorised;
    await _save();
  }

  Future<void> remove(String id) async {
    items = items.where((HifzItem i) => i.id != id).toList();
    await _save();
  }

  // ---- the log, the progress, and where the next range starts
  //
  // What the owner asked for on 27 December: every range he held is on record
  // with its surah, its ayahs and the day he held it; the surah says how many
  // ayahs are left; and the range he held stays in front of him so the next one
  // starts where he stopped instead of from the top of the surah.

  /// Ranges that have been held, newest first. A range still being learnt is
  /// not in the log: it has not been memorised yet.
  List<HifzItem> get log {
    final out = items.where((HifzItem i) => i.memorisedAt != null).toList()
      ..sort((HifzItem a, HifzItem b) {
        final int byDate = b.memorisedAt!.compareTo(a.memorisedAt!);
        if (byDate != 0) return byDate;
        // Same day: the later ayahs were the later work.
        return b.toAyah.compareTo(a.toAyah);
      });
    return out;
  }

  /// The log for one surah, newest first.
  List<HifzItem> logFor(int surah) =>
      log.where((HifzItem i) => i.surah == surah).toList();

  /// How much of a surah is held, and how much is left.
  ///
  /// Ayahs, not ranges: «حفظت ٧ من ٢٨٦» is a count of ayahs. A range that
  /// slipped still counts as held work - he memorised those ayahs, and the
  /// surah's total must not shrink because a review is due.
  HifzSurahProgress progressFor(int surah, int surahAyahCount) {
    // Ayahs, counted once. Adding the ranges up would count 1-7 and 1-12 as
    // nineteen ayahs of a twelve-ayah stretch, and «حفظت ١٩ من ٢٨٦» would be a
    // number the mushaf does not have. The ranges are merged into the ayahs
    // they cover, and the union is what is held.
    final List<List<int>> spans = <List<int>>[
      for (final HifzItem i in items)
        if (i.surah == surah && i.state != HifzState.learning)
          <int>[i.fromAyah, i.toAyah],
    ]..sort((List<int> a, List<int> b) => a[0].compareTo(b[0]));
    int held = 0;
    int spanStart = 0;
    int spanEnd = 0;
    for (final List<int> span in spans) {
      if (spanStart == 0) {
        spanStart = span[0];
        spanEnd = span[1];
        continue;
      }
      if (span[0] <= spanEnd + 1) {
        if (span[1] > spanEnd) spanEnd = span[1];
      } else {
        held += spanEnd - spanStart + 1;
        spanStart = span[0];
        spanEnd = span[1];
      }
    }
    if (spanStart != 0) held += spanEnd - spanStart + 1;
    if (held > surahAyahCount) held = surahAyahCount;
    return HifzSurahProgress(
      surah: surah,
      held: held,
      total: surahAyahCount,
      ranges: logFor(surah).length,
    );
  }

  /// The ayah the next range should start at: one past the last ayah held in
  /// this surah, or 1 if nothing is held yet, or null when the surah is done.
  ///
  /// It is the last ayah held, not the last range added: a man who held 1-7 and
  /// then 20-25 goes on from 26, not from 8.
  int? nextStartAyah(int surah, int surahAyahCount) {
    int last = 0;
    for (final HifzItem i in items) {
      if (i.surah != surah) continue;
      if (i.state == HifzState.learning) continue;
      if (i.toAyah > last) last = i.toAyah;
    }
    if (last >= surahAyahCount) return null;
    return last + 1;
  }

  /// The spacing between reviews: 1, 3, 7, 14, then 30 days.
  ///
  /// It doubled (1, 2, 4, 8, 16, 30) until 27 December; the owner replaced it
  /// with this ladder, which spends more of the early reviews on the days a
  /// fresh range is actually fragile and then settles at a month.
  static const List<int> spacingDays = <int>[1, 3, 7, 14, 30];

  DateTime _nextFrom(DateTime day, int reviews) {
    final int i = reviews < spacingDays.length
        ? reviews
        : spacingDays.length - 1;
    return day.add(Duration(days: spacingDays[i]));
  }

  /// The item with this id, or null. Public because the daily question records
  /// its answer against an item it looked up a day earlier.
  HifzItem? itemById(String id) => _find(id);

  HifzItem? _find(String id) {
    for (final HifzItem i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(items.map((HifzItem i) => i.toJson()).toList()));
    notifyListeners();
  }
}
