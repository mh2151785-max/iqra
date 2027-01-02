import 'dart:async';
// Khatma: a plan to read the whole mushaf over a number of days.
//
// The day's portion is not "total divided by days" frozen at the start. It is
// worked out each day from where the reader actually is: pages still to read
// divided by days still left. Miss a day and tomorrow asks for more, which is
// the plan catching up by itself instead of drifting silently. Read ahead and
// it asks for less. The record of what was read is kept apart from the plan, so
// changing the plan never rewrites history, and a finished khatma is kept.
//
// "Today" comes from [clock], not from DateTime.now() at each call site, so the
// date-change behaviour can be tested with the clock moved.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/settings.dart';
import '../ui/mushaf_pagination.dart';
import 'content.dart';

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

String dayKey(DateTime t) => '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

class KhatmaPlan {
  const KhatmaPlan({
    required this.fromPage,
    required this.toPage,
    required this.days,
    required this.startDate,
    this.completed,
    this.basis = '',
    this.fromJuz,
    this.toJuz,
  });

  /// The plan in ajza: the juz he is in today and the juz the plan ends in.
  ///
  /// A page range cuts surahs in half, so the portion it names is a fragment of
  /// two surahs. The mushaf's own divisions are the juz (thirty of them), and a
  /// juz is a whole thing a reader can be told by name. A plan saved before the
  /// app divided by juz has these null until [Khatma.migrateToAjza] fills them.
  final int? fromJuz;
  final int? toJuz;

  /// What the page range was measured against. [basisPrinted] means the printed
  /// mushaf's page count, the only basis a plan may use now. An empty basis is a
  /// plan saved before the app asked for that number, and it is repaired once by
  /// [Khatma.migrateToPrintedBasis].
  static const String basisPrinted = 'printed';
  final String basis;

  final int fromPage;
  final int toPage;
  final int days;

  /// Midnight of the day the plan started.
  final DateTime startDate;

  /// The day the last page was read, or null while pages remain. The plan stays
  /// on screen that day so he sees it finished; it moves to history after.
  final String? completed;

  KhatmaPlan withCompleted(String? day) => KhatmaPlan(
        fromPage: fromPage,
        toPage: toPage,
        days: days,
        startDate: startDate,
        completed: day,
        basis: basis,
        fromJuz: fromJuz,
        toJuz: toJuz,
      );

  KhatmaPlan withAjza(int from, int to) => KhatmaPlan(
        fromPage: fromPage,
        toPage: toPage,
        days: days,
        startDate: startDate,
        completed: completed,
        basis: basis,
        fromJuz: from,
        toJuz: to,
      );

  int get totalPages => toPage - fromPage + 1;

  /// Midnight of the last day of the plan.
  DateTime get targetDate => startDate.add(Duration(days: math.max(0, days - 1)));

  Map<String, dynamic> toJson() => <String, dynamic>{
        'from': fromPage,
        'to': toPage,
        'days': days,
        'start': startDate.toIso8601String(),
        'completed': completed,
        'basis': basis,
        'fromJuz': fromJuz,
        'toJuz': toJuz,
      };

