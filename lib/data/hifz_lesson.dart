// One memorisation lesson, as a teacher would give it: the portion named, the
// ayah recited word by word with each word lit as it comes, the text taken away,
// the words put back in order, and what he got wrong repeated.
//
// The logic lives here, away from the screen, so the parts that can be wrong
// without a phone can be tested: which words are lifted out, what the word row
// holds, what counts as a mistake, and what the repeat covers. The screen only
// draws it.
//
// It is offline by design (owner, 1 January): the lesson is paced by a clock and
// the words it lifts out are its own, so nothing here needs a network. A reciter
// can be added on top when the phone happens to be online; the lesson must never
// wait for it.

import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import 'hifz_grade.dart';

/// The three haptic states of the lesson, and the pulses each one is made of.
///
/// The rule, in one sentence each: a light tick on every tap («لمستُ شيئًا»),
/// two quick ticks when a word lands right («أصبت»), one longer pulse when it
/// lands wrong («أخطأت، وأعدها»). Nothing while the text is revealing or the
/// result is drawing: the phone stays silent until it has something to say.
enum LessonTap { touch, right, wrong }

List<int> hapticPatternFor(LessonTap tap) => switch (tap) {
      LessonTap.touch => const <int>[30],
      LessonTap.right => const <int>[20, 20],
      LessonTap.wrong => const <int>[120],
    };

/// The review ladder: the first review is tomorrow, then 3, 7, 14 and 30 days
/// out, and the last rung repeats. One rung per finished sitting, counted from
/// the day it was finished.
const List<int> kReviewLadderDays = <int>[1, 3, 7, 14, 30];

/// One ayah's record across sittings: how many hints he took, the words he got
/// wrong, the ones he has since told us were not mistakes, and where the review
/// stands.
class HifzSitting {
  HifzSitting({
    this.hints = 0,
    Set<int>? weak,
    Set<int>? cleared,
    this.reviews = 0,
    this.lastDay,
    this.nextDue,
    Map<int, WordStrength>? strength,
  })  : weak = weak ?? <int>{},
        cleared = cleared ?? <int>{},
        strength = strength ?? <int, WordStrength>{};

  /// Hints taken across sittings. A hint is a fact about how well the ayah is
  /// held, so it is kept rather than reset.
  int hints;

  /// Word positions he placed wrong at least once.
  final Set<int> weak;

  /// Word positions he has told us were not mistakes. They leave the repeat and
  /// they stop counting against him; they are kept so the mark is remembered.
  final Set<int> cleared;

  /// How many rungs of the ladder are behind him.
  int reviews;

  /// The day of the last finished sitting.
  DateTime? lastDay;

  /// The day it comes back.
  DateTime? nextDue;

  /// Each word's strength, 0 to 5, by its position in the ayah. The ayah is
  /// memorised when every word is at 3 or more, which is a statement about the
  /// words rather than about the sitting: one shaky word is not a learnt ayah.
  final Map<int, WordStrength> strength;

  /// True when every word of [wordCount] words has reached 3.
  bool memorised(int wordCount) {
    if (wordCount == 0) return false;
    for (int i = 0; i < wordCount; i++) {
      if ((strength[i] ?? const WordStrength()).value < 3) return false;
    }
    return true;
  }

  /// The weakest words, which are what the drill asks for first.
  List<int> weakest(int wordCount) {
    final List<int> out = <int>[
      for (int i = 0; i < wordCount; i++)
        if ((strength[i] ?? const WordStrength()).value < 3) i,
    ];
    out.sort((int a, int b) =>
        (strength[a] ?? const WordStrength())
            .value
            .compareTo((strength[b] ?? const WordStrength()).value));
    return out;
  }

  bool due(DateTime today) {
    final DateTime? d = nextDue;
    if (d == null) return true;
    // Due on the day it was set for, not before it.
    return !hifzDay(today).isBefore(d);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'h': hints,
        'w': weak.toList(),
        'c': cleared.toList(),
        'r': reviews,
        'l': lastDay?.toIso8601String(),
        'n': nextDue?.toIso8601String(),
        's': <String, dynamic>{
          for (final MapEntry<int, WordStrength> e in strength.entries)
            '${e.key}': <String, dynamic>{
              'v': e.value.value,
              'd': e.value.cleanDays.toList(),
            },
        },
      };

