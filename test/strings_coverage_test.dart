// Every string the tree shows must have an English entry.
//
// The table falls back to the Arabic when an entry is missing, which is the
// right behaviour on a half-converted screen but hides work: a wrapped call
// site with no entry looks exactly like an unwrapped one, and a literal passed
// to Tr.t through a variable was invisible to the first version of this test -
// which is exactly how 239 Arabic strings stayed Arabic in the English
// interface (the audit of 30 December).
//
// So this walks every Arabic string literal in lib/ and requires it to be one
// of three things: a key with an English entry, a string in a file that is
// content by nature, or an entry in the explicit list below with its reason.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';

/// Files whose Arabic is content, not interface: the mushaf's text, the adhkar,
/// the surah names, the hijri month names, the salawat, the prayer names, and
/// the tables that already branch on the language themselves.
const Set<String> kContentFiles = <String>{
  'lib/core/strings.dart',
  'lib/core/format.dart',
  'lib/core/settings.dart',
  'lib/data/content.dart',
  'lib/data/hijri_date.dart',
  'lib/data/prayer.dart',
  'lib/data/daily_hifz.dart',
  'lib/data/params_doc.dart',
  'lib/data/daily_message.dart',
  'lib/ui/salawat_design.dart',
  'lib/ui/splash_page.dart',
  'lib/ui/adhkar_page.dart',
};

/// Arabic that is not interface, wherever it lives, with the reason.
const Map<String, String> kAllowed = <String, String>{
  'قُلْ هُوَ ٱللَّهُ أَحَدٌ': 'a verse quoted on the About page',
  'الفاتحة': 'a surah name used as the fallback title before any page is read',
  '١': 'the default value of a numeric field, a digit not a word',
  'آية': 'Arabic count form, returned only when Arabic is chosen',
  'آيتان': 'Arabic count form, returned only when Arabic is chosen',
  'آيات': 'Arabic count form, returned only when Arabic is chosen',
  '،': 'the Arabic list separator, chosen by the language at the join',
  '، ': 'the Arabic list separator, chosen by the language at the join',
  '، ثم ': 'the Arabic join between surah names, chosen by the language',
  '،؛؟,.!?': 'the punctuation a search strips, both languages at once',
  'تصميم': 'a design-preview screen that never ships',
  'اللهم صل على محمد وعلى آل محمد': 'the salawat itself, content in both languages',
  'الواجهة والشرح بالعربية':
      'the language chooser writes each row in its own language, never translated',
};

/// The source with its line comments removed, so an apostrophe in a comment
/// ("the owner's") cannot be read as the start of a string.
String _withoutComments(String src) {
  final StringBuffer out = StringBuffer();
  String? quote;
  bool escape = false;
  for (int i = 0; i < src.length; i++) {
    final String c = src[i];
    if (quote != null) {
      out.write(c);
      if (escape) {
        escape = false;
      } else if (c == r'\\') {
        escape = true;
      } else if (c == quote) {
        quote = null;
      }
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
      out.write(c);
      continue;
    }
    if (c == '/' && i + 1 < src.length && src[i + 1] == '/') {
      while (i < src.length && src[i] != '\n') {
        i++;
      }
      out.write('\n');
      continue;
    }
    out.write(c);
  }
  return out.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every Arabic string in the tree is translated or is content', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    // A string can be written as several adjacent literals on several lines
    // (the long licence paragraphs are), and the key Tr sees is the joined
    // text. So the scan works on runs of adjacent literals, not on lines.
    final RegExp literal = RegExp(r"'((?:[^'\\]|\\.)*)'");
    final RegExp run = RegExp(r"(?:'(?:[^'\\]|\\.)*'\s*)+");
    final RegExp arabicChar = RegExp(r'[\u0600-\u06FF]');
    final List<String> missing = <String>[];
    int literals = 0;
    for (final FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      if (kContentFiles.contains(e.path)) continue;
      final String src = _withoutComments(e.readAsStringSync());
      for (final RegExpMatch r in run.allMatches(src)) {
        final List<String> parts = literal
            .allMatches(r.group(0)!)
            .map((RegExpMatch m) => m.group(1)!)
            .toList();
        // The scan reads source text, where an escape is two characters; the
        // table holds what Dart parsed.
        final String joined = parts.join().replaceAll(r'\n', '\n').replaceAll(r"\'", "'");
        if (!arabicChar.hasMatch(joined)) continue;
        literals++;
        if (Tr.hasEnglish(joined)) continue;
        // A run can also be a list of separate strings; each one counts on its
        // own if every part is already answered.
        final bool eachKnown = parts.every((String p) {
          final String u = p.replaceAll(r'\n', '\n').replaceAll(r"\'", "'");
          return !arabicChar.hasMatch(u) ||
              Tr.hasEnglish(u) ||
              kAllowed.containsKey(u);
        });
        if (eachKnown) continue;
        if (kAllowed.containsKey(joined)) continue;
        if (joined.startsWith('تصميم ')) continue; // a design-preview screen
        final String at = '${e.path}: $joined';
        if (missing.contains(at)) continue;
        missing.add(at);
      }
    }
    // ignore: avoid_print
    print('COVERAGE literals=$literals missing=${missing.length}');
    for (final String m in missing) {
      // ignore: avoid_print
      print('  MISSING $m');
    }
    expect(missing, isEmpty);
  });
}
