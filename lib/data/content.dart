// The content layer: four bundled SQLite databases, read-only.
//
// This is the only place that knows the schema. Screens ask for models; if a
// dataset is missing or a query returns nothing, the method returns null / an
// empty list and the screen shows its empty state. Nothing here invents text.
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../core/strings.dart';

class Surah {
  const Surah(this.number, this.name, this.ayahCount, this.revelation, this.startAyah,
      {this.nameTashkeel});
  final int number;
  final String name;

  /// The name exactly as the mushaf prints it, from surahs.name_ar_tashkeel.
  /// The plain name is used only when that column is missing or empty.
  final String? nameTashkeel;

  String get displayName {
    final v = nameTashkeel?.trim();
    return (v == null || v.isEmpty) ? name : v;
  }
  final int ayahCount;
  final String revelation;
  final int startAyah;

  /// 'Meccan' and 'Medinan' BOTH start with 'm', so the test is the word, not
  /// its first letter. Getting this wrong turns all 28 Madinan surahs Meccan
  /// and is invisible until a reader looks at al-Baqarah.
  bool get meccan => revelation.toLowerCase().startsWith('mecc');
  String get kindAr => meccan ? 'مكية' : 'مدنية';
}

class Ayah {
  const Ayah({
    required this.number,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.page,
    required this.juz,
    required this.bismillahText,
  });
  final int number; // 1..6236
  final int surah;
  final int ayah;
  final String text;
  final int page;
  final int juz;
  final String? bismillahText;
}

class TafsirEntry {
  const TafsirEntry({
    required this.text,
    required this.sourceName,
    required this.passageStart,
    required this.passageEnd,
    required this.granularity,
    required this.footnotes,
  });
  final String text;
  final String sourceName;
  final int passageStart;
  final int passageEnd;
  final String granularity; // 'ayah' | 'passage'
  final String? footnotes;

  bool get isPassage => granularity == 'passage' && passageEnd > passageStart;
}

class SearchHit {
  const SearchHit(this.ayah, this.rank);
  final Ayah ayah;
  final int rank;
}

class AdhkarCategory {
  const AdhkarCategory(
    this.slug,
    this.title,
    this.position,
    this.itemCount, {
    this.titleEn = '',
  });
  final String slug;
  final String title;
  final int position;

  /// The section's own English name, from `categories.title_en`.
  ///
  /// The corpus has carried this column since the adhkar were bundled and the
  /// app never read it, so the five cards stayed Arabic in an English app while
  /// every line under them was English - the owner's «الانجلش مش ماشي عالتبطيق
  /// كله» on 27 December. Empty for a row that has none, and the Arabic title is
  /// then what shows: a missing translation never blanks a card.
  final String titleEn;

  /// The name in the chosen language.
  String get shownTitle =>
      Tr.isEnglish && titleEn.trim().isNotEmpty ? titleEn : title;

  /// Read from `categories.item_count`, which the corpus stores rather than
  /// computes. The app never counts a category itself: the five cards and any
  /// claim about how many adhkar a section holds come from this column.
  final int itemCount;
}

class AdhkarChapter {
  const AdhkarChapter(this.id, this.title, this.itemCount, this.preamble);
  final int id;
  final String title;
  final int itemCount;

  /// The chapter's own opening line, printed before its first dhikr and not
  /// counted as one. Empty for every chapter that prints none.
  final String preamble;
}

/// The two halves of the day the morning/evening chapter is read in.
enum DhikrOccasion { morning, evening }

class Dhikr {
  const Dhikr({
    required this.id,
    required this.chapterId,
    required this.text,
    required this.reference,
    required this.repeatCount,
    required this.repeatSource,
    required this.occasions,
    required this.occasionStated,
  });
  final int id;
  final int chapterId;
  final String text;
  final String? reference;

  /// null when the source does not state a count - the UI must not invent one.
  final int? repeatCount;

  /// The halves this entry is read in. An entry belongs to a set, not to one
  /// value: the same wording is read in the morning and in the evening, and
  /// the corpus keeps it as one entry that shows on both sides instead of
  /// duplicating it.
  final Set<DhikrOccasion> occasions;

