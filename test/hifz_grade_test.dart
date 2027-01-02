// Grading a typed recitation: one test per rule, then the cases the screen
// turns into colours.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/data/hifz_grade.dart';

const String _mulk =
    'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ';

void main() {
  group('the normalisation rules, one each', () {
    test('the vowels come off', () {
      expect(stripDiacritics('تَبَارَكَ'), 'تبارك');
      expect(stripDiacritics('قَدِيرٌ'), 'قدير');
      // The shadda is a mark, not a letter.
      expect(stripDiacritics('الْمُلْكُ'), 'الملك');
    });

    test('every alef is the alef', () {
      expect(stripDiacritics(unifyAlif('أَحَد')), 'احد');
      expect(stripDiacritics(unifyAlif('إِنَّا')), 'انا');
      expect(stripDiacritics(unifyAlif('آيات')), 'ايات');
      expect(stripDiacritics(unifyAlif('ٱللَّه')), 'الله');
    });

    test('the dagger alif folds to an alef, and is dropped when it is a mark', () {
      expect(foldDaggerAlif('عَلَىٰ'), 'عَلَىا');
      expect(stripDiacritics('عَلَىٰ'), 'على');
    });

    test('taa marbuta and haa are one letter', () {
      expect(unifyTaMarbuta('جَنَّة'), 'جَنَّه');
      expect(unifyTaMarbuta('جنه'), 'جنه');
    });

    test('the waqf marks are not words', () {
      expect(dropWaqfMarks('شَيْءٍۖ'), 'شَيْءٍ');
      expect(dropWaqfMarks('قَدِيرٌۭ'), 'قَدِيرٌ');
    });

    test('normalising is all of them, and it is idempotent', () {
      final String once = normaliseWord('ءَايَٰتِ');
      expect(once, normaliseWord(once));
      expect(once.contains('\u064B'), isFalse);
    });
  });

  group('a correct ayah typed without any diacritics is clean', () {
    test('the whole ayah, plain letters', () {
      final List<String> expected = gradeWords(_mulk);
      final List<String> typed = <String>[
        for (final String w in expected) stripDiacritics(w),
      ];
      final AyahGrade g = gradeAyah(expected: expected, typed: typed);
      expect(g.wrong, 0, reason: 'nothing here is a mistake');
      expect(g.right, expected.length);
      expect(g.percent, 100);
      // Every word is the right word, none of them is the exact spelling.
      expect(g.marks.every((WordMark m) => m.verdict == WordVerdict.same), isTrue);
    });

    test('the whole ayah, exactly as the mushaf has it', () {
      final List<String> expected = gradeWords(_mulk);
      final AyahGrade g = gradeAyah(expected: expected, typed: expected);
      expect(g.marks.every((WordMark m) => m.verdict == WordVerdict.exact), isTrue);
      expect(g.percent, 100);
      expect(g.clean, isTrue);
    });

    test('a keyboard alef instead of an alef with a madda', () {
      final AyahGrade g = gradeAyah(
        expected: gradeWords('آيَاتٌ'),
        typed: <String>['ايات'],
      );
      expect(g.wrong, 0);
      expect(g.marks.single.verdict, WordVerdict.same);
    });

    test('a haa instead of a taa marbuta', () {
      final AyahGrade g = gradeAyah(
        expected: gradeWords('جَنَّةٌ'),
        typed: <String>['جنه'],
      );
      expect(g.wrong, 0);
      expect(g.marks.single.verdict, WordVerdict.same);
    });
  });

  group('the four outcomes', () {
    final List<String> expected = gradeWords('تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ');

    test('exact is green', () {
      final AyahGrade g = gradeAyah(expected: expected, typed: expected);
      expect(g.marks[0].verdict, WordVerdict.exact);
    });

    test('a different spelling is amber, and not a mistake', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>['تبارك', 'الذي', 'بيده', 'الملك'],
      );
      expect(g.marks[0].verdict, WordVerdict.same);
      expect(g.wrong, 0);
      expect(g.clean, isTrue, reason: 'amber is the right word, so it is not a mistake');
    });

    test('a wrong word is red, and its slot is kept', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>['تبارك', 'الذي', 'بيده', 'الملكة'],
      );
      expect(g.marks[3].verdict, WordVerdict.wrong);
      expect(g.missed, <int>[3]);
      expect(g.percent, 75);
    });

    test('a missing word is red and named', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>['تبارك', 'الذي', 'الملك'],
      );
      expect(g.marks[2].verdict, WordVerdict.wrong);
      expect(g.marks[3].verdict, WordVerdict.missing);
      expect(g.missed.length, 2);
    });

    test('a word added past the end is red', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>[...expected, 'زيادة'],
      );
      expect(g.wrong, 1);
      expect(g.marks.last.verdict, WordVerdict.extra);
    });

    test('the right words in the wrong order mark the run that moved', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>['تبارك', 'بيده', 'الذي', 'الملك'],
      );
      expect(g.marks[1].verdict, WordVerdict.moved);
      expect(g.marks[2].verdict, WordVerdict.moved);
      expect(g.wrong, 2);
    });

    test('a helped word is helped, not right, and not clean', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: expected,
        helped: <int>{2},
      );
      expect(g.right, expected.length - 1);
      expect(g.helped, 1);
      expect(g.clean, isFalse);
      // The percentage still counts it: it is in place.
      expect(g.percent, 100);
    });

    test('the three counts are the three parts of the ayah, never more', () {
      final AyahGrade g = gradeAyah(
        expected: expected,
        typed: <String>[expected[0], 'غلط', expected[2], expected[3]],
        helped: <int>{0},
      );
      expect(g.right + g.helped + g.wrong, expected.length);
      expect(g.right, 2);
      expect(g.helped, 1);
      expect(g.wrong, 1);
    });
  });

  group('the look-alike pair', () {
    test('the words two ayahs do not share', () {
      final List<String> a = gradeWords('وَلَا الضَّالِّينَ');
      final List<String> b = gradeWords('غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ');
      expect(differingWords(a, b), <String>['وَلَا', 'الضَّالِّينَ']);
    });

    test('the overlap is the share of the shorter ayah', () {
      expect(ayahOverlap(gradeWords('الْحَمْدُ لِلَّهِ'), gradeWords('الْحَمْدُ لِلَّهِ رَبِّ')), 1.0);
      expect(ayahOverlap(gradeWords('الْحَمْدُ لِلَّهِ'), gradeWords('قُلْ هُوَ')), 0.0);
    });
  });

  group('a word\'s strength', () {
    test('a clean correct adds one, a wrong takes two, a peek takes one', () {
      expect(const WordStrength().after(clean: true, peeked: false, day: '2027-01-01').value, 1);
      expect(const WordStrength(value: 3).after(clean: false, peeked: false, day: '2027-01-01').value, 1);
      expect(const WordStrength(value: 3).after(clean: true, peeked: true, day: '2027-01-01').value, 2);
      expect(const WordStrength(value: 5).after(clean: true, peeked: false, day: '2027-01-01').value, 5);
    });

    test('it leaves the drill after three clean days, not three clean recalls', () {
      WordStrength s = const WordStrength();
      s = s.after(clean: true, peeked: false, day: '2027-01-01');
      s = s.after(clean: true, peeked: false, day: '2027-01-01');
      s = s.after(clean: true, peeked: false, day: '2027-01-01');
      expect(s.outOfDrill, isFalse, reason: 'one day, three recalls');
      s = s.after(clean: true, peeked: false, day: '2027-01-02');
      s = s.after(clean: true, peeked: false, day: '2027-01-03');
      expect(s.outOfDrill, isTrue);
    });

    test('a wrong word puts it back and forgets its clean days', () {
      WordStrength s = const WordStrength(value: 3, cleanDays: <String>{'a', 'b', 'c'});
      s = s.after(clean: false, peeked: false, day: '2027-01-04');
      expect(s.value, 1);
      expect(s.cleanDays, isEmpty);
      expect(s.outOfDrill, isFalse);
    });
  });
}
