// Three design studies for the prayer list's notification controls, at 1:1.
//
// The owner's complaint: three full-width chips per prayer, repeated fifteen
// times down the screen, all looking alike at a glance, eating half the row.
// Each study below is a different answer, not a different tint:
//
//   A. one pill per row (icon + word + chevron) and a "for every prayer"
//      segmented strip above the list;
//   B. no button shape at all: the mode is a coloured word with a small icon
//      under the time, and the trailing column is the tap target;
//   C. one round icon button per row, filled or ringed by mode, with a single
//      "set them all" action above the list.
//
// These are renders for a decision, not the app: nothing here is wired to
// settings, and the app itself is unchanged.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/widgets.dart';

const String _out = '/downloads/prayer-design';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

class _Row {
  const _Row(this.name, this.time, this.caption, this.mark);
  final String name;
  final String time;
  final String caption;
  final int mark; // 0 ordinary, 1 passed, 2 next, 3 no adhan
}

const List<_Row> _rows = <_Row>[
  _Row('الفجر', '٥:١٧ ص', 'انتهى', 1),
  _Row('الشروق', '٦:٠٠ ص', 'انتهى وقت الفجر', 3),
  _Row('الظهر', '١١:٠٧ ص', 'انتهى', 1),
  _Row('العصر', '٢:٤٠ م', 'انتهى', 1),
  _Row('المغرب', '٥:٠٣ م', 'لاحقًا', 2),
  _Row('العشاء', '٦:٢٦ م', 'لاحقًا', 0),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('IBMPlexSansArabic', <String>[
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
    Directory(_out).createSync(recursive: true);
  });

  for (final String variant in <String>['a', 'b', 'c']) {
    testWidgets('variant $variant', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
          home: Material(child: _Study(variant: variant)),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/prayer-$variant.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('FRAME $_out/prayer-$variant.png');
    });
  }
}

class _Study extends StatelessWidget {
  const _Study({required this.variant});
  final String variant;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Color gold = IqraPageColors.gold(false);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Text('الصلاة', style: t.headlineSmall),
                const Spacer(),
                Icon(Icons.tune, size: 22, color: p.inkSecondary),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Icon(Icons.place_outlined, size: 16, color: p.inkSecondary),
                const SizedBox(width: 4),
                Text('القاهرة، مصر', style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 16, color: p.inkSecondary),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 148,
              child: PrayerHero(
                label: 'الصلاة القادمة',
                name: 'المغرب',
                timeText: '٥:٠٣ م',
                progress: 0.72,
                ringText: '١:٠٨',
                metrics: const RingMetrics(diameter: 112, count: 22, unit: 10),
              ),
            ),
            const SizedBox(height: 12),
            if (variant == 'a') _AllStrip(variant: variant, gold: gold),
            if (variant == 'b') _AllStrip(variant: variant, gold: gold),
            if (variant == 'c') _AllButton(gold: gold),
            if (variant != 'c') const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(IqraRadius.rMd),
                border: Border.all(color: p.hairline),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < _rows.length; i++)
                    _StudyRow(row: _rows[i], variant: variant, gold: gold,
                        last: i == _rows.length - 1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "for every prayer" control: one segmented strip (variant a) or three
/// quiet text chips (variant b).
class _AllStrip extends StatelessWidget {
  const _AllStrip({required this.variant, required this.gold});
  final String variant;
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    if (variant == 'b') {
      return Row(
        children: <Widget>[
          Text('لكل الصلوات',
              style: t.bodySmall?.copyWith(color: p.inkSecondary)),
          const Spacer(),
          for (final (String label, IconData icon) in <(String, IconData)>[
            ('أذان', Icons.volume_up_outlined),
            ('هزاز', Icons.vibration),
            ('صامت', Icons.notifications_off_outlined),
          ]) ...<Widget>[
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {},
              icon: Icon(icon, size: 15, color: p.inkSecondary),
              label: Text(label,
                  style: t.bodySmall?.copyWith(color: p.inkSecondary)),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ],
      );
    }
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(width: 8),
          Text('لكل الصلوات',
              style: t.bodySmall?.copyWith(color: p.inkSecondary)),
          const Spacer(),
          for (final String label in <String>['أذان', 'هزاز', 'صامت']) ...<Widget>[
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: label == 'هزاز' ? p.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(IqraRadius.rSm),
                border: Border.all(
                  color: label == 'هزاز' ? p.hairline : Colors.transparent,
                ),
              ),
              child: Text(label,
                  style: t.bodySmall?.copyWith(
                    color: label == 'هزاز' ? p.ink : p.inkSecondary,
                    fontWeight: label == 'هزاز' ? FontWeight.w600 : null,
                  )),
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Variant c's single action.
class _AllButton extends StatelessWidget {
  const _AllButton({required this.gold});
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Row(
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(Icons.done_all, size: 16, color: gold),
          label: Text('ضبط كل الصلوات',
              style: t.bodySmall?.copyWith(color: gold)),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: gold.withOpacity(0.45)),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            minimumSize: const Size(0, 38),
          ),
        ),
        const Spacer(),
        Text('الصوت والاهتزاز',
            style: t.bodySmall?.copyWith(color: p.inkTertiary)),
      ],
    );
  }
}

