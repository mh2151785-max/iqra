// Khatma: the plan screen.
//
// One number leads: what is still on him today. It is worked out each day from
// what is actually left over the days that are left, so a missed day raises it
// by itself. The plan can be set by a number of days or by a finish date, and
// the pages per day it shows are pages of the mushaf this app ships.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../data/khatma.dart';
import 'mushaf_pagination.dart';
import 'widgets.dart';
import '../core/strings.dart';

class KhatmaPage extends StatelessWidget {
  const KhatmaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final k = Khatma.instance;
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('الختمة'))),
      body: ListenableBuilder(
        listenable: k,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(
                IqraSpace.s5, IqraSpace.s4, IqraSpace.s5, IqraSpace.s7),
            children: <Widget>[
              if (!k.hasPlan)
                ..._setup(context, t, p)
              else
                ..._plan(context, t, p),
              const SizedBox(height: IqraSpace.s5),
              SectionHeader(Tr.t('ما قرأته')),
              if (k.days.isEmpty)
                IqraCard(
                  child: Text(
                    Tr.t('لا سجل بعد. كل ورد تسجّله هنا يبقى محفوظًا، ويبقى حتى لو غيّرت الخطة.'),
                    style: t.bodySmall?.copyWith(height: 1.6),
                  ),
                )
              else
                for (final day in k.days.values.toList()
                  ..sort((a, b) => b.date.compareTo(a.date)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                    child: IqraCard(
                      padding:
                          const EdgeInsets.symmetric(horizontal: IqraSpace.s4h, vertical: IqraSpace.s4),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.check_circle_outline,
                              size: 18, color: p.prayerNext),
                          const SizedBox(width: IqraSpace.s3),
                          Expanded(
                            child: Text(
                              fmtGregorian(DateTime.parse(day.date),
                                  latin: Settings.instance.latinDigits),
                              style: t.bodyMedium,
                            ),
                          ),
                          Text(Tr.t('{n} صفحة', <String, String>{'n': Settings.instance.n(day.count)}),
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                  ),
              if (k.history.isNotEmpty) ...<Widget>[
                const SizedBox(height: IqraSpace.s4),
                SectionHeader(Tr.t('ختمات أتممتها')),
                for (final h in k.history)
                  Padding(
                    padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                    child: IqraCard(
                      padding:
                          const EdgeInsets.symmetric(horizontal: IqraSpace.s4h, vertical: IqraSpace.s4),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.workspace_premium_outlined,
                              size: 20, color: p.accent),
                          const SizedBox(width: IqraSpace.s3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  Tr.t('{n} صفحة في {d}', <String, String>{
                                    'n': Settings.instance.n(h.pages),
                                    'd': dayCountPhrase(h.days,
                                        latin: Settings.instance.latinDigits),
                                  }),
                                  style: t.bodyMedium,
                                ),
                                Text(
                                  Tr.t('أُتمّت في {d}', <String, String>{'d': fmtGregorian(h.finishedAt, latin: Settings.instance.latinDigits)}),
                                  style: t.bodySmall?.copyWith(color: p.inkTertiary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- setup

  List<Widget> _setup(BuildContext context, TextTheme t, IqraPalette p) {
    return <Widget>[
      IqraCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(Tr.t('ابدأ ختمة'), style: t.headlineMedium),
            const SizedBox(height: 6),
            Text(
              _mushafPages == 0
                  ? Tr.t('افتح المصحف مرة واحدة ليُحسب عدد صفحاته، ثم ابدأ الختمة.')
                  : Tr.t('المصحف {n} صفحة. اختر بعدد الأيام أو بتاريخ الانتهاء، '
                      'وسنحسب لك ورد كل يوم.', <String, String>{
                      'n': Settings.instance.n(_mushafPages),
                    }),
              style: t.bodySmall?.copyWith(height: 1.6),
            ),
            const SizedBox(height: IqraSpace.s4),
            _SetupForm(mushafPages: _mushafPages),
          ],
        ),
      ),
    ];
  }

  // ----------------------------------------------------------------- plan

  List<Widget> _plan(BuildContext context, TextTheme t, IqraPalette p) {
    final k = Khatma.instance;
    final plan = k.plan!;
    final s = Settings.instance;
    // The range is what is still on him today, the same number the card leads
    // with: it used the day's whole portion, so a card that said «عليك اليوم
    // ١٠» printed «من صفحة ١٠ إلى صفحة ٥٥» under it - two answers to one
    // question on one card.
    final int from = plan.fromPage + k.pagesRead;
    final int need = k.todayRemaining;
    final int to = need == 0 ? from - 1 : (from + need - 1).clamp(from, plan.toPage);
    return <Widget>[
      IqraCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(k.todayDone ? Tr.t('تمّ ورد اليوم') : Tr.t('عليك اليوم'), style: t.headlineMedium),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  s.n(k.todayRemaining),
                  style: t.displayLarge?.copyWith(
                      color: k.todayDone ? p.prayerNext : p.ink),
                ),
                const SizedBox(width: 6),
                // The count grammar, not a ternary on 1: 21 takes a singular
                // noun, so «٢١ صفحة» and not «٢١ صفحات».
                Text(pageCountPhrase(k.todayRemaining),
                    style: t.titleLarge?.copyWith(color: p.inkSecondary)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              need == 0
                  ? Tr.t('لا ورد اليوم')
                  : Tr.t('من صفحة {a} إلى صفحة {b}', <String, String>{'a': s.n(from), 'b': s.n(to)}),
              style: t.titleLarge?.copyWith(color: p.ink),
            ),
            const SizedBox(height: 2),
            // The sentence's own line box, tall enough to hold its glyphs, and
            // clearance under it: the track used to sit on the lower half of
            // the text because the line's box was shorter than what it painted.
            Padding(
              padding: EdgeInsetsDirectional.only(bottom: IqraSpace.s5),
              child: Text(
                _aheadBehind(k, s),
                key: const ValueKey<String>('khatma-sentence'),
                style: t.bodySmall?.copyWith(height: 1.7),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: k.progress,
                minHeight: 8,
                backgroundColor: p.surfaceSunken,
                // The khatma's progress is the app's gold, the same token as
                // the mushaf medallions and the section rules.
                color: IqraPageColors.gold(
                    Theme.of(context).brightness == Brightness.dark),
              ),
            ),
            const SizedBox(height: IqraSpace.s3),
            // Four equal columns, each label centred over its value, one gap
            // between neighbours and the same inset at both ends - a Wrap laid
            // these out by width, so the centres drifted and «بقي من الأيام»
            // crowded «ينتهي».
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final List<Widget> stats = <Widget>[
                  _stat(t, Tr.t('قرأت'),
          Tr.t('{a} من {b}', <String, String>{
            'a': s.n(k.pagesRead),
            'b': s.n(plan.totalPages),
          })),
                  _stat(t, Tr.t('بقي'),
          Tr.t('{n} صفحة', <String, String>{'n': s.n(k.remainingPages)})),
                  _stat(t, Tr.t('بقي من الأيام'), dayCountPhrase(k.daysLeft, latin: s.latinDigits)),
                  // Non-breaking spaces: a date split across two lines reads
                  // as damage, and «٢٠٢٧» alone on a line is not a date.
                  _stat(
                      t,
                      Tr.t('ينتهي'),
                      fmtGregorian(plan.targetDate, latin: s.latinDigits),
                      whole: true),
                ];
                // Four equal columns when a column is wide enough for its
                // widest content; two rows of two when it is not. Equal
                // columns that force «صفحة» to break into «صفخ / ة» is not
                // symmetry, it is damage.
                final double k2 = MediaQuery.textScalerOf(context).scale(1.0);
                final TextPainter probe = TextPainter(
                  text: TextSpan(
                    text: 'بقي من الأيام',
                    style: t.bodySmall?.copyWith(
                        fontSize: (IqraType.micro.size) * k2),
                  ),
                  textDirection: TextDirection.rtl,
                  maxLines: 1,
                )..layout();
                final double need = probe.width + 8;
                probe.dispose();
                final double columnW = (c.maxWidth - 3 * IqraSpace.s2) / 4;
                final bool twoRows = columnW < need;
                Widget cell(int i, Widget w) => Expanded(
                      flex: 1,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: i == 0 ? 0 : IqraSpace.s2,
                        ),
                        child: w,
                      ),
                    );
                List<Widget> rowOf(List<int> idx) => <Widget>[
                      for (final int i in idx) cell(i, stats[i]),
                    ];
                if (!twoRows) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: rowOf(<int>[0, 1, 2, 3]),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (int i = 0; i < 2; i++) cell(i, stats[i]),
                      ],
                    ),
                    const SizedBox(height: IqraSpace.s3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (int i = 2; i < 4; i++) cell(i - 2, stats[i]),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: IqraSpace.s4),
            Row(
              children: <Widget>[
                if (!k.todayDone)
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Khatma.instance.markToday(),
                      child: Text(Tr.t('تمّ — سجّل ورد اليوم')),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton(
                      onPressed: null,
                      child: Text(Tr.t('ورد اليوم مسجّل')),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: IqraSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => _confirmEnd(context),
                child: Text(Tr.t('إنهاء الخطة والبدء من جديد')),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  /// [whole] keeps the value on one line and shrinks it to the column rather
  /// than wrapping: a date split across lines reads as damage, and a
  /// non-breaking space only moved the break inside the year.
  static Widget _stat(TextTheme t, String label, String value,
          {bool whole = false}) =>
      Column(
        key: ValueKey<String>('khatma-stat-$label'),
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label,
              textAlign: TextAlign.center,
              style: t.bodySmall?.copyWith(fontSize: IqraType.micro.size)),
          if (whole)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: t.bodyMedium,
              ),
            )
          else
            Text(value, textAlign: TextAlign.center, style: t.bodyMedium),
        ],
      );

  static String _aheadBehind(Khatma k, Settings s) {
    if (k.finished) return Tr.t('أتممت الختمة — تُحفظ في ختاماتك.');
    if (k.overdue) {
      return Tr.t('انتهى وقت الخطة وبقي {n} صفحة — كلها عليك اليوم.',
        <String, String>{'n': s.n(k.remainingPages)});
    }
    final int plan = k.planDelta;
    final int today = k.todayRead;
    final String day = k.todayDone
        ? Tr.t('أتممت ورد اليوم.')
        : Tr.t('قرأت اليوم {a} من {b}.',
          <String, String>{'a': s.n(today), 'b': s.n(k.todayRequired)});
    if (plan > 0)
      return Tr.t('{d} وأنت متقدّم {n} صفحة على الخطة.',
          <String, String>{'d': day, 'n': s.n(plan)});
    if (plan < 0)
      return Tr.t('{d} وأنت متأخر {n} صفحة عن الخطة.',
          <String, String>{'d': day, 'n': s.n(-plan)});
    return Tr.t('{d} وأنت على الخطة تمامًا.', <String, String>{'d': day});
  }

  Future<void> _confirmEnd(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Tr.t('إنهاء الخطة؟')),
        content: Text(Tr.t('يُحذف الورد الحالي. الختمات التي أتممتها تبقى في السجل.')),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false), child: Text(Tr.t('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true), child: Text(Tr.t('أنهِ'))),
        ],
      ),
    );
    if (ok == true) await Khatma.instance.clear();
  }

  /// The one page count, from the layout the reader uses. No fallback: a made
  /// up total here would be a different number from the one the reader shows.
  int get _mushafPages => MushafLayout.instance.count;
}

