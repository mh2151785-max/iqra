// Grading a typed recitation, word by word.
//
// The phone's keyboard cannot produce Uthmani vowels, and the mushaf's own
// spelling is not the spelling anyone types. So the comparison normalises both
// sides first - one rule per function, each one testable on its own - and then
// classifies every word. Without the normalisation the Uthmani script makes
// every second word a false error: the keyboard cannot produce «ءَايَٰت», and a
// naive comparison marks «آيات» wrong.
//
// The four outcomes, in the order they are decided:
//   exact      same letters and vowels            green
//   same       right word, different spelling     amber, not a mistake
//   wrong      a different word, or one missing or added   red
//   moved      the right words in the wrong order  red on the run that moved
import 'dart:math' as math;

/// Diacritics, the dagger alif, the waqf marks and the tatweel: everything a
/// keyboard does not type and a mushaf does.
const String _diacritics =
    '\u064B\u064C\u064D\u064E\u064F\u0650\u0651\u0652\u0653\u0654\u0655'
    '\u0656\u0657\u0658\u0659\u065A\u065B\u065C\u065D\u065E\u065F'
    '\u0670\u06D6\u06D7\u06D8\u06D9\u06DA\u06DB\u06DC\u06DD\u06DE\u06DF'
    '\u06E0\u06E1\u06E2\u06E3\u06E4\u06E5\u06E6\u06E7\u06E8\u06E9\u06EA'
    '\u06EB\u06EC\u06ED\u0640';

/// Rule 1: the vowels and the marks come off. «ءَايَٰت» and «ايات» are the same
/// word to a keyboard.
String stripDiacritics(String word) {
  final StringBuffer out = StringBuffer();
  for (final int rune in word.runes) {
    if (_diacritics.contains(String.fromCharCode(rune))) continue;
    out.writeCharCode(rune);
  }
  return out.toString();
}

/// Rule 2: every alef is the alef. «أ إ آ ٱ» all become «ا», because the
/// keyboard has one alef key and the mushaf has five shapes.
String unifyAlif(String word) => word
    .replaceAll('\u0623', '\u0627')
    .replaceAll('\u0625', '\u0627')
    .replaceAll('\u0622', '\u0627')
    .replaceAll('\u0671', '\u0627')
    .replaceAll('\u0672', '\u0627')
    .replaceAll('\u0673', '\u0627');

/// Rule 3: the dagger alif is an alef. It is written above the line and typed
/// as a plain alef, or not at all; after [stripDiacritics] it is gone, and this
/// keeps the case where a word carries it in the middle of a letter.
String foldDaggerAlif(String word) =>
    word.replaceAll('\u0670', '\u0627');

/// Rule 4: taa marbuta and haa are the same letter at the end of a word, and
/// the keyboard's haa is what most people type.
String unifyTaMarbuta(String word) =>
    word.replaceAll('\u0629', '\u0647');

/// Rule 5: the waqf marks - the small letters and signs that tell a reader
/// where he may stop - are not words.
String dropWaqfMarks(String word) {
  final StringBuffer out = StringBuffer();
  for (final int rune in word.runes) {
    if (rune >= 0x06D6 && rune <= 0x06ED) continue;
    out.writeCharCode(rune);
  }
  return out.toString();
}

/// Everything above, in the order that matters: marks first, then the letters
/// they were attached to.
String normaliseWord(String word) =>
    unifyTaMarbuta(unifyAlif(stripDiacritics(dropWaqfMarks(word))));

/// The ayah's words, as the lesson counts them.
List<String> gradeWords(String text) => text
    .replaceAll('\n', ' ')
    .split(' ')
    .where((String w) => w.trim().isNotEmpty)
    .toList();

enum WordVerdict {
  /// Same letters and same vowels.
  exact,

  /// The right word in a different spelling: right, and not a mistake.
  same,

  /// A different word.
  wrong,

  /// The ayah has a word here and he did not type it.
  missing,

  /// He typed a word the ayah does not have here.
  extra,

  /// The right word, in the wrong place.
  moved,
}

extension WordVerdictAr on WordVerdict {
  bool get isRight => this == WordVerdict.exact || this == WordVerdict.same;
  bool get isMistake =>
      this == WordVerdict.wrong ||
      this == WordVerdict.missing ||
      this == WordVerdict.extra ||
      this == WordVerdict.moved;
}

/// One word's outcome.
class WordMark {
  const WordMark({
    required this.index,
    required this.expected,
    required this.typed,
    required this.verdict,
  });

  final int index;
  final String expected;
  final String typed;
  final WordVerdict verdict;

  bool get isRight => verdict.isRight;
}

/// The whole ayah's outcome: the words, the counts and the percentage.
class AyahGrade {
  const AyahGrade({
    required this.marks,
    required this.right,
    required this.helped,
    required this.wrong,
    required this.total,
  });

  final List<WordMark> marks;