  /// Whether the entry's own text states a time. When it does not, the entry
  /// is read in both halves and the card prints no time label - the app does
  /// not claim a time the source does not state.
  final bool occasionStated;

  bool isReadIn(DhikrOccasion o) => occasions.contains(o);
  final String? repeatSource;
}

/// Which stored occasion values a half of the day shows, as the corpus states
/// the rule about itself in its own `meta` table. The app reads it instead of
/// carrying the list, so a corpus that changes the rule changes the screen.
class OccasionRule {
  const OccasionRule({required this.morning, required this.evening});
  final Set<String> morning;
  final Set<String> evening;

  /// Used only when the database states no usable rule.
  static const OccasionRule fallback = OccasionRule(
    morning: <String>{'morning', 'both', 'not_stated'},
    evening: <String>{'evening', 'both', 'not_stated'},
  );

  bool get usable => morning.isNotEmpty && evening.isNotEmpty;

  /// Reads the rule out of the corpus's own sentence, e.g. "...for the morning
  /// side, the entries whose occasion is morning, both or not_stated, and for
  /// the evening side the entries whose occasion is evening, both or
  /// not_stated." A rule that does not parse falls back rather than guessing.
  static OccasionRule parse(String? text) {
    if (text == null || text.trim().isEmpty) return fallback;
    final Map<String, Set<String>> sides = <String, Set<String>>{
      'morning': <String>{},
      'evening': <String>{},
    };
    final RegExp head = RegExp(
        r'the (morning|evening) side,?\s*(?:the entries )?whose occasion is ([^.;]*)');
    for (final RegExpMatch m in head.allMatches(text)) {
      final String side = m.group(1)!;
      // Stop at the next clause, so one side's list cannot bleed into the
      // other's.
      final String list =
          m.group(2)!.split(RegExp(r',?\s*and for the ')).first;
      for (final String raw in list.split(RegExp(r',|\bor\b'))) {
        final String t = raw.trim().toLowerCase();
        if (RegExp(r'^[a-z_]+$').hasMatch(t)) sides[side]!.add(t);
      }
    }
    final OccasionRule rule = OccasionRule(
      morning: sides['morning']!,
      evening: sides['evening']!,
    );
    return rule.usable ? rule : fallback;
  }
}

/// Reads the corpus's occasion value into a set of halves, using the corpus's
/// own rule. The column carries one token today (morning | evening | both |
/// not_stated), but it is read as a list, so an entry the corpus states for
/// both halves can be written `morning,evening` without another change here.
Set<DhikrOccasion> parseOccasions(String? raw,
    {OccasionRule rule = OccasionRule.fallback}) {
  final Set<DhikrOccasion> set = <DhikrOccasion>{};
  for (final String t in _occasionTokens(raw)) {
    if (rule.morning.contains(t)) set.add(DhikrOccasion.morning);
    if (rule.evening.contains(t)) set.add(DhikrOccasion.evening);
  }
  // Nothing the rule knows: read it in both halves rather than drop a dhikr
  // out of the book.
  if (set.isEmpty) {
    return <DhikrOccasion>{DhikrOccasion.morning, DhikrOccasion.evening};
  }
  return set;
}

/// True when the entry's own text names a time of day.
bool occasionsAreStated(String? raw) => _occasionTokens(raw)
    .any((String t) => t == 'morning' || t == 'evening' || t == 'both');

/// The author's own evening wording, when he prints it inside the note rather
/// than in the dhikr body. The note is one field split into segments by `|`;
/// this lifts the segments that begin with his own phrase, whole and unedited,
/// so the evening screen can show them where the reader is. Nothing is removed
/// from the note and no character is changed - only the placement is ours.
const String kEveningVariantPrefix = 'وإذا أمسى';

List<String> eveningVariantsOf(String? reference) {
  if (reference == null) return const <String>[];
  return reference
      .split('|')
      .map((String s) => s.trim())
      .where((String s) => s.startsWith(kEveningVariantPrefix))
      .toList(growable: false);
}

