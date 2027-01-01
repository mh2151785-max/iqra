// The memorisation lesson, second design: three tracks on the first screen, a
// loop that teaches instead of a tap, a hint that climbs, production before
// recognition, weak words he can clear, and a verse set for reading.
// Mockups only - nothing here is wired into the app.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/widgets.dart';

const double kW = 360;

/// The verse ink on a dark page: warm off-white, never pure white (owner, and
/// the research behind it - pure white on black is the harshest pair there is).
const Color kWarmInk = Color(0xFFF1EADF);

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

String ayahText = '';

/// Every number on these frames comes from the app's one formatter, so the
/// language decides the digits - the defect he caught was a literal «٣» beside
/// a literal «7» in the same sentence.
String n(int v) => Settings.instance.n(v);
List<String> ayahWords() =>
    ayahText.replaceAll('\n', ' ').split(' ').where((String w) => w.isNotEmpty).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IqraNaskh',
        <String>['packages/iqra_theme/fonts/IqraNaskh-Regular.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
        .load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    final Ayah? a = await Content.instance.ayahAt(67, 1);
    ayahText = a?.text.replaceAll('\n', ' ') ??
        'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ';
  });

  Future<void> shot(WidgetTester tester, String name, Widget screen,
      {bool dark = false}) async {
    tester.view.physicalSize = const Size(kW * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 12 * 3);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark
            ? IqraTheme.dark(tone: IqraPageTone.night)
            : IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: Tr.dir,
          child: w ?? const SizedBox.shrink(),
        ),
        home: screen,
      ),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/hifz3-$name${dark ? '-dark' : ''}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT /downloads/hifz3-$name${dark ? '-dark' : ''}.png');
    });
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('lesson frames ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      await shot(tester, '1-day', const _Day(), dark: dark);
      await shot(tester, '2-loop', const _Loop(), dark: dark);
      await shot(tester, '3-recall', const _Recall(), dark: dark);
      await shot(tester, '4-test', const _Test(), dark: dark);
      await shot(tester, '5-result', const _Result(), dark: dark);
      await shot(tester, '6-repeat', const _Repeat(), dark: dark);
    });
  }
}

// ------------------------------------------------------------------ pieces

class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.step,
    required this.child,
    required this.action,
    this.secondary,
    this.caption,
  });

  final String title;
  final int step;
  final Widget child;
  final Widget action;
  final Widget? secondary;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.arrow_forward, size: 20, color: p.inkSecondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title,
                        style: t.titleSmall?.copyWith(color: p.inkSecondary)),
                  ),
                  for (int i = 0; i < 4; i++)
                    Container(
                      width: i == step ? 20 : 7,
                      height: 7,
                      margin: const EdgeInsets.only(left: 5),
                      decoration: BoxDecoration(
                        color: i <= step ? p.accent : p.hairline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(child: child),
              const SizedBox(height: 12),
              action,
              if (secondary != null) ...<Widget>[
                const SizedBox(height: 4),
                Center(child: secondary),
              ],
              if (caption != null) ...<Widget>[
                const SizedBox(height: 6),
                Center(
                  child: Text(caption!,
                      style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Primary extends StatelessWidget {
  const _Primary(this.label, {this.icon, this.on = true});
  final String label;
  final IconData? icon;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        onPressed: on ? () {} : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[Icon(icon, size: 20), const SizedBox(width: 8)],
            Text(label),
          ],
        ),
      ),
    );
  }
}

Widget _quiet(BuildContext context, String label, {IconData? icon}) {
  final p = context.midad;
  final TextTheme t = Theme.of(context).textTheme;
  return TextButton(
    onPressed: () {},
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: p.inkSecondary),
          const SizedBox(width: 6),
        ],
        Text(label, style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
      ],
    ),
  );
}

