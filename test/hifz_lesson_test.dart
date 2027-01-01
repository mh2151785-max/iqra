// The lesson's own rules, away from the screen: which words are lifted out,
// what the word row holds, what counts as a mistake, what the repeat covers,
// and what each haptic state is made of.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/data/hifz.dart';
import 'package:iqra/data/hifz_lesson.dart';

const String _ayah =
    'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the words are the ayah\'s own, in order', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    expect(l.words.length, 9);
    expect(l.words.first, 'تَبَارَكَ');
    expect(l.words.last, 'قَدِيرٌ');
    expect(l.words.join(' '), _ayah);
  });

  test('the gaps never take the first or the last word', () {
    for (int n = 3; n <= 20; n++) {
      final List<int> at = blankPositions(n);
      expect(at.contains(0), isFalse, reason: 'the opening word stays');
      expect(at.contains(n - 1), isFalse, reason: 'the closing word stays');
      expect(at.length, blankCountFor(n));
      expect(at.toSet().length, at.length, reason: 'no gap twice');
      for (final int i in at) {
        expect(i, greaterThan(0));
        expect(i, lessThan(n - 1));
      }
    }
    // An ayah too short to take a word out of takes nothing out.
    expect(blankPositions(2), isEmpty);
  });

  test('the row is the lifted words, in the reverse of their order', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    final List<int> bank = l.bankPositions;
    expect(bank.length, l.blanks.length);
    expect(bank.first, l.blanks.last);
    expect(bank.last, l.blanks.first);
  });

  test('a word placed in its own gap is right, anywhere else is a miss', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    final int slot = l.blanks.first;
    final int other = l.blanks.last;

    expect(l.place(other, slot), isFalse, reason: 'the wrong word in the gap');
    // The word he could not put down is the one that counts, and the gap it
    // landed on is still open: it has not been recalled yet.
    expect(l.missed, contains(other));
    expect(l.correct, 0);
    expect(l.openPositions, contains(slot));

    expect(l.place(slot, slot), isTrue, reason: 'the right word in its gap');
    expect(l.correct, 1);
    expect(l.placed[slot], slot);
    expect(l.openPositions, isNot(contains(slot)));
    // The gap is taken: a second word cannot land in it, and trying is still
    // a miss for the word that was in his hand.
    expect(l.place(other, slot), isFalse);
    expect(l.missed, contains(other));
  });

  test('the repeat covers exactly what he missed', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    final int first = l.blanks[0];
    final int second = l.blanks[1];
    l.place(first, first); // right
    l.place(second, first); // wrong word, wrong gap: misses `second`
    final HifzLesson? weak = l.weakRepeat;
    expect(weak, isNotNull);
    expect(weak!.blanks, contains(second));
    expect(weak.blanks, isNot(contains(first)));
    expect(weak.words, l.words, reason: 'the same ayah, fewer gaps');
    expect(weak.correct, 0, reason: 'the repeat starts clean');
  });

  test('nothing missed, nothing to repeat', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    for (final int i in l.blanks) {
      l.place(i, i);
    }
    expect(l.isDone, isTrue);
    expect(l.weakRepeat, isNull);
    expect(l.missedText, isEmpty);
  });

  test('what he missed is named in the ayah\'s own order', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    final int last = l.blanks.last;
    final int first = l.blanks.first;
    l.place(last, first); // wrong: misses `first`
    l.place(first, last); // wrong: misses `last`
    expect(l.missedText, '${l.words[first]} ${l.words[last]}');
  });

  test('the three haptic states, and the pulses they are made of', () {
    expect(hapticPatternFor(LessonTap.touch), <int>[30]);
    expect(hapticPatternFor(LessonTap.right), <int>[20, 20],
        reason: 'two quick ticks mean «أصبت»');
    expect(hapticPatternFor(LessonTap.wrong), <int>[120],
        reason: 'one longer pulse means «أخطأت»');
    // A right answer must be felt as different from a wrong one, or the three
    // states are really one.
    expect(hapticPatternFor(LessonTap.right),
        isNot(hapticPatternFor(LessonTap.wrong)));
  });

  test('the lesson writes through the spacing that is already there', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Hifz.instance.init();
    Hifz.instance.clock = () => DateTime(2027, 1, 1, 8);
    await Hifz.instance.add(
      surah: 67,
      fromAyah: 1,
      toAyah: 1,
      surahAyahCount: 30,
      state: HifzState.learning,
    );
    final HifzItem item = Hifz.instance.items.first;
    expect(item.state, HifzState.learning);

    // What a finished lesson does: a range still being learnt becomes held.
    await Hifz.instance.markMemorised(item.id);
    expect(Hifz.instance.items.first.state, HifzState.memorised);
    expect(Hifz.instance.items.first.nextReviewAt, isNotNull);

    // What an unfinished one does: back to tomorrow, spacing restarted.
    await Hifz.instance.markNeedsReview(item.id);
    expect(Hifz.instance.items.first.state, HifzState.needsReview);
  });
}