class _StudyRow extends StatelessWidget {
  const _StudyRow({
    required this.row,
    required this.variant,
    required this.gold,
    required this.last,
  });
  final _Row row;
  final String variant;
  final Color gold;
  final bool last;

  Color _ink(IqraPalette p, ColorScheme cs) => switch (row.mark) {
        1 => p.inkTertiary,
        2 => p.prayerNext,
        _ => p.ink,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Color ink = _ink(p, Theme.of(context).colorScheme);
    final bool heavy = row.mark == 2;
    return Container(
      decoration: BoxDecoration(
        border: last ? null : Border(top: BorderSide(color: p.hairline)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(row.name,
                  style: t.bodyLarge?.copyWith(
                    color: ink,
                    fontWeight: heavy ? FontWeight.w600 : null,
                  )),
              const SizedBox(height: 2),
              Text(row.caption,
                  style: t.bodySmall?.copyWith(
                    color: row.mark == 3 ? p.inkDisabled : p.inkTertiary,
                  )),
            ],
          ),
          const Spacer(),
          Text(row.time,
              style: t.bodyLarge?.copyWith(
                color: ink,
                fontWeight: heavy ? FontWeight.w600 : null,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              )),
          const SizedBox(width: 12),
          if (row.mark == 3)
            const SizedBox(width: 104)
          else if (variant == 'a')
            _Pill(gold: gold, ink: ink)
          else if (variant == 'b')
            _CaptionMode(ink: ink, gold: gold)
          else
            _Disc(gold: gold),
        ],
      ),
    );
  }
}

/// A: one pill, icon, word, chevron.
class _Pill extends StatelessWidget {
  const _Pill({required this.gold, required this.ink});
  final Color gold;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.vibration, size: 15, color: gold),
          const SizedBox(width: 5),
          Text('هزاز',
              style: t.bodySmall?.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(width: 2),
          Icon(Icons.expand_more, size: 16, color: p.inkTertiary),
        ],
      ),
    );
  }
}

/// B: no button shape; a coloured word with its icon, under the time.
class _CaptionMode extends StatelessWidget {
  const _CaptionMode({required this.ink, required this.gold});
  final Color ink;
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: 104,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.vibration, size: 14, color: gold),
              const SizedBox(width: 4),
              Text('هزاز',
                  style: t.bodySmall?.copyWith(
                    color: gold,
                    fontWeight: FontWeight.w600,
                  )),
            ],
          ),
          const SizedBox(height: 1),
          Text('تغيير',
              style: t.bodySmall?.copyWith(
                fontSize: 10,
                color: p.inkTertiary,
              )),
        ],
      ),
    );
  }
}

/// C: one round icon button, ringed in gold for the adhan.
class _Disc extends StatelessWidget {
  const _Disc({required this.gold});
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.primaryContainer,
            border: Border.all(color: gold.withOpacity(0.55), width: 1.4),
          ),
          child: Icon(Icons.vibration,
              size: 19, color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(height: 2),
        Text('هزاز',
            style: t.bodySmall?.copyWith(fontSize: 10, color: p.inkTertiary)),
      ],
    );
  }
}
