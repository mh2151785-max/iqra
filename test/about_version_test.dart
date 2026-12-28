// The About page's version line must be the version the installed package
// carries, not a number typed into the source. The stub answers as the platform
// does; a build whose version drifted from the package shows here immediately,
// which is the whole point: a screen that claims a version the app is not is
// the same class of defect as an update check that claims to be up to date.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/version.dart';
import 'package:iqra/ui/more_page.dart' show AboutPage;

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    AppVersion.name = '';
    AppVersion.code = '';
  });

  Future<void> pumpAbout(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AboutPage(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets('the version line prints what the package reports',
      (WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel,
        (MethodCall call) async {
      if (call.method == 'appVersion') {
        return <String, dynamic>{'name': '9.9.9', 'code': '999'};
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));

    await pumpAbout(tester);

    // ignore: avoid_print
    print('VERSION name=${AppVersion.name} code=${AppVersion.code} '
        'label=${AppVersion.label}');
    expect(find.textContaining('9.9.9'), findsOneWidget,
        reason: 'the line must print the package version it was given');
    expect(find.textContaining('1.3.14'), findsNothing,
        reason: 'a constant would survive a different package version');
  });

  testWidgets('a different package version changes the line', (WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel,
        (MethodCall call) async {
      if (call.method == 'appVersion') {
        return <String, dynamic>{'name': '4.5.6', 'code': '78'};
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));

    await pumpAbout(tester);
    expect(find.textContaining('4.5.6'), findsOneWidget,
        reason: 'the number follows the package, it is not remembered');
  });

  testWidgets('no answer prints no version rather than a guess',
      (WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel,
        (MethodCall call) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));

    await pumpAbout(tester);
    expect(find.textContaining('الإصدار'), findsNothing,
        reason: 'an empty answer is shown as nothing, never as a stale number');
  });
}
