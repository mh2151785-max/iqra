// The memorisation lesson, five frames, design pass: one big thing per screen,
// the rest stepping down from it, sized to a 360 dp phone.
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

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

String ayahText = '';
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
      File('/downloads/hifz2-$name${dark ? '-dark' : ''}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT /downloads/hifz2-$name${dark ? '-dark' : ''}.png');
    });
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('lesson frames ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      await shot(tester, '1-today', const _Today(), dark: dark);
      await shot(tester, '2-listen', const _Listen(), dark: dark);
      await shot(tester, '3-hidden', const _Hidden(), dark: dark);
      await shot(tester, '4-quiz', const _Quiz(), dark: dark);
      await shot(tester, '5-result', const _Result(), dark: dark);
    });
  }
}

// ------------------------------------------------------------------ pieces

/// The screen frame: a small header, then whatever the screen is about, with a
/// single pair of actions on the floor.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.step,
    required this.child,
    required this.action,
    this.secondary,
  });

  final String title;
  final int step;
  final Widget child;
  final Widget action;
  final Widget? secondary;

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
                        style: t.titleSmall?.copyWith(
                            color: p.inkSecondary, letterSpacing: 0.2)),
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
              const SizedBox(height: 18),
              Expanded(child: child),
              const SizedBox(height: 14),
              action,
              if (secondary != null) ...<Widget>[
                const SizedBox(height: 4),
                Center(child: secondary),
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

/// The ayah, with the word being read lit, or with gaps in place of words.
Widget _ayah(
  BuildContext context, {
  int lit = -1,
  List<int> blank = const <int>[],
  Map<int, int> placed = const <int, int>{},
  double size = 28,
}) {
  final p = context.midad;
  final List<String> words = ayahWords();
  return RichText(
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    text: TextSpan(
      style: TextStyle(
          fontFamily: 'UthmanicHafs', fontSize: size, height: 2.05, color: p.ink),
      children: <InlineSpan>[
        for (int i = 0; i < words.length; i++)
          if (blank.contains(i))
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 58,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: placed.containsKey(i) ? p.accentContainer : p.surfaceSunken,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: placed.containsKey(i)
                    ? Text(words[i],
                        style: TextStyle(
                            fontFamily: 'UthmanicHafs',
                            fontSize: 19,
                            color: p.onAccentContainer))
                    : const SizedBox.shrink(),
              ),
            )
          else
            TextSpan(
              text: '${words[i]} ',
              style: i == lit
                  ? TextStyle(
                      backgroundColor: p.accentContainer,
                      color: p.onAccentContainer)
                  : null,
            ),
      ],
    ),
  );
}

// ------------------------------------------------------------- 1. today

