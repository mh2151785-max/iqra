// The size at which the reader's own face reproduces the printed page's line
// breaks exactly. For every printed line of page 129 it measures, with the
// mushaf face itself, the width of the line and the width of the line plus the
// next word. A size where every line fits the page's text width and no line
// could take one more word is a size where the wrap lands on the print's
// breaks; the probe reports that interval.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const double kW = 540;
const double kSide = 0.042;
const double kMarker = 1.95; // marker size as a multiple of the glyph size
const double kRef = 100; // reference size: widths scale from here

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    final FontLoader loader = FontLoader('UthmanicHafs');
    loader.addFont(Future<ByteData>.value(
        await rootBundle.load('packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf')));
    await loader.load();
  });

  test('size interval that reproduces the printed breaks', () {
    final Map<String, dynamic> all =
        jsonDecode(File('/tmp/page_lines.json').readAsStringSync())
            as Map<String, dynamic>;
    final List<List<List<dynamic>>> target =
        (all['129'] as List<dynamic>).cast<List<dynamic>>().map((List<dynamic> l) {
      return l.cast<List<dynamic>>();
    }).toList();
    final double width = kW * (1 - 2 * kSide);
    final TextStyle ref = TextStyle(
      fontFamily: IqraFonts.mushaf,
      fontSize: kRef,
      height: 1.5,
    );

    double measure(String text) {
      final TextPainter tp = TextPainter(
        text: TextSpan(text: text, style: ref),
        textDirection: TextDirection.rtl,
      )..layout();
      final double w = tp.width;
      tp.dispose();
      return w;
    }

    // A printed line as plain text plus one width unit per end marker: the
    // medallion is a glyph of its own, drawn at kMarker x the size, and the
    // face draws the digit at 0.6 em of its own size.
    String lineText(List<List<dynamic>> line) {
      final List<String> parts = <String>[];
      int markers = 0;
      for (final List<dynamic> seg in line) {
        final String t = seg[1] as String;
        if ((seg[2] as int) == 1) {
          markers++;
        } else if (t.isNotEmpty) {
          parts.add(t);
        }
      }
      return '${parts.join(' ')}${' ' * markers}';
    }

    int markersOf(List<List<dynamic>> line) =>
        line.where((List<dynamic> s) => (s[2] as int) == 1).length;

    double sMax = 1e9;
    double sMin = 0;
    final List<String> report = <String>[];
    for (int i = 0; i < target.length; i++) {
      final List<List<dynamic>> line = target[i];
      final double markerW = markersOf(line) * 0.6 * kMarker * kRef;
      final double w = measure(lineText(line)) + markerW;
      // the next word this line must NOT be able to hold
      String nextWord = '';
      if (i + 1 < target.length) {
        for (final List<dynamic> seg in target[i + 1]) {
          final String t = seg[1] as String;
          if (t.isNotEmpty) {
            nextWord = t.split(' ').first;
            break;
          }
        }
      }
      final double wNext = nextWord.isEmpty
          ? 1e9
          : measure('${lineText(line)} $nextWord') + markerW;
      final double fitMax = kRef * width / w;
      final double needMin = wNext >= 1e8 ? 0 : kRef * width / wNext;
      if (fitMax < sMax) sMax = fitMax;
      if (needMin > sMin) sMin = needMin;
      report.add('L${i + 1} w=${w.toStringAsFixed(0)} fit<=${fitMax.toStringAsFixed(1)} '
          'need>${needMin.toStringAsFixed(1)}');
    }
    // ignore: avoid_print
    print('WIDTH=$width');
    for (final String r in report) {
      // ignore: avoid_print
      print(r);
    }
    // ignore: avoid_print
    print('INTERVAL size in (${sMin.toStringAsFixed(2)}, ${sMax.toStringAsFixed(2)}] '
        'share in (${(sMin / kW).toStringAsFixed(4)}, ${(sMax / kW).toStringAsFixed(4)}]');
  });
}
