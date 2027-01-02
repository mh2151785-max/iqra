import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../data/content.dart';
import 'quran_page.dart'
    show MushafPageLayout, MushafSection, SurahBand, mushafPageLayout, mushafPitchRatio;

/// One page of the reflowed mushaf: a contiguous run of ayahs in mushaf order.
///
/// The page number is no longer the source's page column; it is the position of
/// this range in the computed list. A page never holds two surahs when the
/// paginator runs with [surahStartsPage] on, so a surah always begins at the top
/// of a page.
class MushafPageRange {
  const MushafPageRange({
    required this.index,
    required this.start,
    required this.end,
    required this.fill,
    required this.overflow,
  });

  /// 1-based page number: the position in the computed list.
  final int index;

  /// Inclusive index into the full ayah list.
  final int start;

  /// Exclusive index into the full ayah list.
  final int end;

  /// How much of the page's content box the text uses, 0..1.
  final double fill;

  /// True when even the leading floor could not fit this run: the only way a
  /// single long ayah (Al-Baqarah 282, for one) gets a page of its own.
  final bool overflow;

  int get count => end - start;
}

class MushafPaginationResult {
  const MushafPaginationResult(this.pages, this.ayahs);
  final List<MushafPageRange> pages;
  final List<Ayah> ayahs;

  int get length => pages.length;

  /// The page that holds a given ayah.
  MushafPageRange? pageOf(int surah, int ayah) {
    final int key = surah * 1000 + ayah;
    for (final MushafPageRange p in pages) {
      final Ayah first = ayahs[p.start];
      final Ayah last = ayahs[p.end - 1];
      if (key >= first.surah * 1000 + first.ayah &&
          key <= last.surah * 1000 + last.ayah) {
        return p;
      }
    }
    return null;
  }

  /// The page that holds the ayah at index [i] of [ayahs].
  MushafPageRange? pageOfIndex(int i) {
    for (final MushafPageRange p in pages) {
      if (i >= p.start && i < p.end) return p;
    }
    return null;
  }

  List<Ayah> ayahsOf(MushafPageRange p) => ayahs.sublist(p.start, p.end);
}

/// Lays the whole mushaf out once, at the width and height the page really has,
/// and records where it breaks.
///
/// The rule is the owner's: the text flows from the top of the page and goes on
/// until the page is full, so the break comes from the content. The glyph size
/// stays one value for the whole mushaf; the leading does the work, down to the
/// floor. A run is accepted while it still fits at that floor, and the first run
/// that does not is the page.
///
/// Measuring every candidate run for real would lay the mushaf out hundreds of
/// times over, so a cheap per-ayah line estimate picks the candidate and the
/// real measurement only confirms it, stepping back while it overflows and
/// forward while there is still room.
class MushafPaginator {
  MushafPaginator._();

  static MushafPaginationResult paginate({
    required List<Ayah> ayahs,
    required List<MushafSection> Function(List<Ayah>) sectionsOf,
    required TextStyle base,
    required double width,
    required double height,
    required TextScaler scaler,
    bool surahStartsPage = true,
  }) {
    final double size = base.fontSize ?? 15;
    // The one pitch the whole mushaf is set at, from the face's ink.
    final double floor = size * mushafPitchRatio;

    // Lines each ayah needs on its own: a run of ayahs packs a little tighter
    // than the sum, so this estimate is never short.
    final List<int> linesAlone = <int>[];
    for (final Ayah a in ayahs) {
      final TextPainter tp = TextPainter(
        text: TextSpan(text: a.text, style: base),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        strutStyle: StrutStyle(
          fontFamily: base.fontFamily,
          fontSize: size,
          height: base.height,
          forceStrutHeight: true,
        ),
      )..layout(maxWidth: width - 24);
      linesAlone.add(math.max(1, tp.computeLineMetrics().length));
      tp.dispose();
    }

    MushafPageLayout measure(int from, int to) => mushafPageLayout(
          sections: sectionsOf(ayahs.sublist(from, to)),
          base: base,
          width: width,
          height: height,
          scaler: scaler,
        );

    final List<MushafPageRange> pages = <MushafPageRange>[];
    int i = 0;
    while (i < ayahs.length) {
      final int limit = surahStartsPage ? _surahEnd(ayahs, i) : ayahs.length;
      final bool startsSurah = ayahs[i].ayah == 1;
      final double fixed = startsSurah
          ? SurahBand.extent +
              (ayahs[i].bismillahText != null ? 12 + (size - 1) * (base.height ?? 1.9) : 0)
          : 0;
      // How many lines the free height takes at the leading floor.
      final double free = (height - fixed).clamp(floor, height);
      final int capacity = math.max(1, (free / floor).floor());

      // Estimate the run from per-ayah line counts, then settle the exact
      // maximum by measuring: the estimate cannot know how much room the bands
      // of surahs that begin inside the page will take.
      int j = i + 1;
      int lines = linesAlone[i];
      while (j < limit && lines + linesAlone[j] <= capacity) {
        lines += linesAlone[j];
        j++;
      }
      MushafPageLayout layout = measure(i, j);
      int lo = i; // known to fit (0 = nothing on the page yet)
      int bad = -1; // known to overflow
      if (!layout.overflow) {
        lo = j;
        int step = 1;
        while (lo < limit) {
          final int next = math.min(limit, lo + step);
          if (measure(i, next).overflow) {
            bad = next;
            break;
          }
          lo = next;
          if (lo == limit) break;
          step *= 2;
        }
      } else {
        // The estimate was too generous: step back to the first run that fits.
        int k = j - 1;
        while (k > i + 1 && measure(i, k).overflow) {
          bad = k;
          k--;
        }
        lo = k;
        if (measure(i, lo).overflow) {
          // Even a single ayah does not fit at this pitch: it gets the page.
          lo = i + 1;
          bad = -1;
        }
      }
      while (bad > 0 && bad - lo > 1) {
        final int mid = lo + (bad - lo) ~/ 2;
        if (measure(i, mid).overflow) {
          bad = mid;
        } else {
          lo = mid;
        }
      }
      j = lo;
      layout = measure(i, j);
      final bool overflow = layout.overflow;
      pages.add(MushafPageRange(
        index: pages.length + 1,
        start: i,
        end: j,
        fill: layout.fill,
        overflow: overflow,
      ));
      i = j;
    }
    return MushafPaginationResult(pages, ayahs);
  }

