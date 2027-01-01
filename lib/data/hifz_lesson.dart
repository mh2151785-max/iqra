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

import 'dart:math' as math;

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
  HifzLesson({required this.text, this.title = ''})
      : words = lessonWords(text),
        blanks = blankPositions(lessonWords(text).length);

  /// A lesson that only repeats the words he missed: the same ayah, the same
  /// positions, minus the ones he placed right.
  HifzLesson.weakOnly(HifzLesson previous, Set<int> missed)
      : text = previous.text,
        title = previous.title,
        words = previous.words,
        blanks = previous.blanks.where(missed.contains).toList();

  final String text;
  final String title;
  final List<String> words;
  final List<int> blanks;

  /// Which blank each word went into, by word position. A position that is
  /// absent has not been placed.
  final Map<int, int> placed = <int, int>{};

  /// The words he put in the wrong gap at least once. This is what the repeat
  /// covers, and it is what the result names.
  final Set<int> missed = <int>{};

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
    if (placed.containsKey(slot)) return false;
    if (wordIndex != slot) {
      missed.add(slot);
      return false;
    }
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
  HifzLesson? get weakRepeat {
    final Set<int> wrong = <int>{
      for (final int i in blanks)
        if (!placed.containsKey(i) || missed.contains(i)) i,
    };
    if (wrong.isEmpty) return null;
    return HifzLesson.weakOnly(this, wrong);
  }

  /// How long one word stays lit, in milliseconds. Long enough to say the word
  /// after it, which is the whole purpose: he repeats with it, he is not read to.
  static int get paceMs => 900;

  /// The step the pacing is on, for the counter under the ayah.
  int get litStep => math.min(words.length, lit + 1);
}