  /// Words he produced himself and got right, exactly or after normalising.
  /// A word that only came out because he was helped is not one of these: the
  /// three counts are the three parts of the ayah and a word is never in two
  /// of them. The chip row used to add right + helped + wrong and get more
  /// words than the ayah has.
  final int right;

  /// Words that only came out because he was given them: a hint, a peek, or
  /// the opening the test hands him.
  final int helped;

  /// Words that are wrong, missing, extra or out of place.
  final int wrong;

  final int total;

  /// Words that ended up in the right place, as a percentage of the ayah's
  /// words. It counts the helped ones, because they are in place too - what the
  /// percentage answers is «how much of this ayah did I have», and the split
  /// between his own words and the ones he was given is the chips' job.
  int get percent =>
      total == 0 ? 100 : (((right + helped) / total) * 100).round();

  bool get clean => wrong == 0 && helped == 0;

  /// The positions he has to repair.
  List<int> get missed => <int>[
        for (final WordMark m in marks)
          if (m.verdict.isMistake) m.index,
      ];
}

/// Grades what he typed against the ayah.
///
/// [helped] holds the positions a hint or a peek put on the screen: they count
/// as matched but they are not clean, and the result says so.
AyahGrade gradeAyah({
  required List<String> expected,
  required List<String> typed,
  Set<int> helped = const <int>{},
}) {
  final List<String> want = <String>[
    for (final String w in expected) normaliseWord(w),
  ];
  final List<String> got = <String>[
    for (final String w in typed) normaliseWord(w),
  ];
  final int n = expected.length;
  final List<WordMark> marks = <WordMark>[];
  int right = 0;
  int wrong = 0;
  int helpedCount = 0;

  for (int i = 0; i < n; i++) {
    final String? t = i < typed.length ? typed[i] : null;
    final String? g = i < got.length ? got[i] : null;
    WordVerdict verdict;
    if (t == null) {
      verdict = WordVerdict.missing;
    } else if (t == expected[i]) {
      verdict = WordVerdict.exact;
    } else if (g == want[i]) {
      verdict = WordVerdict.same;
    } else if (got.contains(want[i])) {
      // The right word is in the line, but not here: order is what a typed
      // recall tests, so the run that moved is marked.
      verdict = WordVerdict.moved;
    } else {
      verdict = WordVerdict.wrong;
    }
    marks.add(WordMark(
      index: i,
      expected: expected[i],
      typed: t ?? '',
      verdict: verdict,
    ));
    if (verdict.isRight) {
      if (helped.contains(i)) {
        helpedCount++;
      } else {
        right++;
      }
    } else {
      wrong++;
    }
  }
  // Anything he typed past the end of the ayah is extra, and it is a mistake:
  // it means he is reciting something that is not there.
  for (int i = n; i < typed.length; i++) {
    marks.add(WordMark(
      index: i,
      expected: '',
      typed: typed[i],
      verdict: WordVerdict.extra,
    ));
    wrong++;
  }

  return AyahGrade(
    marks: marks,
    right: right,
    helped: helpedCount,
    wrong: wrong,
    total: n,
  );
}

/// The words two ayahs do not share, in the first one's order. Used to show a
/// word beside the look-alike ayah it is confused with.
List<String> differingWords(List<String> a, List<String> b) {
  final Set<String> inB = <String>{for (final String w in b) normaliseWord(w)};
  return <String>[
    for (final String w in a)
      if (!inB.contains(normaliseWord(w))) w,
  ];
}

/// How much of one ayah is shared with another, 0 to 1: the share of the
/// shorter ayah's words that appear in the longer one.
double ayahOverlap(List<String> a, List<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final Set<String> wa = <String>{for (final String w in a) normaliseWord(w)};
  final Set<String> wb = <String>{for (final String w in b) normaliseWord(w)};
  final int shared = wa.intersection(wb).length;
  return shared / math.min(wa.length, wb.length);
}

/// One word's strength, 0 to 5, and how many separate days it came out clean.
///
/// A clean correct adds one, a wrong or missing word takes two, a peek takes
/// one. A word leaves the drill queue after three clean recalls on three
/// separate days; an ayah is memorised when every word is at three or more.
class WordStrength {
  const WordStrength({this.value = 0, this.cleanDays = const <String>{}});

  final int value;
  final Set<String> cleanDays;

  bool get outOfDrill => value >= 3 && cleanDays.length >= 3;
  bool get memorised => value >= 3;

  WordStrength after({
    required bool clean,
    required bool peeked,
    required String day,
  }) {
    int next = value;
    final Set<String> days = <String>{...cleanDays};
    if (peeked) {
      next = math.max(0, next - 1);
    } else if (clean) {
      next = math.min(5, next + 1);
      days.add(day);
    } else {
      next = math.max(0, next - 2);
      days.clear();
    }
    return WordStrength(value: next, cleanDays: days);
  }
}
