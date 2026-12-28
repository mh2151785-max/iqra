// The log, the progress and the next starting ayah - the data the owner asked
// for on 27 December:
//
//   «لما اخلص حفظ يكون في سجل وفاضل اد ايه واخلص السوره ولما احفظها تفضل
//   قدامي ويتعلم اني حفظتها عشان لما اخش علي الي بعدها»
//
// A held range is on record with its surah, its ayahs and the day it was held;
// the surah says how many of its ayahs are held and how many are left; and the
// next range starts where the held one stopped. No screen is involved here.
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/hifz.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Hifz> _fresh(DateTime now) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final Hifz h = Hifz.instance;
  h.debugForgetInMemory();
  h.clock = () => now;
  await h.init();
  for (final HifzItem i in List<HifzItem>.of(h.items)) {
    await h.remove(i.id);
  }
  return h;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a range is in the log the day it is held, with its date', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    expect(h.log, isEmpty, reason: 'a range still being learnt is not held');

    await h.markMemorised(a.id);
    expect(h.log.length, 1);
    expect(h.log.first.surah, 2);
    expect(h.log.first.fromAyah, 1);
    expect(h.log.first.toAyah, 7);
    expect(h.log.first.memorisedAt, DateTime(2026, 12, 27));
  });

  test('a later review does not move the day it was held', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    h.clock = () => DateTime(2027, 1, 3, 8);
    await h.reviewed(a.id);
    expect(h.log.first.memorisedAt, DateTime(2026, 12, 27));
    expect(h.log.first.lastReviewedAt, DateTime(2027, 1, 3));
  });

  test('the log is newest first and keeps every range', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    h.clock = () => DateTime(2026, 12, 28, 8);
    final HifzItem b =
        await h.add(surah: 2, fromAyah: 8, toAyah: 10, surahAyahCount: 286);
    await h.markMemorised(b.id);
    h.clock = () => DateTime(2026, 12, 29, 8);

    expect(h.log.length, 2);
    expect(h.log.first.fromAyah, 8, reason: 'the newest held range first');
    expect(h.log.last.fromAyah, 1);
    expect(h.logFor(2).length, 2);
    expect(h.logFor(36), isEmpty);
  });

  test('the surah counts the ayahs held and what is left', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    HifzSurahProgress p = h.progressFor(2, 286);
    expect(p.held, 0);
    expect(p.remaining, 286);
    expect(p.started, isFalse);

    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    expect(h.progressFor(2, 286).held, 0,
        reason: 'a range being learnt is not held work yet');

    await h.markMemorised(a.id);
    p = h.progressFor(2, 286);
    expect(p.held, 7);
    expect(p.remaining, 279);
    expect(p.total, 286);
    expect(p.ranges, 1);
    expect(p.started, isTrue);
    expect(p.complete, isFalse);
  });

  test('a slipped range still counts as held work', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    await h.markNeedsReview(a.id);
    expect(h.progressFor(2, 286).held, 7);
    expect(h.log.length, 1);
  });

  test('the next range starts one ayah past the last one held', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    expect(h.nextStartAyah(2, 286), 1, reason: 'nothing held: start at one');

    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    expect(h.nextStartAyah(2, 286), 8);

    // A later range further on: the next start follows the furthest ayah, not
    // the last range added.
    final HifzItem b =
        await h.add(surah: 2, fromAyah: 20, toAyah: 25, surahAyahCount: 286);
    await h.markMemorised(b.id);
    expect(h.nextStartAyah(2, 286), 26);
  });

  test('a finished surah has no next start, and reads complete', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 112, fromAyah: 1, toAyah: 4, surahAyahCount: 4);
    await h.markMemorised(a.id);
    expect(h.nextStartAyah(112, 4), isNull);
    final HifzSurahProgress p = h.progressFor(112, 4);
    expect(p.held, 4);
    expect(p.remaining, 0);
    expect(p.complete, isTrue);
  });

  test('the log survives a fresh launch, dates and all', () async {
    final Hifz h = await _fresh(DateTime(2026, 12, 27, 8));
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);

    h.debugForgetInMemory();
    h.clock = () => DateTime(2026, 12, 30, 8);
    await h.init();

    expect(h.log.length, 1);
    expect(h.log.first.memorisedAt, DateTime(2026, 12, 27));
    expect(h.nextStartAyah(2, 286), 8);
    expect(h.progressFor(2, 286).held, 7);
  });

  test('a record written before the field existed still has its date',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'hifz': '[{"id":"old-1","surah":36,"from":1,"to":12,"state":"memorised",'
          '"added":"2026-12-20T00:00:00.000","reviewed":"2026-12-22T00:00:00.000",'
          '"next":"2026-12-25T00:00:00.000","reviews":1}]',
    });
    final Hifz h = Hifz.instance;
    h.debugForgetInMemory();
    h.clock = () => DateTime(2026, 12, 27, 8);
    await h.init();
    expect(h.log.length, 1);
    expect(h.log.first.memorisedAt, DateTime(2026, 12, 22));
    expect(h.nextStartAyah(36, 83), 13);
  });
}