Iterable<String> _occasionTokens(String? raw) => (raw ?? '')
    .toLowerCase()
    .split(RegExp(r'[^a-z_]+'))
    .where((String t) => t.isNotEmpty);

/// The number of times a dhikr counts as complete.
///
/// One rule, in one place, for the card, the hub card and the half summary.
/// The corpus prints a count for a minority of entries; where it prints none,
/// saying the dhikr once is the target, so every entry can be completed and a
/// progress bar can reach its end. Nothing is printed for those entries: the
/// app never shows a count the book does not state.
int dhikrTarget(Dhikr d) => d.repeatCount ?? 1;

/// Complete means the target was reached, not that a start was made.
bool dhikrComplete(Dhikr d, int count) => count >= dhikrTarget(d);

/// Arabic normalisation, mirroring the pipeline's `lib_arabic.normalize`
/// (marks stripped, alef/hamza folded, Uthmani long-aa folded to alef).
String normalizeArabic(String input) {
  var s = input;
  const longAa = {
    '\u0648\u0670': '\u0627',
    '\u0649\u0670': '\u0649',
    '\u064A\u0670': '\u064A',
    '\u0627\u0670': '\u0627',
  };
  longAa.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceAll(
    RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D3-\u08FF]'),
    '',
  );
  const fold = {
    '\u0622': '\u0627',
    '\u0623': '\u0627',
    '\u0625': '\u0627',
    '\u0671': '\u0627',
    '\u0649': '\u064A',
    '\u0626': '\u064A',
    '\u0624': '\u0648',
    '\u0629': '\u0647',
    '\u0621': '',
  };
  final sb = StringBuffer();
  for (final ch in s.split('')) {
    sb.write(fold[ch] ?? ch);
  }
  return sb.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// One division of the mushaf - a juz, a hizb quarter - with its real start and
/// end from the database's `divisions` table. Nothing here is computed by hand.
class Division {
  const Division({
    required this.kind,
    required this.index,
    required this.startSurah,
    required this.startAyah,
    required this.endSurah,
    required this.endAyah,
    required this.ayahCount,
  });

  final String kind;
  final int index;
  final int startSurah;
  final int startAyah;
  final int endSurah;
  final int endAyah;
  final int ayahCount;
}

class Content {
  Content._();
  static final Content instance = Content._();

  Database? _quran;
  Database? _tafsir;
  Database? _adhkar;
  Database? _search;

  bool get ready => _quran != null;
  String? initError;

  /// The adhkar corpus's own statement of which stored occasion values each
  /// half of the day shows. Loaded with the database; the fallback is only for
  /// a corpus that states nothing.
  OccasionRule occasionRule = OccasionRule.fallback;

  /// Bump whenever any bundled database changes. An install copies the
  /// bundled files once, and a corrected database that ships later must reach
  /// an existing install too - without this stamp it never would, and the only
  /// fix would be a reinstall.
  static const int contentVersion = 8;

  /// True when the last [init] replaced the stored databases with the bundled
  /// ones because the stamp was older. Read by tests and diagnostics.
  bool contentUpgraded = false;

  static const _files = <String, String>{
    'quran': 'iqra-quran.db',
    'tafsir': 'iqra-tafsir.db',
    'adhkar': 'iqra-adhkar.db',
    'search': 'iqra-search.db',
  };

  /// The web has no file system to copy the bundled databases into, so there
  /// the same rows are installed by running the SQL that was dumped from those
  /// files at build time (`assets/db/*.sql`, one statement per
  /// `--IQRA-STMT--` block). Without it every content screen on the web said
  /// «لم تُثبَّت بيانات المصحف على هذا الجهاز» - the databases opened, empty.
  static Future<void> _installWeb(String dir) async {
    for (final MapEntry<String, String> entry in _files.entries) {
      final String path = p.join(dir, entry.value);
      final Database db = await openDatabase(path);
      final List<Map<String, Object?>> tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name NOT LIKE 'sqlite_%'");
      if (tables.isEmpty) {
        final String sql =
            await rootBundle.loadString(
                'assets/db/${entry.value.replaceAll('.db', '.sql')}');
        final List<String> statements = sql.split('--IQRA-STMT--');
        await db.transaction((Transaction txn) async {
          for (final String raw in statements) {
            final String stmt = raw.trim();
            if (stmt.isEmpty) continue;
            await txn.execute(stmt);
          }
        });
      }
      await db.close();
    }
  }