  factory HifzSitting.fromJson(Map<String, dynamic> j) => HifzSitting(
        hints: (j['h'] as num?)?.toInt() ?? 0,
        weak: <int>{for (final Object? v in (j['w'] as List<Object?>? ?? <Object?>[])) (v as num).toInt()},
        cleared: <int>{for (final Object? v in (j['c'] as List<Object?>? ?? <Object?>[])) (v as num).toInt()},
        reviews: (j['r'] as num?)?.toInt() ?? 0,
        lastDay: j['l'] == null ? null : DateTime.tryParse(j['l'] as String),
        nextDue: j['n'] == null ? null : DateTime.tryParse(j['n'] as String),
        strength: <int, WordStrength>{
          for (final MapEntry<String, dynamic> e
              in ((j['s'] as Map<String, dynamic>?) ?? <String, dynamic>{})
                  .entries)
            int.parse(e.key): WordStrength(
              value: ((e.value as Map<String, dynamic>)['v'] as num?)?.toInt() ?? 0,
              cleanDays: <String>{
                for (final Object? d
                    in (e.value as Map<String, dynamic>)['d'] as List<Object?>? ??
                        <Object?>[])
                  d as String,
              },
            ),
        },
      );
}

/// A day, without the clock: a review due at 11 last night is due today.
DateTime hifzDay(DateTime t) => DateTime(t.year, t.month, t.day);

/// Every ayah's record, keyed by surah and ayah.
///
/// The lesson's own spacing lives here rather than on the hifz range, because a
/// lesson is one ayah: two ayahs of the same range can be at different rungs,
/// and a hint taken on one says nothing about the other.
class HifzSittings {
  HifzSittings._();

  static final HifzSittings instance = HifzSittings._();
  static const String _kKey = 'hifzSittings';

  final Map<String, HifzSitting> _byAyah = <String, HifzSitting>{};

  static String key(int surah, int ayah) => '$surah:$ayah';

  HifzSitting? at(int surah, int ayah) => _byAyah[key(surah, ayah)];

  Iterable<MapEntry<String, HifzSitting>> get entries => _byAyah.entries;

  Future<void> load() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? raw = p.getString(_kKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
      _byAyah
        ..clear()
        ..addAll(<String, HifzSitting>{
          for (final MapEntry<String, dynamic> e in j.entries)
            e.key: HifzSitting.fromJson(e.value as Map<String, dynamic>),
        });
    } catch (_) {
      // A record that cannot be read is not a record: the lesson starts again
      // rather than inventing a history.
    }
  }

  Future<void> save(int surah, int ayah, HifzSitting sitting) async {
    _byAyah[key(surah, ayah)] = sitting;
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString(
      _kKey,
      jsonEncode(<String, dynamic>{
        for (final MapEntry<String, HifzSitting> e in _byAyah.entries)
          e.key: e.value.toJson(),
      }),
    );
  }

  /// What a finished sitting leaves behind: the hints it took, the words it
  /// missed, the ones he cleared, and the next rung of the ladder.
  Future<HifzSitting> finish({
    required int surah,
    required int ayah,
    required int hints,
    required Set<int> missed,
    required Set<int> cleared,
    Map<int, WordStrength>? strength,
    DateTime? today,
  }) async {
    final DateTime now = today ?? DateTime.now();
    final HifzSitting? before = at(surah, ayah);
    final HifzSitting next = HifzSitting(
      hints: (before?.hints ?? 0) + hints,
      weak: <int>{
        for (final int i in before?.weak ?? <int>{})
          if (!cleared.contains(i)) i,
        for (final int i in missed)
          if (!cleared.contains(i)) i,
      },
      cleared: <int>{...?before?.cleared, ...cleared},
      reviews: (before?.reviews ?? 0) + 1,
      lastDay: hifzDay(now),
    );
    final int rung = (next.reviews - 1).clamp(0, kReviewLadderDays.length - 1);
    next.nextDue = hifzDay(now).add(Duration(days: kReviewLadderDays[rung]));
    await save(surah, ayah, next);
    return next;
  }

  Future<void> clearAll() async {
    _byAyah.clear();
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.remove(_kKey);
  }
}

/// How many words the quiz lifts out of an ayah of [wordCount] words.
///
/// One for a short ayah, two for a middle one, three for a long one, and never
/// so many that the ayah stops being the thing being recalled: the whole point
/// is that he remembers the words around the gaps as well as the gaps.
int blankCountFor(int wordCount) {
  if (wordCount <= 4) return 1;
  if (wordCount <= 8) return 2;
  return 3;
}

