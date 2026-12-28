// The daily question asks about what he is memorising, and the answer records.
//
// Before 27 December it asked about yesterday's home ayah and wrote a string
// nobody read: «نعم» meant nothing, and the ayah came back to a different verse
// the next day. The owner's ruling: the question is about the range in
// `hifz.dart`, «yes» puts it into the review schedule, «no» sends it back to
// tomorrow until he has it, and with no hifz at all the question stays as it
// was, on the home ayah.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/hifz.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime day = DateTime(2026, 12, 27, 8);

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await Content.instance.init();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await DailyHifz.instance.init();
    final Hifz h = Hifz.instance;
    h.clock = () => day;
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
  });

  test('with no hifz the question falls back to the home ayah', () async {
    final HifzQuestion? q = await DailyHifz.instance.question(day);
    expect(q, isNotNull);
    expect(q!.itemId, isNull, reason: 'nothing to record against');
    final ref = DailyHifz.instance.yesterdayAyah(day);
    expect(q.ref.surah, ref.surah);
    expect(q.ref.ayah, ref.ayah);
  });

  test('a range being learnt is what gets asked about, at its first ayah',
      () async {
    await Hifz.instance
        .add(surah: 2, fromAyah: 4, toAyah: 9, surahAyahCount: 286);
    final HifzQuestion? q = await DailyHifz.instance.question(day);
    expect(q!.itemId, isNotNull);
    expect(q.ref.surah, 2);
    expect(q.ref.ayah, 4, reason: 'the range is asked from its first ayah');
    expect(q.review, isFalse);
  });

  test('an item due for review outranks one still being learnt', () async {
    final Hifz h = Hifz.instance;
    final dueItem =
        await h.add(surah: 36, fromAyah: 1, toAyah: 12, surahAyahCount: 83);
    await h.markMemorised(dueItem.id); // due tomorrow
    h.clock = () => DateTime(2026, 12, 28, 8); // now it is due
    await h.add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);

    final HifzQuestion? q = await DailyHifz.instance.question(DateTime(2026, 12, 28, 8));
    expect(q!.itemId, dueItem.id);
    expect(q.review, isTrue, reason: 'it is held, so this is a review');
    expect(q.ref.surah, 36);
  });

  test('yes on a learning range marks it held and schedules tomorrow', () async {
    final HifzItem item = await Hifz.instance
        .add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);
    await DailyHifz.instance
        .answerFor(HifzAnswer.yes, day, itemId: item.id);
    expect(item.state, HifzState.memorised);
    expect(item.nextReviewAt, DateTime(2026, 12, 28));
    expect(item.reviews, 1);
  });

  test('yes on a due item advances the spacing instead of restarting it',
      () async {
    final HifzItem item = await Hifz.instance
        .add(surah: 36, fromAyah: 1, toAyah: 12, surahAyahCount: 83);
    await Hifz.instance.markMemorised(item.id); // due 28 Dec, reviews 1
    final DateTime next = item.nextReviewAt!;
    await DailyHifz.instance
        .answerFor(HifzAnswer.yes, DateTime(2026, 12, 28, 8), itemId: item.id);
    expect(item.reviews, 2);
    expect(item.nextReviewAt!.isAfter(next), isTrue,
        reason: 'a good review moves the date forward, not back to tomorrow');
  });

  test('no sends the range back to tomorrow, and it keeps coming back',
      () async {
    final HifzItem item = await Hifz.instance
        .add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);
    await DailyHifz.instance.answerFor(HifzAnswer.no, day, itemId: item.id);
    expect(item.state, HifzState.needsReview);
    expect(item.nextReviewAt, DateTime(2026, 12, 28));
    expect(Hifz.instance.due, isEmpty, reason: 'not due again until tomorrow');

    Hifz.instance.clock = () => DateTime(2026, 12, 28, 8);
    expect(Hifz.instance.due.length, 1);
    final HifzQuestion? q =
        await DailyHifz.instance.question(DateTime(2026, 12, 28, 8));
    expect(q!.itemId, item.id, reason: 'it is asked about again the next day');
  });

  test('the answer is still written down, so the day cannot ask twice',
      () async {
    final HifzItem item = await Hifz.instance
        .add(surah: 2, fromAyah: 1, toAyah: 5, surahAyahCount: 286);
    await DailyHifz.instance.answerFor(HifzAnswer.yes, day, itemId: item.id);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('hifzAnswerDay'), '2026-12-27:yes');
  });
}
