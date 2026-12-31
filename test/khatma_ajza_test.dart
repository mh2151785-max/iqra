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

  test('the ayah after a boundary is the next juz', () {
    expect(juzOfAyah(juzs, 2, 253), 3);
    expect(juzOfAyah(juzs, 3, 93), 3, reason: 'past the last division');
  });
}
