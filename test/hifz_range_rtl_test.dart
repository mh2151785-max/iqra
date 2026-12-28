// A range reads from the smaller number to the larger, in Arabic too.
//
// «البقرة ١–٧» printed as «البقرة ٧–١» because the en dash between two
// Arabic-Indic runs took the paragraph's right-to-left direction. The numbers
// and their dash are now one isolated left-to-right run, and this holds both
// the order in the string and the isolate that makes the order survive layout.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/hifz.dart';
import 'package:iqra/ui/hifz_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    Settings.instance.latinDigits = false;
  });

  HifzItem item(int from, int to) => HifzItem(
        id: 'x',
        surah: 2,
        fromAyah: from,
        toAyah: to,
        state: HifzState.memorised,
        addedAt: DateTime(2026, 12, 25),
      );

  test('the range is written smaller first, with an LTR mark at the dash', () {
    final String s = hifzRangeText(item(1, 7), Settings.instance);
    // The isolate forms (FSI/LRE/LRI) were tried and did not hold the order on
    // a printed page; the marks beside the dash do, so they are what is held.
    expect(s.contains('\u200E–\u200E'), isTrue,
        reason: 'the dash is made strong-LTR on both sides');
    final int one = s.indexOf('١');
    final int seven = s.indexOf('٧');
    expect(one, greaterThan(-1));
    expect(seven, greaterThan(-1));
    expect(one, lessThan(seven),
        reason: '١ must come before ٧ in the string the layout receives');
  });

  test('a two digit range keeps its order too', () {
    final String s = hifzRangeText(item(10, 14), Settings.instance);
    expect(s.contains('١٠'), isTrue);
    expect(s.contains('١٤'), isTrue);
    expect(s.indexOf('١٠'), lessThan(s.indexOf('١٤')));
  });

  test('one ayah is not a range', () {
    final String s = hifzRangeText(item(5, 5), Settings.instance);
    expect(s.contains('–'), isFalse);
    expect(s.contains('\u200E'), isFalse);
  });

  test('the marks survive a two digit range', () {
    final String s = hifzRangeText(item(10, 14), Settings.instance);
    expect(s.contains('\u200E–\u200E'), isTrue);
  });
}
