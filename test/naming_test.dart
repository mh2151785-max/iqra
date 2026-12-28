// The app's name is one word in two scripts, and the copyright is one line in
// three places. This holds both to a single spelling, so a revert is a red test
// rather than a typo somebody notices on a phone months later.
//
// The Arabic name is «اقرأ», with a plain alif - the spelling the mushaf itself
// carries in 96:1 (ٱقْرَأْ), and the one the owner chose. The Latin name is
// `iqra`, all lowercase: it is how the launcher label and the wordmark have
// always read, and he confirmed it.
//
// The verb «اقرأ» is not the name: «اقرأ بالوضع الذي يريحك» and the Read button
// say the word too. Those are listed below as the only exceptions, so adding
// one has to be a deliberate act.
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

  test('the name is «اقرأ» in Arabic and iqra in Latin', () {
    expect(SplashStyle.name, 'iqra',
        reason: 'the wordmark is the lowercase word, and only that');
    expect(WelcomeCopy.headline.startsWith('اقرأ.'), isTrue,
        reason: 'page one opens on the name: ${WelcomeCopy.headline}');
    expect(appShareText.contains('تطبيق اقرأ'), isTrue,
        reason: 'the share message names the app the same way');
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
        if (line.contains('IQRA')) bad.add('${f.path}:${i + 1}  IQRA');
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
    expect(Tr.t('عن اقرأ'), 'About iqra');
    Settings.instance.language = 'ar';
  });

  test('the copyright is one fixed string in the app and in the manifest', () {
    expect(kCopyright, '© 2026 M.Hossam — جميع الحقوق محفوظة');
    final String manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest.contains('android:value="$kCopyright"'), isTrue,
        reason: 'the manifest and the app must print the same line');
    final String more = File('lib/ui/more_page.dart').readAsStringSync();
    expect(more.contains('kCopyright'), isTrue,
        reason: 'the About page prints the constant, not its own copy');
    expect(more.contains('DateTime.now().year'), isFalse,
        reason: 'a computed year would disagree with the manifest next January');
  });
}
