import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/data/page_lines.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('page of 6:12', () async {
    await Content.instance.init();
    await MushafLayout.instance.load();
    // ignore: avoid_print
    await PageLines.instance.load();
    for (final p in [1, 2, 604]) {
      final ls = PageLines.instance.of(p);
      print('PL page=$p lines=${ls?.length}');
    }
    for (final a in [[1, 1], [2, 1], [6, 12], [18, 1], [36, 1], [67, 1], [114, 1]]) {
      final pg = MushafLayout.instance.pageOfAyah(a[0], a[1]);
      final list = await Content.instance.ayahsOfPrintedPage(pg);
      print('A=${a[0]}:${a[1]} PAGE=$pg FIRST=${list.isEmpty ? "-" : "${list.first.surah}:${list.first.ayah}"} LAST=${list.isEmpty ? "-" : "${list.last.surah}:${list.last.ayah}"}');
    }
  });
}
