// The juz an ayah belongs to comes from the mushaf's own divisions, so this
// test pins the boundaries the print gives: the first ayah of a juz belongs to
// it, and the ayah after its last one belongs to the next.
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';

Division _d(int i, int ss, int sa, int es, int ea) => Division(
      kind: 'juz',
      index: i,
      startSurah: ss,
      startAyah: sa,
      endSurah: es,
      endAyah: ea,
      ayahCount: 0,
    );

Ayah _a(int surah, int ayah, int page, [List<Division>? juzs]) => Ayah(
      number: 1,
      surah: surah,
      ayah: ayah,
      text: '',
      page: page,
      juz: juzs == null ? 1 : juzOfAyah(juzs, surah, ayah),
      bismillahText: null,
    );

void main() {
  // The printed mushaf's own boundaries for the first three ajza.
  final List<Division> juzs = <Division>[
    _d(1, 1, 1, 2, 141),
    _d(2, 2, 142, 2, 252),
    _d(3, 2, 253, 3, 92),
  ];

  test('a juz holds its first ayah', () {
    expect(juzOfAyah(juzs, 1, 1), 1);
    expect(juzOfAyah(juzs, 2, 142), 2);
    expect(juzOfAyah(juzs, 2, 253), 3);
  });

  test('a juz holds its last ayah', () {
    expect(juzOfAyah(juzs, 2, 141), 1);
    expect(juzOfAyah(juzs, 2, 252), 2);
    expect(juzOfAyah(juzs, 3, 92), 3);
  });

  test('a page plan migrates from where he stands, and changes nothing else', () {
    // He started at page 1, has read 20 pages, and is standing on page 21 -
    // al-Baqarah 135-141, the last pages of the first juz.
    final KhatmaPlan before = KhatmaPlan(
      fromPage: 1,
      toPage: 604,
      days: 30,
      startDate: DateTime(2026, 12, 1),
      basis: KhatmaPlan.basisPrinted,
    );
    final KhatmaPlan after = migratePlanToAjza(
      before,
      20,
      juzs,
      (int page) => page == 21
          ? <Ayah>[_a(2, 135, 21, juzs)]
          : <Ayah>[_a(3, 200, 604, juzs)],
    );
    // Page 21 is al-Baqarah 135-141, and the first juz ends at al-Baqarah 141:
    // he is standing in the last pages of the first juz, not the second.
    expect(after.fromJuz, 1, reason: 'he stands in the first juz');
    expect(after.fromPage, before.fromPage, reason: 'pages read stay read');
    expect(after.toPage, before.toPage);
    expect(after.days, before.days, reason: 'elapsed days stay elapsed');
    expect(after.startDate, before.startDate, reason: 'the start does not move');
    expect(after.targetDate, before.targetDate, reason: 'the end does not move');
    expect(after.fromJuz, isNotNull);
  });

  test('migrating twice is the same as migrating once', () {
    final KhatmaPlan once = migratePlanToAjza(
      KhatmaPlan(
          fromPage: 1,
          toPage: 604,
          days: 30,
          startDate: DateTime(2026, 12, 1),
          basis: KhatmaPlan.basisPrinted),
      20,
      juzs,
      (int page) => <Ayah>[_a(2, 135, page, juzs)],
    );
    final KhatmaPlan twice = migratePlanToAjza(once, 20, juzs,
        (int page) => <Ayah>[_a(3, 1, page, juzs)]);
    expect(twice.fromJuz, once.fromJuz);
    expect(twice.toJuz, once.toJuz);
  });

  test('the ayah after a boundary is the next juz', () {
    expect(juzOfAyah(juzs, 2, 253), 3);
    expect(juzOfAyah(juzs, 3, 93), 3, reason: 'past the last division');
  });
}