  Future<void> init() async {
    try {
      final dir = await getDatabasesPath();
      contentUpgraded = false;
      if (kIsWeb) {
        await _installWeb(dir);
      } else {
      // One stamp per database, written the moment that file has landed. A copy
      // interrupted halfway used to leave no stamp at all, so every launch
      // copied all sixteen megabytes again and nothing said why. Now a resumed
      // launch copies only the files that are still missing or old.
      for (final entry in _files.entries) {
        final target = p.join(dir, entry.value);
        final f = File(target);
        final File stamp = File(p.join(dir, 'content.version.${entry.key}'));
        int stored = 0;
        try {
          stored = int.parse((await stamp.readAsString()).trim());
        } catch (_) {
          stored = 0; // no stamp: never copied, or an install from before it
        }
        final bool needs = stored < contentVersion ||
            !await f.exists() ||
            await f.length() < 1024;
        if (needs) {
          contentUpgraded = true;
          final data = await rootBundle.load('assets/db/${entry.value}');
          await f.parent.create(recursive: true);
          await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
          // Only now is this database installed; a failure above throws and the
          // stamp stays old, so the next launch retries this one file.
          await stamp.writeAsString('$contentVersion', flush: true);
        }
      }
      }
      _quran = await openDatabase(p.join(dir, _files['quran']!), readOnly: true);
      // One read, before anything can draw a surah: the basmalah line is 1:1's
      // own text, and every header on every screen comes from this copy.
      final List<Map<String, Object?>> first = await _quran!.query('ayahs',
          columns: <String>['text'],
          where: 'surah = 1 AND ayah = 1',
          limit: 1);
      _basmalah = first.isEmpty ? '' : (first.first['text'] ?? '') as String;
      _tafsir = await openDatabase(p.join(dir, _files['tafsir']!), readOnly: true);
      _adhkar = await openDatabase(p.join(dir, _files['adhkar']!), readOnly: true);
      occasionRule = OccasionRule.parse(await _adhkarMetaValue('occasion_rule'));
      _search = await openDatabase(p.join(dir, _files['search']!), readOnly: true);
      // The names are part of opening the content, not a later convenience: a
      // card that reads them before this has run prints the bare form, or
      // nothing.
      await warmSurahNames();
    } catch (e) {
      initError = e.toString();
    }
  }

  // ---------------------------------------------------------------- quran
  /// The print's spelling of the surah's name without its marks, for the nine
  /// surahs where the delivered plain column (`surahs.name_ar`) differs from
  /// the print's own column (`name_ar_tashkeel`). App chrome shows the bare
  /// name, and the mushaf's spelling is authoritative in this app, so the bare
  /// form follows the print.
  ///
  /// This is a correction table, not a transformation: nothing strips marks at
  /// runtime. The right long-term fix is the content side re-cutting the plain
  /// column, because `test/bundled_databases_test.dart` holds the bundled
  /// database to a delivered hash and editing it here would break provenance.
  /// When that re-cut arrives, delete this map.
  static const Map<int, String> _printBareNames = <int, String>{
    4: 'النسآء',
    5: 'المآئدة',
    14: 'إبراهيم',
    17: 'الإسرآء',
    21: 'الأنبيآء',
    26: 'الشعرآء',
    34: 'سبأ',
    76: 'الإنسان',
    78: 'النبأ',
  };

