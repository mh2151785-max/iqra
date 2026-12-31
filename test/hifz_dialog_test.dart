// «نطاق حفظ جديد» measured, not looked at.
//
// His words on 31 December: «محتاج يكبر ويبقى منسق شويه» - the surah box read as
// a wide empty strip, the two ayah fields and the summary were squeezed into a
// narrow column, and the whole thing sat narrow on a large screen. The dialog is
// wider now, every field is on its own line, and the buttons stack when the text
// is large. These cases hold that at a 360 dp phone and at a large one, at the
// default text scale and at four larger ones.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/hifz_page.dart';

const List<Surah> _surahs = <Surah>[
  Surah(1, 'الفاتحة', 7, 'Meccan', 1),
  Surah(2, 'البقرة', 286, 'Medinan', 1),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<void> open(WidgetTester tester, Size screen, double scale) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: screen, textScaler: TextScaler.linear(scale)),
        child: const Scaffold(
          body: Center(child: HifzEditorDialog(surahs: _surahs)),
        ),
      ),
    ));
    await tester.pump();
  }

  const List<Size> screens = <Size>[
    Size(360, 780), // the narrow phone the dialog has to fit
    Size(412, 915), // his own class of screen
    Size(800, 1280), // a tablet: where it sat narrowest of all
  ];
  const List<double> scales = <double>[1.0, 1.3, 1.6, 2.0];

  for (final Size screen in screens) {
    for (final double scale in scales) {
      testWidgets('dialog on ${screen.width.toInt()}dp at ${scale}x',
          (WidgetTester tester) async {
        await open(tester, screen, scale);

        // Nothing overflows: a RenderFlex overflow fails a widget test, so
        // reaching this line at all is half the proof.
        final Size dialog =
            tester.getSize(find.byKey(const ValueKey<String>('hifzRangeDialog')));
        final double want =
            (screen.width - 32) < 520 ? screen.width - 32 : 520;
        expect(dialog.width, closeTo(want, 1),
            reason: 'a reading column on a large screen, the screen less its '
                'margin on a phone - and never a narrow strip');

        // The three fields are on three lines, not two in a squeezed row.
        final double ySurah = tester.getTopLeft(find.text('السورة')).dy;
        final double yFrom = tester.getTopLeft(find.text('من الآية')).dy;
        final double yTo = tester.getTopLeft(find.text('إلى الآية')).dy;
        expect(ySurah, lessThan(yFrom));
        expect(yFrom, lessThan(yTo));

        // And the two ayah fields are no longer side by side.
        final Rect from = tester.getRect(find.byType(TextField).first);
        final Rect to = tester.getRect(find.byType(TextField).last);
        expect(from.width, greaterThan(dialog.width * 0.7),
            reason: 'each field takes the dialog, not half of it');
        expect((from.top - to.top).abs(), greaterThan(10),
            reason: 'one above the other');

        // The buttons: side by side at the default scale, stacked when the text
        // is large enough that half a width is half a word.
        final double yAdd = tester.getTopLeft(find.text('أضف')).dy;
        final double yCancel = tester.getTopLeft(find.text('إلغاء')).dy;
        if (scale > 1.4) {
          expect(yAdd, lessThan(yCancel), reason: 'stacked at a large scale');
        } else {
          expect((yAdd - yCancel).abs(), lessThan(2),
              reason: 'on one line at the default scale');
        }
      });
    }
  }
}
