// The app's name is one word in one script, and the copyright is one line in
// three places. This holds both to a single spelling, so a revert is a red test
// rather than a typo somebody notices on a phone months later.
//
// The name is `iqra`, all lowercase, in Arabic and in Latin alike. On 27
// December at 16:28 the owner ended the two-script spelling in one line -
// «سيبك من العربي هنوحد iqra في كل حاجه» - so the Arabic «اقرأ» is no longer a
// second name for the app; it survives only as the Quran's verb, in sentences
// where it means "read".
//
// The verb is listed below as the only exception, so adding one has to be a
// deliberate act.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/app_links.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/core/version.dart';
import 'package:iqra/ui/splash_page.dart';
import 'package:iqra/ui/welcome_page.dart';

/// Strings that use «اقرأ» as the verb, not as the app's name.
const Set<String> _verbUses = <String>{
  'اقرأ بالوضع الذي يريحك، وأكمل من حيث توقفت.',
  'اقرأها مرة بصوت مسموع.',
  'خذ نفسًا، واقرأها بترتيل.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the name is iqra everywhere, in one script', () {
    expect(SplashStyle.name, 'iqra',
        reason: 'the wordmark is the lowercase word, and only that');
    expect(WelcomeCopy.headline.startsWith('iqra.'), isTrue,
        reason: 'page one opens on the name: ${WelcomeCopy.headline}');
    expect(appShareText.contains('تطبيق iqra'), isTrue,
        reason: 'the share message names the app the same way');
    final String more = File('lib/ui/more_page.dart').readAsStringSync();
    expect(more.contains("Text('iqra', style: t.headlineSmall)"), isTrue,
        reason: 'the About page prints the name the same way');
    expect(more.contains("Tr.t('عن iqra')"), isTrue,
        reason: 'and so does its title bar, in both languages');
  });

  test('no brand «اقرأ» is left in the app', () {
    // The nine places the parent counted on 29 December: every one of them
    // named the app in Arabic. The verb forms are not in this list.
    const List<String> gone = <String>[
      'تطبيق اقرأ',
      'عن اقرأ',
      'اقرأ · تطبيق القرآن',
      'اقرأ. القرآن',
      "writeln('اقرأ",
    ];
    final List<String> found = <String>[];
    for (final FileSystemEntity f
        in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('core/strings.dart')) continue;
      final String src = f.readAsStringSync();
      for (final String g in gone) {
        if (src.contains(g)) found.add('${f.path}  $g');
      }
    }
    expect(found, isEmpty,
        reason: 'the Arabic name came back: ${found.join(', ')}');
  });

  test('no user-facing source carries the old spellings', () {
    final List<String> bad = <String>[];
    for (final FileSystemEntity f
        in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final List<String> lines = f.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String line = lines[i];
        // The hamza-below spelling was never right for this name, and the
        // capitals were never the wordmark.
        if (line.contains('إقرأ')) bad.add('${f.path}:${i + 1}  إقرأ');
        if (line.contains('IQRA') && !line.contains('IQRA-STMT')) {
          bad.add('${f.path}:${i + 1}  IQRA');
        }
      }
    }
    expect(bad, isEmpty, reason: 'old spellings came back:\n${bad.join('\n')}');
  });

  test('the Arabic verb is still allowed to be the verb', () {
    // Guards the other direction: a blanket replace must not have rewritten the
    // instruction on page one, which is the Quran's word and not a brand.
    final String welcome = File('lib/ui/welcome_page.dart').readAsStringSync();
    expect(welcome.contains(_verbUses.first), isTrue,
        reason: 'the verb use on the walkthrough is not the app name');
  });

  test('the name translates, so no key was renamed without its call site',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'en';
    // Tr.t returns the key itself when a key is missing, which is exactly the
    // failure this catches: a renamed key with a stale call site silently shows
    // Arabic in the English interface.
    expect(Tr.t('اقرأ'), 'iqra');
    expect(Tr.t('عن iqra'), 'About iqra');
    Settings.instance.language = 'ar';
  });

  test('the copyright is one fixed string in the app and in the manifest', () {
    expect(kCopyright, '© M.Hossam 2026');
    final String manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest.contains('android:value="$kCopyright"'), isTrue,
        reason: 'the manifest and the app must print the same line');
    final String more = File('lib/ui/more_page.dart').readAsStringSync();
    expect(more.contains('kCopyright'), isTrue,
        reason: 'the About page prints the constant, not its own copy');
    // Latin inside an Arabic interface: the line must not inherit the
    // interface's right-to-left direction, or the © lands at the right end.
    final int rtl = 'kCopyright'.allMatches(more).length;
    final int ltr = RegExp(r'kCopyright[\s\S]{0,220}?TextDirection\.ltr')
        .allMatches(more)
        .length;
    expect(ltr, rtl,
        reason: 'every place that draws the copyright pins it to LTR');
    expect(more.contains('DateTime.now().year'), isFalse,
        reason: 'a computed year would disagree with the manifest next January');
  });
}
