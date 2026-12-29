// The dhikr sheet draws no empty choice.
//
// He opened it on the tasbih with «بدون ذكر» selected and found a second filled
// chip under it with nothing in it. The list drew the selected custom dhikr
// whenever `tasbihDhikr` was not one of the presets - and an empty string is not
// one of the presets, so with nothing chosen it drew a selected pill whose label
// was ''. With no dhikr the sheet opens on «بدون ذكر» and goes straight into the
// adhkar, and nothing empty is ever drawn as a choice.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/adhkar_page.dart';
import 'package:iqra/ui/widgets.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.instance.compute();
  });

  Future<void> openSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const TasbihPage(),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('الذكر والهدف'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Only the pills inside the sheet: the screen behind it has its own row.
  List<IqraPill> pills(WidgetTester tester) => tester
      .widgetList<IqraPill>(find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(IqraPill)))
      .toList();

  /// The dhikr choices alone. The sheet also carries the target row and the
  /// counter's shape row, and a shape is marked the same way a dhikr is -
  /// counting every marked pill made a second group look like a second dhikr.
  List<IqraPill> dhikrPills(WidgetTester tester) => tester
      .widgetList<IqraPill>(find.descendant(
          of: find.byKey(const ValueKey<String>('tasbih-dhikr-choices')),
          matching: find.byType(IqraPill)))
      .toList();

  testWidgets('with no dhikr chosen the sheet draws nothing empty',
      (WidgetTester tester) async {
    await Settings.instance.setTasbih('', 0, 0);
    await openSheet(tester);
    final List<IqraPill> all = pills(tester);
    expect(all, isNotEmpty, reason: 'the sheet did not open');
    for (final IqraPill p in all) {
      expect(p.label.trim(), isNotEmpty,
          reason: 'a choice with no label is drawn in the list');
    }
    // The target row is a second set of pills; this asks only about the
    // dhikr choices: «بدون ذكر» is the one marked, and nothing else in the
    // dhikr list is.
    final IqraPill none = all.firstWhere((IqraPill p) => p.label == 'بدون ذكر');
    expect(none.selected, isTrue);
    final List<IqraPill> dhikrSelected =
        dhikrPills(tester).where((IqraPill p) => p.selected).toList();
    expect(dhikrSelected.length, 1,
        reason: 'exactly one dhikr choice is marked, not a blank one beside it');
    expect(dhikrSelected.single.label, 'بدون ذكر');
  });

  testWidgets('a dhikr of his own shows as the one selected chip',
      (WidgetTester tester) async {
    await Settings.instance.setTasbih('ذكري الخاص', 0, 0);
    await openSheet(tester);
    final List<IqraPill> all = pills(tester);
    for (final IqraPill p in all) {
      expect(p.label.trim(), isNotEmpty);
    }
    final List<IqraPill> dhikrSelected =
        dhikrPills(tester).where((IqraPill p) => p.selected).toList();
    expect(dhikrSelected.length, 1);
    expect(dhikrSelected.single.label, 'ذكري الخاص');
    // The presets are still there, unselected.
    expect(all.where((IqraPill p) => p.label == 'سبحان الله').length, 1);
  });
}
