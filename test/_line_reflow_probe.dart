// Item 20: lines that are wider than the printed column are two printed lines
// merged into one. Split each of them at the nearest waqf mark (or the nearest
// word boundary) and report what the book's widest line becomes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

const String kWaqf = 'ۣۖۗۘۙۚۛۜ۟۠ۡۢۤۥۦۧۨ۩';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('split the over-long lines', () async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    final String raw =
        await rootBundle.loadString('assets/params/iqra-page-lines.json');
    final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;

    const double ref = 20;
    final TextStyle style =
        TextStyle(fontFamily: IqraFonts.mushaf, fontSize: ref, height: 1.9);
    final StrutStyle strut = StrutStyle(
        fontFamily: IqraFonts.mushaf,
        fontSize: ref,
        height: 1.9,
        forceStrutHeight: true);

    double w(String text) {
      final TextPainter tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
        strutStyle: strut,
      )..layout();
      final double out = tp.width;
      tp.dispose();
      return out;
    }

    // Flatten a line to tokens: (word, ref, isMarker). A marker segment is its
    // own token.
    List<List<Object>> tokens(List<dynamic> line) {
      final List<List<Object>> out = <List<Object>>[];
      for (final dynamic seg in line) {
        final List<dynamic> s = seg as List<dynamic>;
        final String r = s[0] as String;
        if ((s[2] as int) == 1) {
          out.add(<Object>[r, '﴿${r.split(':').last}﴾', true]);
          continue;
        }
        final String t = s[1] as String;
        if (t.trim().isEmpty) continue;
        for (final String word in t.split(' ')) {
          if (word.trim().isEmpty) continue;
          out.add(<Object>[r, word, false]);
        }
      }
      return out;
    }

    String joinTokens(List<List<Object>> t) =>
        t.map((List<Object> x) => x[1] as String).join(' ');

    // Split one over-long line into k parts at the best word boundary: a waqf
    // mark first, an ayah end second, plain words last.
    List<List<List<Object>>> split(List<List<Object>> t, double limit) {
      final List<List<List<Object>>> parts = <List<List<Object>>>[];
      List<List<Object>> rest = t;
      while (w(joinTokens(rest)) > limit && rest.length > 1) {
        final int k = (w(joinTokens(rest)) / limit).ceil();
        final double want = w(joinTokens(rest)) / k;
        int best = -1;
        double bestScore = 1e9;
        double run = 0;
        for (int i = 0; i < rest.length - 1; i++) {
          run = w(joinTokens(rest.sublist(0, i + 1)));
          final String word = rest[i][1] as String;
          final bool waqf = word.split('').any(kWaqf.contains);
          final double score = (run - want).abs() - (waqf ? 40 : 0);
          if (score < bestScore) {
            bestScore = score;
            best = i;
          }
        }
        if (best < 0) break;
        parts.add(rest.sublist(0, best + 1));
        rest = rest.sublist(best + 1);
      }
      parts.add(rest);
      return parts;
    }

    final List<double> widths = <double>[];
    final Map<String, List<double>> perLine = <String, List<double>>{};
    for (final MapEntry<String, dynamic> page in data.entries) {
      for (final dynamic line in page.value as List<dynamic>) {
        final double x = w(joinTokens(tokens(line as List<dynamic>)));
        if (x <= 0) continue;
        widths.add(x);
        perLine.putIfAbsent(page.key, () => <double>[]).add(x);
      }
    }
    widths.sort();
    final double median = widths[widths.length ~/ 2];
    final double limit = median * 1.1;
    // ignore: avoid_print
    print('MEDIAN=${median.toStringAsFixed(1)} LIMIT=${limit.toStringAsFixed(1)} '
        '(${(limit / ref).toStringAsFixed(2)}em) LINES=${widths.length}');

    double target = 0;
    double newMax2 = 0;
    int linesOver = 0;
    for (final MapEntry<String, dynamic> page in data.entries) {
      final List<List<List<Object>>> pageLines = <List<List<Object>>>[];
      for (final dynamic line in page.value as List<dynamic>) {
        pageLines.add(tokens(line as List<dynamic>));
      }
      final int n = pageLines.length;
      final double total = pageLines
          .map((List<List<Object>> t) => w(joinTokens(t)))
          .fold<double>(0, (double a, double b) => a + b);
      final double t0 = total / n;
      if (t0 > target) target = t0;
      final List<List<Object>> all = <List<Object>>[];
      for (final List<List<Object>> l in pageLines) {
        all.addAll(l);
      }
      int i = 0;
      while (i < all.length) {
        int j = i;
        while (j < all.length) {
          if (w(joinTokens(all.sublist(i, j + 1))) > t0 * 1.06 && j > i) break;
          j++;
        }
        if (j == i) j = i + 1;
        int k = j;
        for (int m = j - 1; m > i; m--) {
          if ((all[m][1] as String).split('').any(kWaqf.contains) &&
              w(joinTokens(all.sublist(i, m + 1))) > t0 * 0.7) {
            k = m + 1;
            break;
          }
        }
        final double x = w(joinTokens(all.sublist(i, k)));
        if (x > newMax2) newMax2 = x;
        if (x > t0 * 1.06) linesOver++;
        i = k;
      }
    }
    // ignore: avoid_print
    print('REFLOW target=${target.toStringAsFixed(1)}px (${(target / ref).toStringAsFixed(2)}em) '
        'max=${newMax2.toStringAsFixed(1)}px (${(newMax2 / ref).toStringAsFixed(2)}em) '
        'linesOver=$linesOver face=${(357 / (newMax2 / ref)).toStringAsFixed(2)}dp '
        'block=${(15 * 2.58 * 357 / (newMax2 / ref)).toStringAsFixed(0)}dp');

    File('/tmp/line-fix.txt').writeAsStringSync('reflow\n');
  });
}
