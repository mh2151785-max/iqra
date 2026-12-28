// The follow row in المزيد: it exists, it is labelled in the app's own words,
// and tapping it hands the channel the account URL and nothing else.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/more_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;

  setUp(() async {
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        calls.add(call);
        return true;
      },
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  for (final String lang in <String>['ar', 'en']) {
    testWidgets('the follow row is there in $lang', (WidgetTester tester) async {
      await Settings.instance.setLanguage(lang);
      await tester.pumpWidget(MaterialApp(
        theme: IqraTheme.light(),
        home: const MorePage(),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final String label =
          lang == 'en' ? 'Follow us on TikTok' : 'تابعنا على تيك توك';
      final Finder row = find.text(label);
      expect(row, findsOneWidget, reason: 'the row must exist in $lang');
      await tester.ensureVisible(row);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 100));
      final Iterable<MethodCall> opened =
          calls.where((MethodCall c) => c.method == 'openUrl');
      expect(opened.length, 1, reason: 'one open, not zero and not two');
      expect((opened.first.arguments as Map)['url'],
          'https://www.tiktok.com/@iqraappofficial');
    });
  }
}
