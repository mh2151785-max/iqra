// The printed mushaf page's own line division.
//
// Every page of the Madinah mushaf is fifteen lines, and which words sit on
// which line is the print's, not a wrap's: the page's lines are justified with
// kashida, so a line can be shorter than the width and still be the whole line.
// Wrapping our text at any size therefore lands on different words than the
// page does - measured on page 129: the longest printed line needs a glyph of
// 26.6 px or less to fit, while no line could take one more word until 30.5 px,
// so no size puts the wrap on the print's breaks.
//
// This is the data that lets the page draw its own lines instead. One entry per
// page, fifteen entries per page, each line a list of segments: the ayah the
// words belong to, the words, and whether the segment is the ayah's end mark
// (the medallion, drawn by the face).
import 'dart:convert';

import 'package:flutter/services.dart';

/// One run of words on a printed line, belonging to one ayah - or that ayah's
/// end mark, which the print draws as the medallion.
class PrintSegment {
  const PrintSegment(this.surah, this.ayah, this.text, {this.isEnd = false});
  final int surah;
  final int ayah;
  final String text;
  final bool isEnd;
}

/// The print's lines, by page number, loaded once.
class PageLines {
  PageLines._();
  static final PageLines instance = PageLines._();

  Map<int, List<List<PrintSegment>>>? _pages;

  bool get ready => _pages != null;

  Future<void> load() async {
    if (_pages != null) return;
    final String raw =
        await rootBundle.loadString('assets/params/iqra-page-lines.json');
    final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;
    final Map<int, List<List<PrintSegment>>> pages =
        <int, List<List<PrintSegment>>>{};
    data.forEach((String k, dynamic v) {
      final int page = int.parse(k);
      pages[page] = (v as List<dynamic>).map((dynamic line) {
        return (line as List<dynamic>).map((dynamic seg) {
          final List<dynamic> s = seg as List<dynamic>;
          final List<String> key = (s[0] as String).split(':');
          return PrintSegment(
            int.parse(key[0]),
            int.parse(key[1]),
            s[1] as String,
            isEnd: (s[2] as int) == 1,
          );
        }).toList();
      }).toList();
    });
    _pages = pages;
  }

  /// The page's fifteen lines, or null when the print's division is missing.
  List<List<PrintSegment>>? of(int page) => _pages?[page];
}