/// The word positions the quiz lifts out: spread across the ayah, never the
/// first word and never the last, so the ayah keeps both its openings.
///
/// Deterministic on purpose. The same ayah gives the same gaps every time it is
/// studied, which is what makes a second attempt comparable with the first, and
/// what lets a test state the answer instead of guessing it.
List<int> blankPositions(int wordCount) {
  final int n = blankCountFor(wordCount);
  if (wordCount <= 2) return const <int>[];
  final List<int> out = <int>[];
  final int usable = wordCount - 2; // positions 1 .. wordCount-2
  for (int i = 0; i < n; i++) {
    final int at = 1 + ((i + 1) * usable) ~/ (n + 1);
    if (!out.contains(at) && at >= 1 && at <= wordCount - 2) out.add(at);
  }
  return out;
}

/// The ayah's words, as the lesson counts them.
List<String> lessonWords(String text) =>
    text.replaceAll('\n', ' ').split(' ').where((String w) => w.trim().isNotEmpty).toList();

/// One lesson over one ayah.
class HifzLesson {
  HifzLesson({required this.text, this.title = '', this.decoy})
      : words = lessonWords(text),
        blanks = blankPositions(lessonWords(text).length);

  /// The repeat: the same ayah, and only the gaps he got wrong - so the second
  /// pass is about what he missed, not about the ayah again.
  HifzLesson.repeatOf(HifzLesson previous, List<int> positions, {this.decoy})
      : text = previous.text,
        title = previous.title,
        words = previous.words,
        blanks = List<int>.of(positions);

  final String text;
  final String title;
  final List<String> words;
  final List<int> blanks;

  /// One word from a look-alike ayah, offered in the repeat's row beside the
  /// right ones so the row cannot be read off by shape. It belongs to no gap.
  final String? decoy;

  /// Which blank each word went into, by word position. A position that is
  /// absent has not been placed.
  final Map<int, int> placed = <int, int>{};

  /// The words he put in the wrong gap at least once. This is what the repeat
  /// covers, and it is what the result names.
  final Set<int> missed = <int>{};

  /// The ones he has told us were not mistakes. They leave the repeat, and the
  /// mark is kept so the lesson does not ask again.
  final Set<int> cleared = <int>{};

  /// Hints taken in this sitting: one word, then two, then the whole ayah.
  int hints = 0;

  /// 0 nothing revealed, 1 the first word, 2 the first two, 3 the whole ayah.
  int hintLevel = 0;

  /// The hint the button offers next, or null when everything is out.
  String? get nextHint => switch (hintLevel) {
        0 => 'hintOne',
        1 => 'hintTwo',
        2 => 'hintAll',
        _ => null,
      };

  /// The words the current hint has put back, in the ayah's order.
  List<String> get hintWords {
    final int take = switch (hintLevel) {
      0 => 0,
      1 => 1,
      2 => 2,
      _ => words.length,
    };
    return words.take(take).toList();
  }

  bool get revealed => hintLevel >= 3;

  /// One hint: the count goes up whatever the level, because a hint taken is a
  /// fact about the ayah, and the level is what the screen draws.
  void takeHint() {
    if (hintLevel >= 3) return;
    hintLevel++;
    hints++;
  }

  /// «ليست غلطة»: the word stops counting against him.
  void clearMiss(int position) {
    missed.remove(position);
    cleared.add(position);
  }

  /// What the repeat covers: every word he missed and has not cleared.
  List<int> get weakPositions => missed.toList()..sort((int a, int b) => a.compareTo(b));

  /// The gaps the repeat lifts out: his own weak words, and nothing else. The
  /// spread the quiz used belongs to the quiz; the repeat is about what he
  /// actually got wrong.
  List<int> get clozeBlanks => weakPositions;

  bool get needsRepeat => clozeBlanks.isNotEmpty;

  /// How many times he has repeated the ayah along with the pacing.
  int reps = 0;

  /// The word the pacing has lit, or -1 when the pacing is not running.
  int lit = -1;

  bool get isDone => placed.length == blanks.length;

  /// The row under the ayah: the lifted words' positions, in the reverse of
  /// the order they appear, so the row cannot be read off the ayah. Positions,
  /// not words, because an ayah repeats words and two «على» are not the same
  /// gap.
  List<int> get bankPositions => blanks.reversed.toList();

  /// The gaps still empty, in the ayah's own order.
  List<int> get openPositions =>
      blanks.where((int i) => !placed.containsKey(i)).toList();