  static int _surahEnd(List<Ayah> ayahs, int i) {
    final int surah = ayahs[i].surah;
    int j = i + 1;
    while (j < ayahs.length && ayahs[j].surah == surah) {
      j++;
    }
    return j;
  }
}


/// The one place the app asks where a page begins.
///
/// The breaks depend on the width, the height and the glyph step, so the result
/// is cached under a key built from exactly those three: change the phone, the
/// font size or the orientation and the mushaf is laid out again. The cache is
/// a list of runs in SharedPreferences, which is small enough (a few kilobytes)
/// and needs no extra dependency.
class MushafLayout {
  MushafLayout._();
  static final MushafLayout instance = MushafLayout._();

  bool _ready = false;
  int _count = 0;
  Map<int, int> _pageOf = const <int, int>{};
  Map<int, List<Ayah>> _byPage = const <int, List<Ayah>>{};
  Map<int, int> _ayahCountOf = const <int, int>{};
  Future<void>? _loading;

  /// The page index is a lookup in the printed mushaf, not a layout: it needs
  /// three queries and no text measurement at all.
  bool get ready => _ready;

  /// The printed mushaf's page count, from the data. 604 in every copy.
  int get count => _count == 0 ? 604 : _count;

  @visibleForTesting
  void debugReset() {
    _ready = false;
    _count = 0;
    _pageOf = const <int, int>{};
    _byPage = const <int, List<Ayah>>{};
    _loading = null;
  }

  /// Loads the printed page index. Safe to call from anywhere, any number of
  /// times: one attempt is in flight at a time, and a failed attempt is
  /// dropped rather than latched, so the next call tries again instead of
  /// awaiting a future that will never complete.
  Future<void> load() {
    if (_ready) return Future<void>.value();
    return _loading ??= _doLoad();
  }

  Future<void> _doLoad() async {
    try {
      final int pages = await Content.instance.printedPageCount();
      final Map<int, int> index = await Content.instance.ayahPageIndex();
      final List<Ayah> ayahs = await Content.instance.allAyahs();
      final Map<int, List<Ayah>> byPage = <int, List<Ayah>>{};
      final Map<int, int> ayahCount = <int, int>{};
      for (final Ayah a in ayahs) {
        (byPage[a.page] ??= <Ayah>[]).add(a);
        ayahCount[a.surah] = (ayahCount[a.surah] ?? 0) + 1;
      }
      _pageOf = index;
      _byPage = byPage;
      _ayahCountOf = ayahCount;
      _count = pages;
      _ready = pages > 0 && ayahs.isNotEmpty;
    } catch (_) {
      _ready = false;
      rethrow;
    } finally {
      // Never leave a settled or failed attempt latched: a caller that comes
      // back later must be able to start a fresh one.
      _loading = null;
    }
  }

  /// How many ayahs [surah] holds, from the data itself. A page boundary is
  /// not the same fact: a page ends where the print ends it, which is why a
  /// portion used to be called a whole surah when it was not.
  int ayahCountOf(int surah) => _ayahCountOf[surah] ?? 0;

  /// The ayahs printed on [page], in order. Synchronous once [load] has
  /// finished, because the index is in memory.
  List<Ayah> ayahsOfPage(int page) => _byPage[page] ?? const <Ayah>[];

  /// The printed page an ayah is on. A column lookup, not a computation.
  ///
  /// Ayah 0 is not a verse: it is the reciter's own basmala window, which the
  /// timing maps carry so the opening basmala can be timed. It belongs to the
  /// surah being recited, so it is on that surah's first page. Without this it
  /// missed the column and fell through to the `?? 1` fallback, and the reader
  /// jumped to al-Fatiha's page for the length of the basmala and then jumped
  /// back to the surah he had asked for - the owner's report, 30 December:
  /// «بيبدأ ببسم الله الرحمن الرحيم من صفحة الفاتحة، بعد كده يقوم مرجعني
  /// تاني». al-Fatiha itself is unaffected: its first page is its first ayah's
  /// page, so both answers are the same page.
  int pageOfAyah(int surah, int ayah) {
    final int verse = ayah < 1 ? 1 : ayah;
    return _pageOf[surah * 1000 + verse] ?? 1;
  }

  /// Every page number, for a picker or a jump.
  List<int> get pages => _byPage.keys.toList()..sort();
}
