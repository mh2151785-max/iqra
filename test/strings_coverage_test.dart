// Every string the tree asks Tr for must have an English entry.
//
// The table falls back to the Arabic when an entry is missing, which is the
// right behaviour on a half-converted screen but hides work: a wrapped call
// site with no entry looks exactly like an unwrapped one. This walks the source
// for plain Tr.t('...') literals and fails on the ones English cannot answer.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every Tr.t literal has an English entry', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    final RegExp call = RegExp(r"Tr\.t\(\s*'((?:[^'\\]|\\.)*)'");
    final List<String> missing = <String>[];
    int sites = 0;
    for (final FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final String src = e.readAsStringSync();
      for (final RegExpMatch m in call.allMatches(src)) {
        final String key = m.group(1)!;
        if (key.contains(r'$') || key.contains(r'\n')) continue;
        sites++;
        if (!Tr.hasEnglish(key) && !missing.contains(key)) {
          missing.add('${e.path}: $key');
        }
      }
    }
    // ignore: avoid_print
    print('COVERAGE call sites=$sites missing=${missing.length}');
    for (final String m in missing) {
      // ignore: avoid_print
      print('  MISSING $m');
    }
    expect(missing, isEmpty);
  });
}
