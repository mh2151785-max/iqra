import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';

void main() {
  test('gap', () {
    final int n = homeAyahRefs.length;
    for (final slot in MessageSlot.values) {
      final Map<int, List<int>> byIndex = <int, List<int>>{};
      for (int d = 0; d < 365; d++) {
        final i = pickIndex(20650 + d, slot, n);
        byIndex.putIfAbsent(i, () => <int>[]).add(d);
      }
      int worst = 9999; int count = 0;
      byIndex.forEach((k, v) {
        if (v.length > count) { count = v.length; worstIdx = k; }
        for (int i = 1; i < v.length; i++) {
          final g = v[i] - v[i - 1];
          if (g < worst) worst = g;
        }
      });
      print('GAP ${slot.name} distinct=${byIndex.length} worstCount=$count worstGap=$worst');
    }
    // Across windows: the same verse in any two different windows.
    int crossWorst = 9999;
    for (final a in MessageSlot.values) {
      for (final b in MessageSlot.values) {
        if (a == b) continue;
        final Map<int, int> last = <int, int>{};
        for (int d = 0; d < 365; d++) {
          final i = pickIndex(20650 + d, b, n);
          final p = last[i];
          if (p != null && d - p < crossWorst) crossWorst = d - p;
          last[i] = d;
        }
        // And the other direction, so a repeat that arrives from the past counts.
        final Map<int, int> lastA = <int, int>{};
        for (int d = 0; d < 365; d++) {
          final i = pickIndex(20650 + d, a, n);
          final p = lastA[i];
          if (p != null && d - p < crossWorst) crossWorst = d - p;
          lastA[i] = d;
        }
      }
    }
    print('GAP crossWindow=$crossWorst set=$n stride=37');
  });
}