/// The start form: a number of days or a finish date, with the per-day cost of
/// the choice shown before anything is committed.
class _SetupForm extends StatefulWidget {
  const _SetupForm({required this.mushafPages});
  final int mushafPages;

  @override
  State<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends State<_SetupForm> {
  bool byDate = false;
  int days = 30;
  int dateDays = 30;
  final TextEditingController _custom = TextEditingController();

  /// The pages of the mushaf this build ships. Until it has been opened once
  /// the count is unknown, and the form used to say so with a button it could
  /// never enable: that button is the way to open it now, and the form redraws
  /// when he comes back.
  int get _pages =>
      widget.mushafPages == 0 ? MushafLayout.instance.count : widget.mushafPages;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  int get _chosenDays {
    if (!byDate) return days;
    return dateDays;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final int chosen = _chosenDays;
    final int perDay = Khatma.perDayFor(widget.mushafPages, chosen);
    final DateTime target =
        Khatma.instance.today.add(Duration(days: chosen - 1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // A Wrap, not a Row: the two modes are two words that grow with the
        // text size, and at double scale on a narrow phone they ran 53 pixels
        // past the edge of the form.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final mode in <List<Object>>[
              <Object>[false, 'بعدد الأيام'],
              <Object>[true, 'بتاريخ الانتهاء'],
            ])
              IqraPill(
                label: Tr.t(mode[1] as String),
                selected: byDate == mode[0],
                onTap: () => setState(() => byDate = mode[0] as bool),
              ),
          ],
        ),
        const SizedBox(height: IqraSpace.s3),
        if (!byDate) ...<Widget>[
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final d in <int>[30, 60, 90, 180])
                IqraPill(
                  label: Tr.t('{n} يوم', <String, String>{'n': s.n(d)}),
                  selected: days == d,
                  onTap: () => setState(() => days = d),
                ),
            ],
          ),
          const SizedBox(height: IqraSpace.s3),
          Row(
            children: <Widget>[
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _custom,
                  keyboardType: TextInputType.number,
                  inputFormatters: const <TextInputFormatter>[
                    ArabicDigitInputFormatter(),
                  ],
                  decoration: InputDecoration(
                      labelText: Tr.t('أيام'), isDense: true),
                  onChanged: (v) {
                    final n = parseEitherDigits(v);
                    if (n != null && n > 0 && n <= 3650) {
                      setState(() => days = n);
                    }
                  },
                ),
              ),
              const SizedBox(width: IqraSpace.s3),
              // Expanded: at double text size this line is wider than what is
              // left beside the field, and it has to wrap rather than push the
              // row past the edge.
              Expanded(child: Text(Tr.t('أو اكتب عددًا آخر'), style: t.bodySmall)),
            ],
          ),
        ] else ...<Widget>[
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final d in <int>[7, 14, 30, 60, 90, 180, 365])
                IqraPill(
                  label: fmtGregorian(
                      Khatma.instance.today.add(Duration(days: d - 1)),
                      latin: s.latinDigits),
                  selected: dateDays == d,
                  onTap: () => setState(() => dateDays = d),
                ),
            ],
          ),
        ],
        const SizedBox(height: IqraSpace.s4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(IqraSpace.s4),
          decoration: BoxDecoration(
            color: p.surfaceSunken,
            borderRadius: BorderRadius.circular(IqraRadius.rMd),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                Tr.t('{p} صفحة في {d}', <String, String>{
                  'p': s.n(widget.mushafPages),
                  'd': dayCountPhrase(chosen, latin: s.latinDigits),
                }),
                style: t.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                  Tr.t('أي نحو {n} صفحة كل يوم، حتى {date}.', <String, String>{
                    'n': s.n(perDay),
                    'date': fmtGregorian(target, latin: s.latinDigits),
                  }),
                  style: t.bodySmall?.copyWith(height: 1.6)),
            ],
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.mushafPages == 0
                ? null
                : () => Khatma.instance.start(
                      fromPage: 1,
                      toPage: widget.mushafPages,
                      days: chosen,
                    ),
            child: Text(Tr.t('ابدأ الختمة')),
          ),
        ),
      ],
    );
  }
}