/// The verse. 27 sp, line height 1.95, regular weight, and it wraps rather
/// than shrinks: the marks are the first thing a fixed box clips.
Widget _ayah(
  BuildContext context, {
  int lit = -1,
  int shown = -1,
  Set<int> marked = const <int>{},
  bool dark = false,
}) {
  final p = context.midad;
  final List<String> words = ayahWords();
  return RichText(
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    text: TextSpan(
      style: TextStyle(
        fontFamily: 'UthmanicHafs',
        fontSize: 27,
        height: 1.95,
        fontWeight: FontWeight.w400,
        color: dark ? kWarmInk : p.ink,
      ),
      children: <InlineSpan>[
        for (int i = 0; i < words.length; i++)
          if (shown >= 0 && i >= shown)
            const TextSpan(text: '')
          else
            TextSpan(
              text: '${words[i]} ',
              style: marked.contains(i)
                  ? TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: p.warning,
                      decorationThickness: 2.2,
                      backgroundColor: p.warningContainer.withAlpha(45))
                  : i == lit
                      ? TextStyle(
                          backgroundColor: p.accentContainer,
                          color: p.onAccentContainer)
                      : null,
            ),
      ],
    ),
  );
}

/// The faint lines that stand in for the hidden verse. Their number is the
/// verse's own line count: the shape of the page is part of what he remembers.
Widget _ghostLines(BuildContext context, int lines) {
  final p = context.midad;
  return Column(
    children: <Widget>[
      for (int i = 0; i < lines; i++)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: FractionallySizedBox(
            widthFactor: i == lines - 1 ? 0.62 : (i.isEven ? 0.92 : 1.0),
            child: Container(
              height: 13,
              decoration: BoxDecoration(
                color: p.surfaceSunken,
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),
    ],
  );
}

// ---------------------------------------------------------------- 1. the day

class _Day extends StatelessWidget {
  const _Day();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'الحفظ',
      step: 0,
      action: const _Primary('ابدأ الدرس الجديد', icon: Icons.play_arrow_rounded),
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          Text('عمل اليوم', style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 10),
          // Track one: the new lesson, and it is the biggest thing here.
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.accentContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('جديد',
                          style: t.bodySmall?.copyWith(color: p.onAccentContainer)),
                    ),
                    const SizedBox(width: 8),
                    Text('سورة الملك · الآية ١',
                        style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                  ],
                ),
                const SizedBox(height: 10),
                _ayah(context),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Track two: the last lessons, revised every day.
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.history_rounded, size: 18, color: p.inkSecondary),
                    const SizedBox(width: 8),
                    Text('مراجعة الدروس الأخيرة',
                        style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                    const Spacer(),
                    Text(Tr.t('{n} دروس', <String, String>{'n': n(3)}),
                        style: t.bodyMedium),
                  ],
                ),
                const SizedBox(height: 10),
                for (final String l in <String>[
                  '${Tr.t('الملك')} ${n(2)} – ${n(3)}',
                  '${Tr.t('الملك')} ${n(4)} – ${n(5)}',
                  '${Tr.t('القلم')} ${n(1)} – ${n(2)}',
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              color: p.accent, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 10),
                        Text(l, style: t.bodyLarge),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Track three: the older material, on rotation.
          IqraCard(
            color: p.surfaceSunken,
            child: Row(
              children: <Widget>[
                Icon(Icons.autorenew_rounded, size: 18, color: p.inkSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('مراجعة قديمة',
                          style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                      const SizedBox(height: 4),
                      Text('التالي: البقرة ٢٥٥', style: t.bodyLarge),
                    ],
                  ),
                ),
                Text(Tr.t('{n} في الدوران', <String, String>{'n': n(5)}),
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text('نحو ربع ساعة لليوم كله',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 2. loop

class _Loop extends StatelessWidget {
  const _Loop();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return _Frame(
      title: 'اسمع وأعد',
      step: 1,
      action: const _Primary('انتهيت من التكرار', icon: Icons.check_rounded),
      secondary: _quiet(context, 'أخفِ الآية', icon: Icons.visibility_off_outlined),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: IqraCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Align(
                alignment: const Alignment(0, -0.2),
                child: _ayah(context, lit: 3,
                    dark: Theme.of(context).brightness == Brightness.dark),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // One loop, set by him: play, a pause as long as the ayah took, again.
          IqraCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration:
                      BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                  child: Icon(Icons.pause_rounded, color: cs.onPrimary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('يعيدها لك ثلاث مرات',
                          style: t.bodyMedium?.copyWith(color: p.ink)),
                      const SizedBox(height: 2),
                      Text('بعد كل مرة وقفة بقدرها',
                          style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.surfaceSunken,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${n(0)}٫${n(75)}×', style: t.bodyMedium),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              for (int i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Container(
                    width: 26,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == 0 ? p.accent : p.hairline,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              const Spacer(),
              Text(Tr.t('الدورة {a} من {b}', <String, String>{'a': n(1), 'b': n(3)}),
                  style: t.bodySmall?.copyWith(color: p.inkSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 3. recall

class _Recall extends StatelessWidget {
  const _Recall();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'قلها من حفظك',
      step: 2,
      action: const _Primary('كلمة واحدة', icon: Icons.lightbulb_outline),
      secondary: _quiet(context, 'أظهر الآية', icon: Icons.visibility_outlined),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // No surah name and no ayah number: they are a hint too.
          Text('الآية التي حفظتها الآن',
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          Expanded(
            child: IqraCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 60),
                  _ghostLines(context, 3),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.lightbulb_outline, size: 18, color: p.warning),
                        const SizedBox(width: 8),
                        Text('تبدأ بـ',
                            style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                        const SizedBox(width: 6),
                        Text(ayahWords().first,
                            style: TextStyle(
                                fontFamily: 'UthmanicHafs',
                                fontSize: 22,
                                color: p.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('أخذت تلميحًا واحدًا، ويُحسب في نتيجتك',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 4. test

class _Test extends StatelessWidget {
  const _Test();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'اختبر نفسك',
      step: 3,
      action: const _Primary('أكملت الآية', icon: Icons.mic_none_rounded),
      secondary: _quiet(context, 'أظهر الآية وأقارن'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('قلها بصوتك من أولها، والباقي من حفظك',
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          Expanded(
            child: IqraCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 54),
                  // Production, not recognition: the opening only.
                  Text(
                    '${ayahWords().take(3).join(' ')} …',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'UthmanicHafs',
                      fontSize: 27,
                      height: 1.95,
                      fontWeight: FontWeight.w400,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? kWarmInk
                          : p.ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _ghostLines(context, 2),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('ثم تظهر الآية، وتعلّم منها ما أخطأت فيه',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 5. result

class _Result extends StatelessWidget {
  const _Result();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'النتيجة',
      step: 3,
      // One action, chosen by the outcome: he missed, so the repeat is the way
      // on. «تم» is still there, and it is plainly the smaller thing.
      action: const _Primary('أعد ما أخطأت فيه', icon: Icons.replay_rounded),
      secondary: _quiet(context, 'تم، سجّل المراجعة'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Spacer(),
          Text('ما أخطأت فيه',
              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          const SizedBox(height: 10),
          // The verse with his own marks on it, and a way to take one back.
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: _ayah(context,
                marked: <int>{4, 6},
                dark: Theme.of(context).brightness == Brightness.dark),
          ),
          const SizedBox(height: 12),
          for (final String w in <String>['وَهُوَ', 'كُلِّ'])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IqraCard(
                color: p.surfaceSunken,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: <Widget>[
                    Text(w,
                        style: TextStyle(
                            fontFamily: 'UthmanicHafs', fontSize: 22, color: p.ink)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {},
                      child: Text('ليست غلطة',
                          style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          IqraCard(
            color: p.surfaceSunken,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Icon(Icons.event_repeat_outlined, size: 18, color: p.inkSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      Tr.t('المراجعة غدًا، ثم بعد {list} يومًا',
                          <String, String>{
                            'list': <int>[3, 7, 14, 30].map(n).join(' و'),
                          }),
                      style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(Tr.t('تلميح واحد، وكلمتان تحتاجان إعادة'),
              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          const Spacer(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 6. repeat

class _Repeat extends StatelessWidget {
  const _Repeat();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'أعد ما أخطأت فيه',
      step: 3,
      action: const _Primary('تحقق', icon: Icons.check_rounded, on: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('ضع الكلمة التي أخطأت فيها في مكانها',
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            child: RichText(
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'UthmanicHafs',
                  fontSize: 27,
                  height: 1.95,
                  fontWeight: FontWeight.w400,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? kWarmInk
                      : p.ink,
                ),
                children: <InlineSpan>[
                  for (int i = 0; i < ayahWords().length; i++)
                    if (i == 4)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          width: 58,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: p.surfaceSunken,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      )
                    else
                      TextSpan(text: '${ayahWords()[i]} '),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('الكلمة الناقصة',
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.surfaceRaised,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('وَهُوَ',
                          style: TextStyle(
                              fontFamily: 'UthmanicHafs',
                              fontSize: 21,
                              color: p.ink)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Center(
            child: Text('الكلمة التي علّمتها بنفسك',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}
