// Juz and hizb: the mushaf's own divisions, from the database's `divisions`
// table, each one opening the reader at its first ayah. A hizb is four hizb
// quarters taken from the same table, so nothing here is a computed guess.
import 'package:flutter/material.dart';
import '../core/strings.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import '../data/content.dart';
import 'quran_page.dart' show openReader, surahNameFor;
import 'widgets.dart';
import 'direction.dart';

class DivisionsPage extends StatelessWidget {
  const DivisionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(Tr.t('الأجزاء والأحزاب')),
          bottom: TabBar(
            tabs: <Widget>[Tab(text: Tr.t('الأجزاء')), Tab(text: Tr.t('الأحزاب'))],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            DivisionList(kind: 'juz', label: Tr.t('الجزء')),
            DivisionList(kind: 'hizb', label: Tr.t('الحزب')),
          ],
        ),
      ),
    );
  }
}

class DivisionList extends StatefulWidget {
  const DivisionList({super.key, required this.kind, required this.label});
  final String kind;
  final String label;

  @override
  State<DivisionList> createState() => _DivisionListState();
}

class _DivisionListState extends State<DivisionList> {
  late final Future<List<Division>> _future = _load();

  Future<List<Division>> _load() async {
    if (widget.kind != 'hizb') return Content.instance.divisions(widget.kind);
    // A hizb is four hizb quarters from the same table: quarter 1 starts hizb 1,
    // quarter 5 starts hizb 2, and the ayah count is the four quarters' own sum.
    final quarters = await Content.instance.divisions('hizb_quarter');
    final out = <Division>[];
    for (int q = 0; q + 3 < quarters.length; q += 4) {
      final first = quarters[q];
      final last = quarters[q + 3];
      int total = 0;
      for (int k = q; k < q + 4; k++) {
        total += quarters[k].ayahCount;
      }
      out.add(Division(
        kind: 'hizb',
        index: out.length + 1,
        startSurah: first.startSurah,
        startAyah: first.startAyah,
        endSurah: last.endSurah,
        endAyah: last.endAyah,
        ayahCount: total,
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    return FutureBuilder<List<Division>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? const <Division>[];
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.grid_view_outlined,
            title: Tr.t('التقسيمات غير متاحة'),
            message: Tr.t('لم تُثبَّت بيانات المصحف على هذا الجهاز.'),
          );
        }
        return ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: p.hairline),
          itemBuilder: (context, i) {
            final d = list[i];
            return ListTile(
              onTap: () =>
                  openReader(context, surah: d.startSurah, ayah: d.startAyah),
              leading: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surfaceSunken,
                  borderRadius: BorderRadius.circular(IqraRadius.rSm),
                ),
                child: Text(s.n(d.index), style: t.labelLarge),
              ),
              title: Text('${widget.label} ${s.n(d.index)}', style: t.bodyLarge),
              subtitle: Text(
                Tr.t('{s} · الآية {a} · {n} آية', <String, String>{
                  's': surahNameFor(d.startSurah),
                  'a': s.n(d.startAyah),
                  'n': s.n(d.ayahCount),
                }),
                style: t.bodySmall,
              ),
              trailing: chevronForward(context, size: 20),
            );
          },
        );
      },
    );
  }
}
