// The teacher's own rules: the hint that climbs, the word he clears, the day's
// plan, and the ladder the review follows.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/data/hifz_lesson.dart';

const String _ayah = 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await HifzSittings.instance.clearAll();
  });

  test('the hint climbs one word, then two, then the whole ayah', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    expect(l.hintWords, isEmpty);
    expect(l.revealed, isFalse);

    l.takeHint();
    expect(l.hintWords.length, 1);
    expect(l.hintWords.first, l.words.first);
    expect(l.revealed, isFalse);

    l.takeHint();
    expect(l.hintWords.length, 2);
    expect(l.revealed, isFalse);

    l.takeHint();
    expect(l.revealed, isTrue);
    expect(l.hintWords.length, l.words.length);

    // Every hint is counted, and a fourth tap is not a fourth hint.
    expect(l.hints, 3);
    l.takeHint();
    expect(l.hints, 3);
  });

  test('«ليست غلطة» takes the word out of the repeat and remembers it', () {
    final HifzLesson l = HifzLesson(text: _ayah);
    final int a = l.blanks[0];
    final int b = l.blanks[1];
    l.place(a + 1 == b ? a : a, b); // wrong: a is in his hand at the wrong gap
    l.place(b, a);
    expect(l.weakPositions, containsAll(<int>[a, b]));

    l.clearMiss(a);
    expect(l.weakPositions, isNot(contains(a)));
    expect(l.cleared, contains(a));
    expect(l.clozeBlanks, <int>[b],
        reason: 'the repeat is his own weak words, not the quiz spread');
  });

  test('the day is three tracks: new, recent, rotation', () async {
    final DateTime today = DateTime(2027, 1, 1);
    // Five ayahs of the range sat, a day apart, all due again today.
    for (int i = 1; i <= 5; i++) {
      await HifzSittings.instance.save(
        67,
        i,
        HifzSitting(
          reviews: 1,
          lastDay: today.subtract(Duration(days: 6 - i)),
          nextDue: today,
        ),
      );
    }
    final HifzDayPlan plan = HifzDayPlan.forRange(
      surah: 67,
      from: 1,
      to: 8,
      sittings: HifzSittings.instance,
      today: today,
    );
    expect(plan.newAyah, 6, reason: 'the first ayah with no record');
    expect(plan.recent, <int>[5, 4, 3], reason: 'the last three, newest first');
    expect(plan.rotation, <int>[2, 1], reason: 'everything else studied');
    expect(plan.due.length, 5);
    expect(plan.items, 6);
    expect(plan.minutes, 6 + 3 * 3 + 2);
  });

  test('a sitting is due on its day, and not before', () {
    final DateTime today = DateTime(2027, 1, 1);
    final HifzSitting s = HifzSitting(nextDue: DateTime(2027, 1, 2));
    expect(s.due(today), isFalse);
    expect(s.due(DateTime(2027, 1, 2)), isTrue);
    expect(s.due(DateTime(2027, 1, 9)), isTrue);
  });

  test('the ladder: tomorrow, then 3, 7, 14 and 30 days', () async {
    final DateTime day = DateTime(2027, 1, 1);
    final List<DateTime?> due = <DateTime?>[];
    for (int i = 0; i < 6; i++) {
      final HifzSitting s = await HifzSittings.instance.finish(
        surah: 67,
        ayah: 1,
        hints: 0,
        missed: const <int>{},
        cleared: const <int>{},
        today: day,
      );
      due.add(s.nextDue);
    }
    expect(due[0], DateTime(2027, 1, 2), reason: 'first review tomorrow');
    expect(due[1], DateTime(2027, 1, 4));
    expect(due[2], DateTime(2027, 1, 8));
    expect(due[3], DateTime(2027, 1, 15));
    expect(due[4], DateTime(2027, 1, 31));
    expect(due[5], DateTime(2027, 1, 31), reason: 'the last rung repeats');
  });

  test('the record keeps the hints and the words across sittings', () async {
    await HifzSittings.instance.finish(
      surah: 67,
      ayah: 1,
      hints: 2,
      missed: <int>{3, 4},
      cleared: const <int>{},
      today: DateTime(2027, 1, 1),
    );
    final HifzSitting after = await HifzSittings.instance.finish(
      surah: 67,
      ayah: 1,
      hints: 1,
      missed: <int>{4, 5},
      cleared: <int>{3},
      today: DateTime(2027, 1, 2),
    );
    expect(after.hints, 3, reason: 'hints add up');
    expect(after.weak, <int>{4, 5}, reason: 'cleared words stay out');
    expect(after.cleared, contains(3));
    expect(after.reviews, 2);
  });
}
