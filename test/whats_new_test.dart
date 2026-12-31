// «ما الجديد في هذا الإصدار» must describe the build he is holding, and only
// that build.
//
// It did not. The list carried no versions while the page printed the installed
// one above it, so 1.3.38 re-labelled a pile of old lines as new - including a
// claim that the mushaf turned pages faster, which was a feature reverted in
// 1.3.34. Every line on that screen has to be true of the installed build, so
// the entries are keyed by version now and the newest one must be the version
// in pubspec.yaml.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/strings.dart';
import 'package:iqra/core/version.dart';
import 'package:iqra/ui/whats_new_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('app.iqra/notifications');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppVersion.name = '';
    AppVersion.code = '';
  });

  Future<void> answerVersion(String name, String code) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      if (call.method == 'appVersion') {
        return <String, String>{'name': name, 'code': code};
      }
      return null;
    });
    await AppVersion.refresh();
  }

  test('the newest entry is the version in pubspec.yaml', () {
    final String pub = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? m =
        RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+', multiLine: true)
            .firstMatch(pub);
    expect(m, isNotNull, reason: 'pubspec.yaml carries a version');
    expect(WhatsNewPage.notes.first.version, m!.group(1),
        reason: 'a release cannot ship without notes of its own');
  });

  test('each release is listed once, and every entry says something', () {
    final List<String> versions =
        WhatsNewPage.notes.map((ReleaseNote n) => n.version).toList();
    expect(versions.toSet().length, versions.length,
        reason: 'two entries for one release would show both');
    for (final ReleaseNote n in WhatsNewPage.notes) {
      expect(n.lines, isNotEmpty, reason: '${n.version} has no lines');
    }
  });

  testWidgets('the page shows the installed version and its own lines only',
      (WidgetTester tester) async {
    final ReleaseNote entry = WhatsNewPage.notes.first;
    await answerVersion(entry.version, '53');

    await tester.pumpWidget(const MaterialApp(home: WhatsNewPage()));
    await tester.pump();

    expect(find.text(entry.version), findsOneWidget,
        reason: 'the version the package reports');
    for (final String line in entry.lines) {
      expect(find.text(Tr.t(line)), findsOneWidget, reason: line);
    }
    expect(find.text(Tr.t('لا توجد ملاحظات لهذا الإصدار.')), findsNothing);
  });

  testWidgets('a build with no entry of its own says so, and borrows nothing',
      (WidgetTester tester) async {
    // The defect he saw: a build whose number is not in the list used to show
    // the list anyway, under its own number.
    await answerVersion('1.3.38', '52');

    await tester.pumpWidget(const MaterialApp(home: WhatsNewPage()));
    await tester.pump();

    expect(find.text('1.3.38'), findsOneWidget);
    expect(find.text(Tr.t('لا توجد ملاحظات لهذا الإصدار.')), findsOneWidget);
    for (final String line in WhatsNewPage.notes.first.lines) {
      expect(find.text(Tr.t(line)), findsNothing,
          reason: 'an older release\'s news must not be shown as this one\'s');
    }
  });
}