  /// Puts the word at [wordIndex] into the gap at [slot]. True when that is
  /// where it belongs.
  bool place(int wordIndex, int slot) {
    if (!blanks.contains(slot)) return false;
    // The word he could not put down is the one that counts: dropping «كُلِّ»
    // on the wrong gap says something about «كُلِّ», not about the gap it
    // landed on.
    if (wordIndex != slot) {
      missed.add(wordIndex);
      return false;
    }
    if (placed.containsKey(slot)) return false;
    placed[slot] = wordIndex;
    return true;
  }

  int get correct => placed.length;

  /// Everything he got wrong on the first pass, in the ayah's own order.
  List<String> get missedWords {
    final List<int> at = missed.toList()..sort((int a, int b) => a.compareTo(b));
    return <String>[for (final int i in at) words[i]];
  }

  String get missedText => missedWords.join(' ');

  /// The next lesson: only the gaps he missed. Null when he missed nothing.
  HifzLesson? get weakRepeat =>
      clozeBlanks.isEmpty ? null : HifzLesson.repeatOf(this, clozeBlanks);

  /// How long one word stays lit, in milliseconds. Long enough to say the word
  /// after it, which is the whole purpose: he repeats with it, he is not read to.
  static int get paceMs => 900;

  /// The step the pacing is on, for the counter under the ayah.
  int get litStep => math.min(words.length, lit + 1);

  /// How long one pass of the ayah takes at 1x, in milliseconds.
  int get passMs => words.length * paceMs;

  /// The pause after a pass: as long as the ayah took, plus about a second, so
  /// there is time to say it himself before it starts again.
  int get gapMs => passMs + 1000;
}

/// What one day's sitting holds for a range: the ayah he is on, the lessons
/// that have come round, and the older material in rotation.
///
/// Pure on purpose - a date in, a plan out - so the arithmetic that decides what
/// a day asks of him can be proved without a screen: the first ayah with no
/// record is the new lesson, a sitting whose day has come is due, the last three
/// studied are the recent revision, and everything else studied is the rotation.
class HifzDayPlan {
  const HifzDayPlan({
    required this.surah,
    required this.from,
    required this.to,
    required this.newAyah,
    required this.recent,
    required this.rotation,
    required this.due,
  });

  final int surah;
  final int from;
  final int to;

  /// The first ayah of the range with no sitting yet, or null when the whole
  /// range has been sat.
  final int? newAyah;

  /// The last lessons studied, newest first, at most three.
  final List<int> recent;

  /// Everything else studied, in the order it comes round.
  final List<int> rotation;

  /// The sittings whose day is today or past, newest first.
  final List<int> due;

  int get items =>
      (newAyah == null ? 0 : 1) + recent.length + rotation.length;

  /// A rough length for the whole day, in minutes: the new ayah is the work,
  /// a recent lesson is a pass, and a rotation item is a glance. It is an
  /// estimate and the screen says «نحو» for that reason.
  int get minutes =>
      (newAyah == null ? 0 : 6) + recent.length * 3 + rotation.length;

  bool get isEmpty => newAyah == null && recent.isEmpty && rotation.isEmpty;

  static HifzDayPlan forRange({
    required int surah,
    required int from,
    required int to,
    required HifzSittings sittings,
    required DateTime today,
  }) {
    int? newAyah;
    final List<({int ayah, DateTime day, DateTime? due})> studied =
        <({int ayah, DateTime day, DateTime? due})>[];
    for (int a = from; a <= to; a++) {
      final HifzSitting? s = sittings.at(surah, a);
      if (s == null) {
        newAyah ??= a;
        continue;
      }
      studied.add((
        ayah: a,
        day: s.lastDay ?? hifzDay(today),
        due: s.nextDue,
      ));
    }
    studied.sort((({int ayah, DateTime day, DateTime? due}) x,
            ({int ayah, DateTime day, DateTime? due}) y) =>
        y.day.compareTo(x.day));
    final List<int> recent = <int>[for (final e in studied.take(3)) e.ayah];
    final List<int> rotation = <int>[
      for (final e in studied.skip(3)) e.ayah,
    ];
    final List<int> due = <int>[
      for (final e in studied)
        if (e.due == null || !hifzDay(today).isBefore(e.due!)) e.ayah,
    ];
    return HifzDayPlan(
      surah: surah,
      from: from,
      to: to,
      newAyah: newAyah,
      recent: recent,
      rotation: rotation,
      due: due,
    );
  }
}