  static KhatmaPlan? fromJson(Map<String, dynamic> m) {
    try {
      final int days = m['days'] as int;
      if (days <= 0) return null;
      return KhatmaPlan(
        fromPage: m['from'] as int,
        toPage: m['to'] as int,
        days: days,
        startDate: dateOnly(DateTime.parse(m['start'] as String)),
        completed: m['completed'] as String?,
        basis: (m['basis'] as String?) ?? '',
        fromJuz: (m['fromJuz'] as num?)?.toInt(),
        toJuz: (m['toJuz'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}


/// The juz an ayah falls in, from the mushaf's own divisions.
///
/// The divisions are the printed mushaf's, so a juz boundary is where the print
/// puts it and not something this app works out. Ayahs are compared in reading
/// order: a juz holds every ayah up to its own last one.
int juzOfAyah(List<Division> juzs, int surah, int ayah) {
  if (juzs.isEmpty) return 1;
  for (final Division d in juzs) {
    final bool afterEnd = surah > d.endSurah ||
        (surah == d.endSurah && ayah > d.endAyah);
    if (!afterEnd) return d.index;
  }
  return juzs.last.index;
}


/// A page plan converted to ajza, without touching a single thing he has done.
///
/// The pages he has read stay read, the days stay elapsed and both dates stay
/// put: what changes is only how the rest is named. He is placed in the juz he
/// is standing in, so today's portion is the remainder of that juz and every
/// day after it is a whole one. A plan that already carries ajza comes back
/// untouched, so running this twice is the same as running it once.
KhatmaPlan migratePlanToAjza(
  KhatmaPlan plan,
  int pagesRead,
  List<Division> juzs,
  List<Ayah> Function(int page) ayahsOfPage,
) {
  if (plan.fromJuz != null || juzs.isEmpty) return plan;
  final int page = (plan.fromPage + pagesRead).clamp(plan.fromPage, plan.toPage);
  final List<Ayah> here = ayahsOfPage(page);
  final int from = here.isEmpty
      ? juzs.first.index
      : juzOfAyah(juzs, here.first.surah, here.first.ayah);
  final List<Ayah> last = ayahsOfPage(plan.toPage);
  final int to = last.isEmpty
      ? juzs.last.index
      : juzOfAyah(juzs, last.last.surah, last.last.ayah);
  return plan.withAjza(from, to < from ? from : to);
}

/// One day's record: the pages turned in the reader that day, plus whatever was
/// counted by hand from the home card. Two ways to record, one number.
class KhatmaDay {
  KhatmaDay({required this.date, Set<int>? pages, this.manual = 0})
      : pages = pages ?? <int>{};

  final String date;
  final Set<int> pages;
  int manual;

  int get count => pages.length + manual;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date,
        'pages': pages.toList()..sort(),
        'manual': manual,
      };

  static KhatmaDay? fromJson(Map<String, dynamic> m) {
    try {
      final raw = m['pages'];
      return KhatmaDay(
        date: m['date'] as String,
        pages: raw is List ? raw.map((e) => e as int).toSet() : <int>{},
        manual: (m['manual'] as int?) ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// A khatma that was finished and kept.
class KhatmaFinished {
  const KhatmaFinished({
    required this.fromPage,
    required this.toPage,
    required this.pages,
    required this.startDate,
    required this.finishedAt,
    required this.days,
  });

  final int fromPage;
  final int toPage;
  final int pages;
  final DateTime startDate;
  final DateTime finishedAt;
  final int days;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'from': fromPage,
        'to': toPage,
        'pages': pages,
        'start': startDate.toIso8601String(),
        'finished': finishedAt.toIso8601String(),
        'days': days,
      };

  static KhatmaFinished? fromJson(Map<String, dynamic> m) {
    try {
      return KhatmaFinished(
        fromPage: m['from'] as int,
        toPage: m['to'] as int,
        pages: m['pages'] as int,
        startDate: dateOnly(DateTime.parse(m['start'] as String)),
        finishedAt: DateTime.parse(m['finished'] as String),
        days: m['days'] as int,
      );
    } catch (_) {
      return null;
    }
  }
}

class Khatma extends ChangeNotifier {
  Khatma._();
  static final Khatma instance = Khatma._();
  static const String _key = 'khatma';

  /// The clock, so tests can move the date. Production uses the wall clock.
  DateTime Function() clock = DateTime.now;


  KhatmaPlan? plan;
  final Map<String, KhatmaDay> days = <String, KhatmaDay>{};
  List<KhatmaFinished> history = const [];
  bool _loaded = false;

  /// Today, at midnight.
  DateTime get today => dateOnly(clock());

  /// Drop what is held in memory and read the store again, so a test can prove
  /// what survives a process boundary inside one process. The store is not
  /// touched: to the app this is indistinguishable from a fresh launch.
  @visibleForTesting
  void debugForgetInMemory() {
    plan = null;
    days.clear();
    history = const <KhatmaFinished>[];
    _loaded = false;
  }

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final m = (jsonDecode(raw) as Map).cast<String, dynamic>();
        final p = m['plan'];
        if (p is Map) plan = KhatmaPlan.fromJson(p.cast<String, dynamic>());
        final d = m['days'];
        if (d is List) {
          for (final e in d) {
            final day = KhatmaDay.fromJson((e as Map).cast<String, dynamic>());
            if (day != null) days[day.date] = day;
          }
        }
        final h = m['history'];
        if (h is List) {
          final out = <KhatmaFinished>[];
          for (final e in h) {
            final f = KhatmaFinished.fromJson((e as Map).cast<String, dynamic>());
            if (f != null) out.add(f);
          }
          history = out;
        }
      } catch (_) {
        // a corrupt record is dropped rather than crashing the screen
      }
    }
    _loaded = true;
    await _archiveIfFinished();
  }

  bool get hasPlan => plan != null;

  /// Every page number read, on any day. A page counted once stays counted.
  Set<int> get readPageNumbers {
    final out = <int>{};
    for (final day in days.values) {
      out.addAll(day.pages);
    }
    return out;
  }

  int get pagesRead {
    final p = plan;
    if (p == null) return 0;
    int n = readPageNumbers.length;
    for (final day in days.values) {
      n += day.manual;
    }
    return math.min(p.totalPages, n);
  }

  /// The page he is standing on.
  ///
  /// Two facts, and the further of them: the furthest page he has actually
  /// turned, and the plan's first page plus the pages counted. The first is
  /// where he really is, and it does not move backwards when a page is counted
  /// twice or read out of order. The second keeps «تمّ» from the home card
  /// working: a day counted by hand has no page numbers, so only the count can
  /// carry him forward.
  int get nextPage {
    final p = plan;
    if (p == null) return 0;
    final Set<int> read = readPageNumbers;
    final int furthest = read.isEmpty ? p.fromPage - 1 : read.reduce(math.max);
    final int byCount = p.fromPage + pagesRead - 1;
    return (math.max(furthest, byCount) + 1).clamp(p.fromPage, p.toPage);
  }

  int get remainingPages {
    final p = plan;
    if (p == null) return 0;
    return math.max(0, p.totalPages - pagesRead);
  }

  /// Day number of the plan, 1-based. 1 on the first day.
  int get dayNumber {
    final p = plan;
    if (p == null) return 0;
    return today.difference(p.startDate).inDays + 1;
  }

  /// Days still in the plan, counting today. Zero once the target date passed.
  int get daysLeft {
    final p = plan;
    if (p == null) return 0;
    final int left = p.targetDate.difference(today).inDays + 1;
    return math.max(0, left);
  }

  bool get finished => hasPlan && remainingPages == 0;

  /// The target date has passed and pages are still unread.
  bool get overdue => hasPlan && !finished && daysLeft == 0;

  /// How many days have been missed: the plan's elapsed days with nothing read.
  int get missedDays {
    if (!hasPlan) return 0;
    final p = plan!;
    int missed = 0;
    for (int i = 0; i < dayNumber - 1; i++) {
      final String key = dayKey(p.startDate.add(Duration(days: i)));
      final KhatmaDay? d = days[key];
      if (d == null || d.count == 0) missed++;
    }
    return missed;
  }

  /// Pages counted before today, so the day's portion is fixed when the day
  /// starts and does not shrink under his feet as he reads through it.
  int get pagesReadBeforeToday {
    final p = plan;
    if (p == null) return 0;
    final String key = dayKey(today);
    int n = 0;
    for (final day in days.values) {
      if (day.date.compareTo(key) < 0) n += day.count;
    }
    return math.min(p.totalPages, n);
  }

  /// What today asks for: what was left when the day began, spread over the
  /// days that are left. This is the catch-up - a skipped day raises it by
  /// itself - and it stays put while he reads.
  int get todayRequired {
    final p = plan;
    if (p == null || remainingPages == 0) return 0;
    if (daysLeft == 0) return remainingPages; // overdue: all of it is on today
    final int atDayStart = math.max(0, p.totalPages - pagesReadBeforeToday);
    final int share = (atDayStart / daysLeft).ceil();
    return math.min(remainingPages, math.max(1, share));
  }

  int get todayRead {
    final day = days[dayKey(today)];
    return day?.count ?? 0;
  }

  /// What is still on him today. The one number the home card leads with.
  int get todayRemaining => math.max(0, todayRequired - todayRead);

  /// Positive when he is ahead of today's portion, negative when behind.
  int get todayDelta => todayRead - todayRequired;

  /// What the plan expected to be read by the end of yesterday, at the pace it
  /// started with. Compared with [pagesRead] this says whether he is ahead of
  /// the plan or behind it - a different question from whether today's portion
  /// is done, and the one the home card answers.
  int get expectedByEndOfYesterday {
    final p = plan;
    if (p == null) return 0;
    final int pace = perDayFor(p.totalPages, p.days);
    return math.min(p.totalPages, pace * math.max(0, dayNumber - 1));
  }

  int get planDelta => pagesRead - expectedByEndOfYesterday;

  bool get todayDone => todayRequired == 0 || todayRemaining == 0;

  double get progress {
    final p = plan;
    if (p == null || p.totalPages <= 0) return 0;
    return (pagesRead / p.totalPages).clamp(0.0, 1.0);
  }

  /// Pages per day at the start, for the preview before a plan exists.
  static int perDayFor(int totalPages, int days) =>
      days <= 0 ? totalPages : (totalPages / days).ceil();

  /// Days between today and a target date, counting both ends.
  int daysUntil(DateTime target) {
    final int d = dateOnly(target).difference(today).inDays + 1;
    return math.max(1, d);
  }

  Future<void> start({
    required int fromPage,
    required int toPage,
    required int days,
  }) async {
    await _archiveIfFinished();
    plan = KhatmaPlan(
      fromPage: math.min(fromPage, toPage),
      toPage: math.max(fromPage, toPage),
      days: math.max(1, days),
      startDate: today,
      basis: KhatmaPlan.basisPrinted,
    );
    this.days.clear();
    await _save();
  }

  /// Converts a page plan to ajza once, from where he stands.
  ///
  /// The mushaf's own divisions are the authority for where a juz begins and
  /// ends, and the ayah a page opens with says which juz that page is in. The
  /// pages he has read, the days that have passed and both dates are left
  /// exactly as they were: only the naming changes, and the marker is the
  /// plan's own ajza, so this can never run twice on the same plan.
  Future<bool> migrateToAjza({List<Division>? divisions}) async {
    final KhatmaPlan? p = plan;
    if (p == null || p.fromJuz != null) return false;
    final List<Division> juzs = divisions ?? await Content.instance.divisions('juz');
    if (juzs.isEmpty) return false;
    final KhatmaPlan next = migratePlanToAjza(
        p, pagesRead, juzs, (int page) => MushafLayout.instance.ayahsOfPage(page));
    if (next.fromJuz == null) return false;
    plan = next;
    await _save();
    notifyListeners();
    return true;
  }

  /// Repairs a plan saved before the page range came from the printed mushaf.
  ///
  /// The old range was whatever the app could count at the time, and it stayed
  /// frozen in the record, so a man could read the last page of his plan and
  /// still be short of the mushaf. The repair widens the range to the whole
  /// mushaf, keeps every page he has already read, and stretches the days so the
  /// portion he has been reading stays what it was - he is not moved to a
  /// different daily load by a repair he never asked for. The finish date moves
  /// on its own, which is what a longer range means.
  ///
  /// Returns true only when it changed something, and marks the plan
  /// [KhatmaPlan.basisPrinted] so it can never run twice on the same plan.
  Future<bool> migrateToPrintedBasis({int? printedPages}) async {
    final p = plan;
    if (p == null || p.basis == KhatmaPlan.basisPrinted) return false;
    final int total =
        printedPages ?? await Content.instance.printedPageCount();
    if (total <= 0) return false;
    final int perDay = perDayFor(p.totalPages, p.days);
    final int days = math.max(1, (total / math.max(1, perDay)).ceil());
    plan = KhatmaPlan(
      fromPage: 1,
      toPage: total,
      days: days,
      startDate: p.startDate,
      completed: p.completed,
      basis: KhatmaPlan.basisPrinted,
    );
    await _save();
    notifyListeners();
    return true;
  }

  /// Start with a finish date instead of a number of days.
  Future<void> startByDate({
    required int fromPage,
    required int toPage,
    required DateTime target,
  }) =>
      start(fromPage: fromPage, toPage: toPage, days: daysUntil(target));

  /// The reader turned a page. Counted once per page, on the day it was read.
  Future<void> recordPage(int page) async {
    final p = plan;
    if (p == null || finished) return;
    if (page < p.fromPage || page > p.toPage) return;
    if (readPageNumbers.contains(page)) return;
    final key = dayKey(today);
    final day = days[key] ??= KhatmaDay(date: key);
    day.pages.add(page);
    // In memory now, on disk shortly. A page turn used to serialise the whole
    // plan, every day and the whole history to JSON and write it to disk, so
    // the app got heavier the longer he used it - his own words: «ده بيتقل مش
    // بيقل». A turn is a map update; the write happens once he stops turning.
    if (Settings.iqraInWidgetTest) {
      // A harness looks at the disk the moment it calls this, so the write is
      // awaited there instead of scheduled.
      await _save();
      return;
    }
    _scheduleFlush();
  }

  /// How long the khatma waits after the last page before writing itself out.
  /// A crash inside this window loses the page he just turned, and nothing
  /// else: everything before it was written by the previous flush.
  static const Duration flushDelay = Duration(seconds: 2);
  Timer? _flushTimer;
  bool _flushPending = false;

  void _scheduleFlush() {
    // In a test the write is immediate: a debounce timer left pending fails the
    // widget tree's invariant, and a harness wants the disk to agree with
    // memory the moment it looks.
    _flushPending = true;
    _flushTimer?.cancel();
    _flushTimer = Timer(flushDelay, () {
      if (!_flushPending) return;
      _flushPending = false;
      unawaited(_save());
    });
  }

  /// Writes anything still pending at once. Called when the app goes to the
  /// background and by tests that need the disk to agree with memory.
  Future<void> flushNow() async {
    if (!_flushPending) return;
    _flushPending = false;
    _flushTimer?.cancel();
    await _save();
  }

  /// "تمّ" from the home card: whatever was still on him today is counted.
  Future<void> markToday() async {
    if (!hasPlan || finished) return;
    final int left = todayRemaining;
    if (left <= 0) return;
    final key = dayKey(today);
    final day = days[key] ??= KhatmaDay(date: key);
    day.manual += left;
    await _save();
  }

  /// Moves a finished plan into history. Called after every save so a khatma
  /// that completes is never left half-recorded.
  Future<void> _archiveIfFinished() async {
    final p = plan;
    if (p == null || p.completed == null || dayKey(today) == p.completed) return;
    if (remainingPages > 0) return;
    history = <KhatmaFinished>[
      KhatmaFinished(
        fromPage: p.fromPage,
        toPage: p.toPage,
        pages: pagesRead,
        startDate: p.startDate,
        finishedAt: DateTime.parse(p.completed!),
        // Days actually taken: the day the last page was read, not the day the
        // record happened to be tidied into history.
        days: math.max(
            1,
            (DateTime.parse(p.completed!).difference(p.startDate).inDays) + 1),
      ),
      ...history,
    ];
    plan = null;
    days.clear();
  }

  Future<void> clear() async {
    plan = null;
    days.clear();
    await _save();
  }

  /// Moves a khatma that was finished on an earlier day into history. Called on
  /// load and when a new plan starts, so a finished one is never left hanging.
  Future<void> archiveIfComplete() async {
    await _archiveIfFinished();
    if (plan != null && remainingPages == 0 && plan!.completed == null) {
      plan = plan!.withCompleted(dayKey(today));
    }
    notifyListeners();
  }

  Future<void> _save() async {
    if (plan != null && remainingPages == 0 && plan!.completed == null) {
      plan = plan!.withCompleted(dayKey(today));
    }
    await _archiveIfFinished();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(<String, dynamic>{
        'plan': plan?.toJson(),
        'days': days.values.map((d) => d.toJson()).toList(),
        'history': history.map((h) => h.toJson()).toList(),
      }),
    );
    notifyListeners();
  }
}