  /// Surah names, filled once and read from memory afterwards.
  ///
  /// A card that needs the name of the surah it is already showing should not
  /// run a second full scan of the surahs table for it: on a phone that is a
  /// query per card, and on the way out it leaves sqflite's transaction lock
  /// armed behind a tree that is already gone. The cache is filled when the
  /// content opens, so the read is synchronous and cannot outlive anything.
  final Map<int, String> _surahNames = <int, String>{};

  /// The surah's name as the app prints it, or empty when the content has not
  /// opened yet.
  String surahNameOf(int number) => _surahNames[number] ?? '';

  /// Fills the name cache from the mushaf, once. Called when the content
  /// opens, so every path that has a database has the names too - a card that
  /// asked for a name before this ran would print the bare form or nothing.
  Future<void> warmSurahNames() async {
    if (_surahNames.isNotEmpty) return;
    try {
      for (final Surah s in await surahs()) {
        _surahNames[s.number] = s.nameTashkeel ?? s.name;
      }
    } catch (_) {
      // No mushaf: an empty cache, not a crash. The card falls back.
    }
  }

  Future<List<Surah>> surahs() async {
    if (_quran == null) return const [];
    final rows = await _quran!.query('surahs', orderBy: 'number');
    return rows
        .map((r) => Surah(
              r['number'] as int,
              _printBareNames[r['number'] as int] ??
                  r['name_ar'] as String,
              r['ayah_count'] as int,
              (r['revelation_type'] ?? 'Meccan') as String,
              r['start_ayah'] as int,
              nameTashkeel: r['name_ar_tashkeel'] as String?,
            ))
        .toList();
  }

  /// The basmalah line, taken from 1:1 itself so the app holds one copy of it.
  String _basmalah = '';

  /// The header the mushaf prints above a surah. Every one of the 113 is this
  /// same line, so the app draws them all from 1:1 rather than trusting each
  /// row's own copy to agree.
  String get basmalahHeader => _basmalah;

  Ayah _ayah(Map<String, Object?> r) => Ayah(
        number: r['number'] as int,
        surah: r['surah'] as int,
        ayah: r['ayah'] as int,
        text: (r['text'] ?? '') as String,
        page: (r['page'] ?? 1) as int,
        juz: (r['juz'] ?? 1) as int,
        // The header drawn above a surah is one line, and it is 1:1's own
        // text. The stored dataset keeps Tanzil's bytes untouched - two of the
        // 113 rows carry a shadda where a kasra belongs, and our own note in
        // the dataset's meta records that repairing them would break the
        // source's no-changes term - so the row is read, and the line drawn is
        // the canonical copy. No screen can show the wrong letter, and no ayah
        // text is touched.
        bismillahText: r['bismillah_text'] == null
            ? null
            : (_basmalah.isEmpty
                ? r['bismillah_text'] as String
                : _basmalah),
      );

  /// The mushaf's own divisions: juz (30), hizb quarter (240), ruku, manzil.
  Future<List<Division>> divisions(String kind) async {
    if (_quran == null) return const <Division>[];
    final rows = await _quran!.query('divisions',
        where: 'kind = ?', whereArgs: <Object>[kind], orderBy: 'idx');
    return <Division>[
      for (final row in rows)
        Division(
          kind: row['kind'] as String,
          index: row['idx'] as int,
          startSurah: row['start_surah'] as int,
          startAyah: row['start_ayah_no'] as int,
          endSurah: row['end_surah'] as int,
          endAyah: row['end_ayah_no'] as int,
          ayahCount: row['ayah_count'] as int,
        ),
    ];
  }

  Future<List<Ayah>> ayahsOfPage(int page) async {
    if (_quran == null) return const [];
    final rows = await _quran!.query('ayahs',
        where: 'page = ?', whereArgs: [page], orderBy: 'number');
    return rows.map(_ayah).toList();
  }

  /// Every ayah in mushaf order. The page breaks are computed from this list
  /// by the paginator, so the reader never depends on the source division.
  Future<List<Ayah>> allAyahs() async {
    if (_quran == null) return const [];
    final rows = await _quran!.query('ayahs', orderBy: 'number');
    return rows.map(_ayah).toList();
  }

