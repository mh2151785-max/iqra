// Variant A, open state: what the chevron opens, at 1:1.
//
// The owner picked study A and asked for one thing: the arrow has to be what
// tells the user there is something inside. This renders the closed row and
// the open row in one frame, then the chevron treatments side by side so he
// can judge the affordance rather than read a description of it.
//
// A render for a decision, not the app: nothing here is wired to settings.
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

const List<(String, IconData)> _choices = <(String, IconData)>[
  ('أذان', Icons.volume_up_outlined),
  ('هزاز', Icons.vibration),
  ('صامت', Icons.notifications_off_outlined),
];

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

  for (final String frame in <String>['open', 'chevron']) {
    testWidgets('frame $frame', (WidgetTester tester) async {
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
          home: Material(
            child: frame == 'open' ? const _OpenFrame() : const _ChevronFrame(),
          ),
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
        File('$_out/prayer-a-$frame.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
      });
      // ignore: avoid_print
      print('FRAME $_out/prayer-a-$frame.png');
    });
  }
}

Widget _caption(BuildContext c, String s) => Padding(
      padding: const EdgeInsets.only(right: 2, bottom: 6),
      child: Text(s,
          style: Theme.of(c).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: c.midad.inkTertiary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
    );

Widget _card(BuildContext c, List<Widget> children) => Container(
      decoration: BoxDecoration(
        color: c.midad.surface,
        borderRadius: BorderRadius.circular(IqraRadius.rMd),
        border: Border.all(color: c.midad.hairline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(children: children),
    );

class _OpenFrame extends StatelessWidget {
  const _OpenFrame();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Color gold = IqraPageColors.gold(false);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
                Text('القاهرة، مصر',
                    style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 16, color: p.inkSecondary),
              ],
            ),
            const SizedBox(height: 14),
            _caption(context, 'مغلق'),
            _card(context, <Widget>[
              _StudyRow(row: _rows[0], gold: gold),
              _StudyRow(row: _rows[2], gold: gold),
              _StudyRow(row: _rows[5], gold: gold, last: true),
            ]),
            const SizedBox(height: 16),
            _caption(context, 'مفتوح'),
            _card(context, <Widget>[
              _StudyRow(row: _rows[0], gold: gold),
              _StudyRow(row: _rows[2], gold: gold, open: true),
              _Choices(gold: gold, current: 'هزاز'),
              _StudyRow(row: _rows[5], gold: gold, last: true),
            ]),
            const SizedBox(height: 14),
            Text(
              'الحبة المفتوحة يعلوها سهم لأعلى، وتحتها الاختيارات الثلاثة، والمختار منها بإطار ذهبي وعلامة صح.',
              style: t.bodySmall?.copyWith(
                  fontSize: 11, height: 1.5, color: p.inkTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The three choices, opened under the row.
class _Choices extends StatelessWidget {
  const _Choices({required this.gold, required this.current});
  final Color gold;
  final String current;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        children: <Widget>[
          for (final (String label, IconData icon) in _choices)
            _ChoiceTile(label: label, icon: icon, gold: gold,
                selected: label == current),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.gold,
    required this.selected,
  });
  final String label;
  final IconData icon;
  final Color gold;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? Theme.of(context).colorScheme.surface : null,
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
        border: Border.all(
          color: selected ? gold.withOpacity(0.45) : Colors.transparent,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 17, color: selected ? gold : p.inkSecondary),
          const SizedBox(width: 8),
          Text(label,
              style: t.bodyMedium?.copyWith(
                color: selected ? p.ink : p.inkSecondary,
                fontWeight: selected ? FontWeight.w600 : null,
              )),
          const Spacer(),
          if (selected) Icon(Icons.check, size: 18, color: gold),
        ],
      ),
    );
  }
}

/// Chevron treatments, side by side.
class _ChevronFrame extends StatelessWidget {
  const _ChevronFrame();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Color gold = IqraPageColors.gold(false);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: <Widget>[
            Text('السهم داخل الحبة', style: t.headlineSmall),
            const SizedBox(height: 4),
            Text('أربع معالجات للسهم نفسه. الحبة نفسها لم تتغير.',
                style: t.bodySmall?.copyWith(color: p.inkSecondary)),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(child: _Cell(label: 'سهم عادي', child: _Pill(gold: gold, ink: p.ink))),
                const SizedBox(width: 10),
                Expanded(child: _Cell(label: 'سهم ذهبي', child: _Pill(gold: gold, ink: p.ink, chevron: _Chevron.gold))),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(child: _Cell(label: 'سهم في دائرة', child: _Pill(gold: gold, ink: p.ink, chevron: _Chevron.disc))),
                const SizedBox(width: 10),
                Expanded(child: _Cell(label: 'سهم بعد فاصل', child: _Pill(gold: gold, ink: p.ink, chevron: _Chevron.divider))),
              ],
            ),
            const SizedBox(height: 26),
            Text('المفتوح', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _card(context, <Widget>[
              _StudyRow(row: _rows[2], gold: gold, open: true,
                  chevron: _Chevron.disc),
              _Choices(gold: gold, current: 'هزاز'),
            ]),
            const SizedBox(height: 26),
            Text('المفتوح بالسهم العادي، للمقارنة',
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _card(context, <Widget>[
              _StudyRow(row: _rows[2], gold: gold, open: true),
              _Choices(gold: gold, current: 'هزاز'),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        child,
        const SizedBox(height: 6),
        Text(label,
            style: t.bodySmall?.copyWith(fontSize: 11, color: p.inkTertiary)),
      ],
    );
  }
}

enum _Chevron { plain, gold, disc, divider }

/// A: one pill, icon, word, chevron.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.gold,
    required this.ink,
    this.chevron = _Chevron.plain,
    this.open = false,
  });
  final Color gold;
  final Color ink;
  final _Chevron chevron;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Widget arrow = Icon(
      open ? Icons.expand_less : Icons.expand_more,
      size: 16,
      color: switch (chevron) {
        _Chevron.gold => gold,
        _Chevron.disc || _Chevron.divider => p.inkSecondary,
        _Chevron.plain => p.inkTertiary,
      },
    );
    final Widget tail = switch (chevron) {
      _Chevron.disc => Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.surface,
            border: Border.all(color: p.hairline),
          ),
          child: arrow,
        ),
      _Chevron.divider => Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(width: 1, height: 16, color: p.hairline),
            const SizedBox(width: 6),
            arrow,
          ],
        ),
      _ => arrow,
    };
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: open ? gold.withOpacity(0.5) : p.hairline,
        ),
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
          const SizedBox(width: 4),
          tail,
        ],
      ),
    );
  }
}

class _StudyRow extends StatelessWidget {
  const _StudyRow({
    required this.row,
    required this.gold,
    this.last = false,
    this.open = false,
    this.chevron = _Chevron.plain,
  });
  final _Row row;
  final Color gold;
  final bool last;
  final bool open;
  final _Chevron chevron;

  Color _ink(IqraPalette p) => switch (row.mark) {
        1 => p.inkTertiary,
        2 => p.prayerNext,
        _ => p.ink,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final Color ink = _ink(p);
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
          else
            _Pill(gold: gold, ink: ink, chevron: chevron, open: open),
        ],
      ),
    );
  }
}