class _Today extends StatelessWidget {
  const _Today();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'الحفظ',
      step: 0,
      action: const _Primary('ابدأ الدرس', icon: Icons.play_arrow_rounded),
      secondary: _quiet(context, 'اسمع الآية أولًا'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('درس اليوم', style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 6),
          // The one big thing on this screen: what he is memorising.
          Text('سورة الملك', style: t.displaySmall?.copyWith(height: 1.15)),
          const SizedBox(height: 4),
          Text('الآية ١',
              style: t.headlineSmall?.copyWith(color: p.accent, height: 1.2)),
          const SizedBox(height: 18),
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: _ayah(context),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              for (final List<String> s in <List<String>>[
                <String>['١', 'اسمع'],
                <String>['٢', 'أعد'],
                <String>['٣', 'أخفِ'],
                <String>['٤', 'اختبر'],
              ])
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.surfaceSunken,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(s[0], style: t.bodySmall),
                      ),
                      const SizedBox(height: 6),
                      Text(s[1],
                          style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('نحو أربع دقائق',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
          const Spacer(),
          IqraCard(
            color: p.surfaceSunken,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('في سورة الملك',
                        style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                    const Spacer(),
                    Text('٤ من ٣٠ آية',
                        style: t.bodyMedium?.copyWith(color: p.ink)),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: 4 / 30,
                    minHeight: 6,
                    backgroundColor: p.hairline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- 2. listen

class _Listen extends StatelessWidget {
  const _Listen();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return _Frame(
      title: 'اسمع وأعد',
      step: 1,
      action: const _Primary('أعدت معه', icon: Icons.repeat_rounded),
      secondary: _quiet(context, 'أخفِ الآية', icon: Icons.visibility_off_outlined),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('اقرأها معه حتى تثبت',
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          // The ayah is the screen. Everything else steps down from it.
          Expanded(
            child: IqraCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Align(
                alignment: const Alignment(0, -0.25),
                child: _ayah(context, lit: 3, size: 29)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                child: Icon(Icons.pause_rounded, color: cs.onPrimary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('يقف عند كل كلمة',
                    style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
              ),
              // The count is the second-biggest thing here.
              Text('٢ / ٣', style: t.titleLarge?.copyWith(color: p.accent)),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('الكلمة المضيئة هي التي تُقرأ الآن',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- 3. hidden

class _Hidden extends StatelessWidget {
  const _Hidden();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'اقرأ من حفظك',
      step: 2,
      action: const _Primary('أظهر الآية', icon: Icons.visibility_outlined),
      secondary: _quiet(context, 'اسمعها مرة أخرى', icon: Icons.replay_rounded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('قلها من حفظك، ثم قارن',
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          // The verse area holds the whole screen: the cover, the hint and the
          // words he already knows sit together, so nothing is abandoned.
          Expanded(
            child: IqraCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.visibility_off_outlined,
                        size: 22, color: p.inkTertiary),
                  ),
                  const SizedBox(height: 14),
                  Text('الآية مخفية', style: t.titleMedium),
                  const SizedBox(height: 6),
                  Text('ثمان كلمات',
                      style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                  const SizedBox(height: 26),
                  for (final double w in <double>[0.86, 0.94, 0.72])
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: FractionallySizedBox(
                        widthFactor: w,
                        child: Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: p.surfaceSunken,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 26),
                  // The hint belongs to the verse area, not to a strip of its own.
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- 4. quiz

class _Quiz extends StatelessWidget {
  const _Quiz();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'اختبر نفسك',
      step: 3,
      action: const _Primary('تحقق من إجابتي', icon: Icons.check_rounded, on: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('ضع كل كلمة في مكانها',
                  style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
              const Spacer(),
              Text('١ من ٣', style: t.titleMedium?.copyWith(color: p.accent)),
            ],
          ),
          const SizedBox(height: 14),
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            child: _ayah(context,
                blank: const <int>[2, 4, 6],
                placed: const <int, int>{2: 2},
                size: 29),
          ),
          const SizedBox(height: 18),
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('الكلمات الناقصة',
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    for (final String w in <String>[
                      for (final int i in <int>[6, 4]) ayahWords()[i],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 12),
                          decoration: BoxDecoration(
                            color: p.surfaceRaised,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(w,
                              style: TextStyle(
                                  fontFamily: 'UthmanicHafs',
                                  fontSize: 21,
                                  color: p.ink)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 12),
          Center(
            child: Text('اضغط الكلمة ثم مكانها',
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- 5. result

class _Result extends StatelessWidget {
  const _Result();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return _Frame(
      title: 'النتيجة',
      step: 3,
      action: const _Primary('أعد ما أخطأت فيه', icon: Icons.replay_rounded),
      secondary: _quiet(context, 'تم، سجّل المراجعة'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Spacer(flex: 2),
          // One number, and it is the screen.
          Center(
            child: RichText(
              textDirection: TextDirection.rtl,
              text: TextSpan(
                style: (t.displayLarge ?? const TextStyle())
                    .copyWith(fontSize: 72, height: 1.0, color: p.ink),
                children: <TextSpan>[
                  TextSpan(text: '٢', style: TextStyle(color: p.accent)),
                  TextSpan(
                      text: ' / ٣',
                      style: TextStyle(
                          fontSize: 40, color: p.inkTertiary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('كلمة واحدة تحتاج إعادة',
                style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          ),
          const SizedBox(height: 26),
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('ما أخطأت فيه',
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Icon(Icons.close_rounded, size: 18, color: p.error),
                    const SizedBox(width: 10),
                    Text('وَهُوَ عَلَىٰ',
                        style: TextStyle(
                            fontFamily: 'UthmanicHafs', fontSize: 26, color: p.ink)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IqraCard(
            color: p.surfaceSunken,
            child: Row(
              children: <Widget>[
                Icon(Icons.event_repeat_outlined, size: 18, color: p.inkSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('المراجعة بعد ثلاثة أيام',
                      style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                ),
              ],
            ),
          ),
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}
