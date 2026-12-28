// The misbaha's line, with and without a dhikr.
//
// The owner saw «0 / 33 ·» on the adhkar screen on 27 December - a line ending
// in a separator that promised a word which was not there. The separator was
// written unconditionally beside a dhikr that can be empty (the person chose
// «بدون ذكر»), so the mark stayed on its own.
//
// Run: flutter test test/tasbih_line_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/core/format.dart';

void main() {
  test('a chosen dhikr follows the count after one separator', () {
    expect(tasbihLine(count: '0 / 33', dhikr: 'سبحان الله'),
        '0 / 33 · سبحان الله');
  });

  test('no dhikr means no separator at all', () {
    expect(tasbihLine(count: '0 / 33', dhikr: ''), '0 / 33');
    expect(tasbihLine(count: '0 / 33', dhikr: '   '), '0 / 33');
    expect(tasbihLine(count: '0 / 33', dhikr: null), '0 / 33');
    // The defect itself, named: the line must not end in the mark.
    expect(tasbihLine(count: '0 / 33', dhikr: '').endsWith('·'), isFalse);
  });

  test('the no-target line keeps the same rule', () {
    expect(
      tasbihLine(count: '0 · بدون هدف', dhikr: ''),
      '0 · بدون هدف',
    );
    expect(
      tasbihLine(count: '0 · بدون هدف', dhikr: 'سبحان الله'),
      '0 · بدون هدف · سبحان الله',
    );
  });
}
