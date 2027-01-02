// A probe, not a test: prints what the khatma screen says for a few page ranges,
// so the label rule can be checked against the mushaf's own ayahs.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await MushafLayout.instance.load();
    // ignore: avoid_print
    print('PAGES total=${await Content.instance.printedPageCount()}');
  });

  test('what the label says', () async {
    String d(int n) => Settings.instance.n(n);
    for (final List<int> r in <List<int>>[
      <int>[1, 1],
      <int>[2, 2],
      <int>[2, 22],
      <int>[2, 49],
      <int>[3, 21],
      <int>[3, 49],
      <int>[22, 22],
      <int>[50, 60],
    ]) {
      // ignore: avoid_print
      print('PAGES ${r[0]}..${r[1]} => ${khatmaPortionInWords(r[0], r[1], d)}');
    }
  });
}
