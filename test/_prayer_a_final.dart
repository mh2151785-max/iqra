// Variant A, corrected: gold pulled back to one small mark, الشروق filled.
//
// Two corrections from the owner:
//   1. gold is an accent, not a surface, ring, hairline or container. It now
//      appears once: the icon of the selected mode inside the open panel.
//      Selection reads from the navy fill, the weight and a check in ordinary
//      ink. The pill's icon, the pill's border and the disc chevron are ink.
//   2. the empty trailing slot on الشروق gets «لا أذان» in the same slot as the
//      pill, secondary ink, same small type, no shape and no grey.
//
// One frame: closed list above, open row below.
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
  const _Row(this.name, this.time, this.caption, this.mark, this.mode);
  final String name;
  final String time;
  final String caption;
  final int mark; // 0 ordinary, 1 passed, 2 next, 3 no adhan
  final String? mode;
}

const List<_Row> _rows = <_Row>[
  _Row('الفجر', '٥:١٧ ص', 'انتهى', 1, 'هزاز'),
  _Row('الشروق', '٦:٠٠ ص', 'انتهى وقت الفجر', 3, null),
  _Row('الظهر', '١١:٠٧ ص', 'انتهى', 1, 'هزاز'),
  _Row('العشاء', '٦:٢٦ م', 'لاحقًا', 0, 'صامت'),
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

  testWidgets('frame final', (WidgetTester tester) async {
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
        home: const Material(child: _Frame()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/prayer-a-final.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
    });
    // ignore: avoid_print
    print('FRAME $_out/prayer-a-final.png');
  });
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

class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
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
              for (int i = 0; i < _rows.length; i++)
                _StudyRow(row: _rows[i], last: i == _rows.length - 1),
            ]),
            const SizedBox(height: 16),
            _caption(context, 'مفتوح'),
            _card(context, <Widget>[
              _StudyRow(row: _rows[0]),
              _StudyRow(row: _rows[2], open: true),
              _Choices(current: 'هزاز'),
              _StudyRow(row: _rows[3], last: true),
            ]),
            const SizedBox(height: 14),
            Text(
              'الحبة المفتوحة يعلوها سهم لأعلى وإطارها أزرق، وتحتها الاختيارات الثلاثة: المختار منها على تعبئة زرقاء باهتة بخط أثقل وعلامة صح بالحبر العادي، وأيقونته وحدها ذهبية.',
              style: t.bodySmall?.copyWith(
                  fontSize: 11, height: 1.5, color: p.inkTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices({required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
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
            _ChoiceTile(label: label, icon: icon, selected: label == current),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
  });
  final String label;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? cs.primaryContainer : null,
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon,
              size: 17,
              color: selected ? IqraPageColors.gold(false) : p.inkSecondary),
          const SizedBox(width: 8),
          Text(label,
              style: t.bodyMedium?.copyWith(
                color: selected ? p.ink : p.inkSecondary,
                fontWeight: selected ? FontWeight.w600 : null,
              )),
          const Spacer(),
          if (selected) Icon(Icons.check, size: 18, color: p.ink),
        ],
      ),
    );
  }
}

/// The trailing slot, one width for every row, so the pills and «لا أذان»
/// line up in a column instead of drifting with the word inside them.
const double _slot = 96;

class _Pill extends StatelessWidget {
  const _Pill({required this.mode, this.open = false});
  final String mode;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final IconData icon = switch (mode) {
      'أذان' => Icons.volume_up_outlined,
      'صامت' => Icons.notifications_off_outlined,
      _ => Icons.vibration,
    };
    return SizedBox(
      width: _slot,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: p.surfaceSunken,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: open ? cs.primary.withOpacity(0.45) : p.hairline,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 15, color: p.inkSecondary),
            const SizedBox(width: 5),
            Text(mode,
                style: t.bodySmall?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w600,
                )),
            const Spacer(),
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: open ? cs.primaryContainer : p.surface,
                border: Border.all(color: p.hairline),
              ),
              child: Icon(
                open ? Icons.expand_less : Icons.expand_more,
                size: 16,
                color: open ? cs.primary : p.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الشروق: no adhan, so the slot says so instead of standing empty.
class _NoAdhan extends StatelessWidget {
  const _NoAdhan();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: _slot,
      child: Text(
        'لا أذان',
        textAlign: TextAlign.center,
        style: t.bodySmall?.copyWith(color: p.inkSecondary),
      ),
    );
  }
}

class _StudyRow extends StatelessWidget {
  const _StudyRow({required this.row, this.last = false, this.open = false});
  final _Row row;
  final bool last;
  final bool open;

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
                    color: row.mark == 3 ? p.inkTertiary : p.inkTertiary,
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
          if (row.mode == null)
            const _NoAdhan()
          else
            _Pill(mode: row.mode!, open: open),
        ],
      ),
    );
  }
}