  /// The printed mushaf's pages: 604 of them, already in the database. One
  /// page's ayahs, in order, with no layout and no computation.
  Future<List<Ayah>> ayahsOfPrintedPage(int page) async {
    if (_quran == null) return const [];
    final rows = await _quran!.query('ayahs',
        where: 'page = ?', whereArgs: <Object>[page], orderBy: 'number');
    return rows.map(_ayah).toList();
  }

  /// How many pages the printed mushaf has, from the data rather than a
  /// constant.
  Future<int> printedPageCount() async {
    if (_quran == null) return 0;
    final r = await _quran!
        .rawQuery('SELECT MAX(page) AS m FROM ayahs');
    return (r.first['m'] as int?) ?? 0;
  }

  /// (surah * 1000 + ayah) to printed page, for every ayah. One query, 6,236
  /// integers: the answer to "which page is this ayah on" without laying out a
  /// single line of text.
  Future<Map<int, int>> ayahPageIndex() async {
    if (_quran == null) return const <int, int>{};
    final rows = await _quran!.rawQuery('SELECT surah, ayah, page FROM ayahs');
    final Map<int, int> index = <int, int>{};
    for (final Map<String, Object?> r in rows) {
      index[(r['surah'] as int) * 1000 + (r['ayah'] as int)] =
          r['page'] as int;
    }
    return index;
  }

  Future<List<Ayah>> ayahsOfSurah(int surah) async {
    if (_quran == null) return const [];
    final rows = await _quran!.query('ayahs',
        where: 'surah = ?', whereArgs: [surah], orderBy: 'number');
    return rows.map(_ayah).toList();
  }

  Future<Ayah?> ayahAt(int surah, int ayah) async {
    if (_quran == null) return null;
    final rows = await _quran!.query('ayahs',
        where: 'surah = ? AND ayah = ?', whereArgs: [surah, ayah], limit: 1);
    return rows.isEmpty ? null : _ayah(rows.first);
  }

  Future<Ayah?> ayahByNumber(int number) async {
    if (_quran == null) return null;
    final rows =
        await _quran!.query('ayahs', where: 'number = ?', whereArgs: [number], limit: 1);
    return rows.isEmpty ? null : _ayah(rows.first);
  }

  Future<Map<String, int>> divisionRange(String kind, int idx) async {
    if (_quran == null) return const {};
    final rows = await _quran!.query('divisions',
        where: 'kind = ? AND idx = ?', whereArgs: [kind, idx], limit: 1);
    if (rows.isEmpty) return const {};
    final r = rows.first;
    return {
      'start': r['start_ayah'] as int,
      'end': r['end_ayah'] as int,
      'startSurah': r['start_surah'] as int,
      'startAyah': r['start_ayah_no'] as int,
      'endSurah': r['end_surah'] as int,
      'endAyah': r['end_ayah_no'] as int,
    };
  }

