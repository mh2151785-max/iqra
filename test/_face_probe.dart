// Which face can hold the video's line 3 in the page's width, and at what size.
// The frame of page 129 ends its third line at «قُلْ سِيرُوا۟»: those words, at
// the page's 494.6 dp of text width, are the measure of the face. Both faces the
// APK carries are measured against it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const double kWidth = 540 * (1 - 2 * 0.042);
const double kRef = 100;

const String kLine3 =
    'سَخِرُوا۟ مِنْهُم مَّا كَانُوا۟ بِهِۦ يَسْتَهْزِءُونَ قُلْ سِيرُوا۟';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final String family in <String>['UthmanicHafs', 'IqraNaskh']) {
      final String file = family == 'UthmanicHafs'
          ? 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf'
          : 'packages/iqra_theme/fonts/IqraNaskh-Regular.ttf';
      final FontLoader loader = FontLoader(family)
        ..addFont(Future<ByteData>.value(await rootBundle.load(file)));
      await loader.load();
    }
  });

  test('the face that holds the video line', () {
    for (final String family in <String>['UthmanicHafs', 'IqraNaskh']) {
      for (final bool withMarkers in <bool>[false, true]) {
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: withMarkers ? '$kLine3 ١٠' : kLine3,
            style: TextStyle(fontFamily: family, fontSize: kRef, height: 1.5),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        final double w = tp.width;
        tp.dispose();
        // ignore: avoid_print
        print('FACE=$family markers=$withMarkers w100=${w.toStringAsFixed(0)} '
            'fits_at=${(kRef * kWidth / w).toStringAsFixed(2)}');
      }
    }
  });
}