  Future<String?> meta(String key) async {
    if (_quran == null) return null;
    final rows = await _quran!.query('meta', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  // ---------------------------------------------------------------- tafsir
  Future<TafsirEntry?> tafsir(int ayahNumber, {String source = 'mokhtasar'}) async {
    if (_tafsir == null) return null;
    if (source == 'mokhtasar') {
      final rows = await _tafsir!.query('tafsir_mokhtasar',
          where: 'ayah = ?', whereArgs: [ayahNumber], limit: 1);
      if (rows.isEmpty) return null;
      final r = rows.first;
      return TafsirEntry(
        text: (r['text'] ?? '') as String,
        sourceName: 'المختصر في التفسير',
        passageStart: (r['passage_start'] ?? r['ayah']) as int,
        passageEnd: (r['passage_end'] ?? r['ayah']) as int,
        granularity: 'ayah',
        footnotes: r['footnotes'] as String?,
      );
    }
    final link = await _tafsir!.query('tafsir_saadi_by_ayah',
        where: 'ayah = ?', whereArgs: [ayahNumber], limit: 1);
    if (link.isEmpty) return null;
    final entryId = link.first['entry_id'] as int;
    final gran = (link.first['granularity'] ?? 'ayah') as String;
    final rows = await _tafsir!.query('tafsir_saadi',
        where: 'id = ?', whereArgs: [entryId], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return TafsirEntry(
      text: (r['text'] ?? '') as String,
      sourceName: 'تفسير السعدي',
      passageStart: (r['from_ayah'] ?? ayahNumber) as int,
      passageEnd: (r['to_ayah'] ?? ayahNumber) as int,
      granularity: gran,
      footnotes: null,
    );
  }

  Future<List<Map<String, Object?>>> tafsirSources() async {
    if (_tafsir == null) return const [];
    return _tafsir!.query('sources');
  }

  // ---------------------------------------------------------------- search
  Future<List<SearchHit>> search(String query, {int limit = 60}) async {
    if (_search == null || _quran == null) return const [];
    final norm = normalizeArabic(query);
    if (norm.isEmpty) return const [];
    final words = norm.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];

    // term ids
    final termIds = <int>[];
    for (final w in words) {
      // The terms table's key column is `id`; postings use it as `term_id`.
      final rows = await _search!.query('terms', columns: ['id'],
          where: 'term = ?', whereArgs: [w], limit: 1);
      if (rows.isEmpty) {
        return _substringSearch(norm, limit);
      }
      termIds.add(rows.first['id'] as int);
    }

    // positions per ayah for each term
    final maps = <Map<int, Set<int>>>[];
    for (final id in termIds) {
      final rows = await _search!.query('postings', columns: ['ayah', 'pos'],
          where: 'term_id = ?', whereArgs: [id]);
      final m = <int, Set<int>>{};
      for (final r in rows) {
        (m[r['ayah'] as int] ??= <int>{}).add(r['pos'] as int);
      }
      maps.add(m);
    }

    final scores = <int, int>{};
    for (final entry in maps.first.entries) {
      final ayah = entry.key;
      for (final start in entry.value) {
        var ok = true;
        for (var i = 1; i < maps.length; i++) {
          if (!(maps[i][ayah]?.contains(start + i) ?? false)) {
            ok = false;
            break;
          }
        }
        if (ok) scores[ayah] = (scores[ayah] ?? 0) + 1;
      }
    }
    if (scores.isEmpty) return _substringSearch(norm, limit);

    final ordered = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final hits = <SearchHit>[];
    for (final e in ordered.take(limit)) {
      final a = await ayahByNumber(e.key);
      if (a != null) hits.add(SearchHit(a, e.value));
    }
    return hits;
  }

  Future<List<SearchHit>> _substringSearch(String norm, int limit) async {
    final rows = await _search!.query('ayah_norm',
        where: 'norm LIKE ?', whereArgs: ['%$norm%'], limit: limit);
    final hits = <SearchHit>[];
    for (final r in rows) {
      final a = await ayahByNumber(r['ayah'] as int);
      if (a != null) hits.add(SearchHit(a, 1));
    }
    return hits;
  }

  // ---------------------------------------------------------------- adhkar
  Future<List<AdhkarCategory>> adhkarCategories() async {
    if (_adhkar == null) return const [];
    final rows = await _adhkar!.query('categories', orderBy: 'position');
    return rows
        .map((r) => AdhkarCategory(
            r['slug'] as String,
            r['title_ar'] as String,
            r['position'] as int,
            (r['item_count'] ?? 0) as int,
            titleEn: (r['title_en'] as String?) ?? ''))
        .toList();
  }

  Future<List<AdhkarChapter>> adhkarChapters(String slug) async {
    if (_adhkar == null) return const [];
    final rows = await _adhkar!.rawQuery(
      'SELECT c.id, c.title, c.item_count, c.preamble FROM chapters c '
      'JOIN chapter_categories cc ON cc.chapter_id = c.id '
      'WHERE cc.category_slug = ? ORDER BY cc.position',
      [slug],
    );
    return rows
        .map((r) => AdhkarChapter(
            r['id'] as int,
            r['title'] as String,
            (r['item_count'] ?? 0) as int,
            (r['preamble'] ?? '') as String))
        .toList();
  }

  /// [occasion] picks one half of the day for the morning/evening chapter.
  /// Each entry carries a set of halves, so an entry that is both is shown on
  /// both sides - once in each, from the same row, with no text rewritten and
  /// no duplicate row in the corpus.
  Future<List<Dhikr>> adhkarOfChapter(int chapterId,
      {DhikrOccasion? occasion}) async {
    if (_adhkar == null) return const [];
    final rows = await _adhkar!.query('adhkar',
        where: 'chapter_id = ?', whereArgs: [chapterId], orderBy: 'position');
    final List<Dhikr> all = rows.map((r) {
      final repeat = r['repeat_count'] as int?;
      final source = r['repeat_source'] as String?;
      // The pipeline marks a default count with repeat_source == 'default';
      // anything else means the source stated it.
      final stated = repeat != null && source != null && source != 'default';
      return Dhikr(
        id: r['id'] as int,
        chapterId: chapterId,
        text: (r['text'] ?? '') as String,
        reference: r['reference'] as String?,
        repeatCount: stated ? repeat : null,
        repeatSource: source,
        occasions:
            parseOccasions(r['occasion'] as String?, rule: occasionRule),
        occasionStated: occasionsAreStated(r['occasion'] as String?),
      );
    }).toList();
    if (occasion == null) return all;
    return all.where((Dhikr d) => d.isReadIn(occasion)).toList();
  }

  /// (id, repeat_count) for every dhikr in a category, so the hub can show
  /// "how many adhkar" and "how many done" without inventing numbers.
  ///
  /// [occasion] narrows the answer to one half of the day. The morning and
  /// evening cards are two views of one chapter in the corpus, so the count
  /// under each of them has to be filtered by the same rule the list uses -
  /// otherwise the card would say 24 over a list of 23.
  Future<List<(int, int?)>> adhkarForCategory(String slug,
      {DhikrOccasion? occasion}) async {
    if (_adhkar == null) return const [];
    final rows = await _adhkar!.rawQuery(
      'SELECT a.id, a.repeat_count, a.occasion FROM adhkar a '
      'JOIN chapters c ON c.id = a.chapter_id '
      'JOIN chapter_categories cc ON cc.chapter_id = c.id '
      'WHERE cc.category_slug = ?',
      [slug],
    );
    return rows
        .where((r) =>
            occasion == null ||
            parseOccasions(r['occasion'] as String?, rule: occasionRule)
                .contains(occasion))
        .map((r) => (r['id'] as int, r['repeat_count'] as int?))
        .toList();
  }

  /// One value from the adhkar corpus's own `meta` table.
  ///
  /// [meta] reads the Qur'an database; the adhkar provenance lives in its own
  /// file, so the sources page needs this door to it. The waqf notice the
  /// edition's terms require, the edition's year and ISBN, and the book's
  /// IslamHouse page are read from here rather than typed into the screen.
  Future<String?> adhkarMeta(String key) => _adhkarMetaValue(key);

  /// The corpus's own attribution for the adhkar: the book, the author, the
  /// publisher of the approved edition and the permission it is reused under.
  /// Read from the database rather than typed into the UI, so the screen cannot
  /// drift from the text the corpus ships.
  Future<String?> adhkarAttribution() async {
    final String? text = await _adhkarMetaValue('attribution_text');
    return (text == null || text.trim().isEmpty) ? null : text;
  }

  /// One value from the adhkar corpus's own `meta` table.
  Future<String?> _adhkarMetaValue(String key) async {
    if (_adhkar == null) return null;
    final rows = await _adhkar!
        .query('meta', where: 'key = ?', whereArgs: <Object>[key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<int> adhkarTotal() async {
    if (_adhkar == null) return 0;
    final r = await _adhkar!.rawQuery('SELECT COUNT(*) c FROM adhkar');
    return (r.first['c'] as int?) ?? 0;
  }
}
