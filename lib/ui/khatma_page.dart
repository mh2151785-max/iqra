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
import '../data/content.dart';
import '../data/khatma.dart';
import 'mushaf_pagination.dart';
import 'quran_page.dart' show openReader, surahNameFor;
import 'widgets.dart';
import '../core/strings.dart';


/// Today's portion in words: the surah it starts in, and the ayah it runs to.
///
/// A plan is kept in pages, and pages are how the mushaf is printed - but a
/// reader who wants to know what to read today is told it in surahs and ayahs,
/// the way a teacher would say it. The page's own ayahs are the authority: the
/// first ayah of the first page and the last ayah of the last page.
String khatmaPortionInWords(int from, int to, String Function(int) digit) {
  if (to < from) return '';
  final List<Ayah> firstPage = MushafLayout.instance.ayahsOfPage(from);
  final List<Ayah> lastPage = MushafLayout.instance.ayahsOfPage(to);
  if (firstPage.isEmpty || lastPage.isEmpty) return '';
  final Ayah first = firstPage.first;
  final Ayah last = lastPage.last;
  final String firstSurah = surahNameFor(first.surah);
  // A portion that begins a surah and ends the last ayah of another is whole
  // surahs, and whole surahs are named one after another - not as a range from
  // a first ayah to a last one, which reads like a fragment of two surahs.
  if (first.ayah == 1 && _isLastAyah(last)) {
    final List<String> names = <String>[];
    for (int surah = first.surah; surah <= last.surah; surah++) {
      final String name = surahNameFor(surah);
      if (name.isNotEmpty) names.add(name);
    }
    if (names.length == 1) return 'سورة ${names.first} كاملة';
    return 'سورة ${names.first}، ثم ${names.skip(1).join('، ثم ')}';
  }
  if (first.surah == last.surah) {
    if (first.ayah == last.ayah) {
      return 'سورة $firstSurah، الآية ${digit(first.ayah)}';
    }
    return 'سورة $firstSurah، من الآية ${digit(first.ayah)} إلى ${digit(last.ayah)}';
  }
  return 'من $firstSurah ${digit(first.ayah)} '
      'إلى ${surahNameFor(last.surah)} ${digit(last.ayah)}';
}


/// True when [a] is the last ayah of its surah, in the mushaf this app ships.
bool _isLastAyah(Ayah a) {
  final List<Ayah> page = MushafLayout.instance.ayahsOfPage(a.page);
  for (int i = 0; i < page.length; i++) {
    if (page[i].surah == a.surah && page[i].ayah == a.ayah) {
      return i == page.length - 1 || page[i + 1].surah != a.surah;
    }
  }
  return false;
}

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
                                  latin: false),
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
                                        latin: false),
                                  }),
                                  style: t.bodyMedium,
                                ),
                                Text(
                                  Tr.t('أُتمّت في {d}', <String, String>{'d': fmtGregorian(h.finishedAt, latin: false)}),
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
            // What to read today, named in words. The old headline said only
            // that something was due or done; a reader had to work out the
            // portion from a page count.
            Text(
              () {
                final String words = khatmaPortionInWords(from, to, s.n);
                if (words.isNotEmpty) return words;
                return k.todayDone ? Tr.t('تمّ ورد اليوم') : Tr.t('عليك اليوم');
              }(),
              key: const ValueKey<String>('khatma-portion'),
              style: t.headlineMedium,
            ),
            const SizedBox(height: 4),
            // A finished portion has nothing remaining, and a zero rendered as
            // a numeral is a bare dot in this face: the reader saw «• صفحة»
            // where a number should be (his screenshot, 31 December). The
            // count row is only drawn when there is something left to read.
            if (!k.todayDone)
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    s.n(k.todayRemaining),
                    style: t.displayLarge?.copyWith(color: p.ink),
                  ),
                  const SizedBox(width: 6),
                  // The count grammar, not a ternary on 1: 21 takes a singular
                  // noun, so «٢١ صفحة» and not «٢١ صفحات».
                  Text(pageCountPhrase(k.todayRemaining),
                      style: t.titleLarge?.copyWith(color: p.inkSecondary)),
                ],
              ),
            if (!k.todayDone) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                need == 0
                    ? Tr.t('لا ورد اليوم')
                    : Tr.t('من صفحة {a} إلى صفحة {b}', <String, String>{'a': s.n(from), 'b': s.n(to)}),
                style: t.titleLarge?.copyWith(color: p.ink),
              ),
            ],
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
                  _stat(t, Tr.t('بقي من الأيام'), dayCountPhrase(k.daysLeft, latin: false)),
                  // Non-breaking spaces: a date split across two lines reads
                  // as damage, and «٢٠٢٧» alone on a line is not a date.
                  _stat(
                      t,
                      Tr.t('ينتهي'),
                      fmtGregorian(plan.targetDate, latin: false),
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
            // One button, and it opens what it names: the portion at its first
            // ayah. Recording the day used to be a second meaning on the same
            // card, and the card said it three ways at once.
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('khatma-open'),
                    onPressed: () {
                      final List<Ayah> page =
                          MushafLayout.instance.ayahsOfPage(from);
                      if (page.isEmpty) return;
                      final Ayah at = page.first;
                      openReader(context,
                          page: from, surah: at.surah, ayah: at.ayah);
                    },
                    child: Text(Tr.t('افتح الورد من أول آية')),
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
    if (k.finished) return Tr.t('أتممت الختمة. تُحفظ في ختاماتك.');
    if (k.overdue) {
      return Tr.t('انتهى وقت الخطة وبقي {n} صفحة. كلها عليك اليوم.',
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

  /// What is wrong with the number he typed, said plainly under the field.
  /// The form used to drop an invalid number without a word, so the field kept
  /// a value that was not the one the plan would use (owner, 31 December).
  String? _customError;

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
        // One control for the method, full width, two equal segments: it was
        // two pills of different widths floating on the card, which read as
        // two buttons rather than one choice (owner, 31 December). Same shape
        // as the sound-mode control on the prayer tab.
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surfaceSunken,
            borderRadius: BorderRadius.circular(IqraRadius.rCard),
          ),
          child: Row(
            children: <Widget>[
              for (final mode in <List<Object>>[
                <Object>[false, 'بعدد الأيام'],
                <Object>[true, 'بتاريخ الانتهاء'],
              ])
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                        end: mode == const <Object>[true, 'بتاريخ الانتهاء']
                            ? 0
                            : 4),
                    child: Semantics(
                      selected: byDate == mode[0],
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(IqraRadius.rSm),
                        onTap: () => setState(() => byDate = mode[0] as bool),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: byDate == mode[0]
                                ? p.surfaceRaised
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(IqraRadius.rSm),
                            boxShadow: byDate == mode[0]
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: p.ink.withValues(alpha: 0.10),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            Tr.t(mode[1] as String),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelLarge?.copyWith(
                              color: byDate == mode[0] ? p.ink : p.inkSecondary,
                              fontWeight:
                                  byDate == mode[0] ? FontWeight.w600 : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
        if (!byDate) ...<Widget>[
          // Equal cells, equal gaps: four presets of four widths with uneven
          // air between them read as a ragged row (owner, 31 December).
          _EqualGrid(
            children: <Widget>[
              for (final d in <int>[30, 60, 90, 180])
                _ChoiceCell(
                  label: Tr.t('{n} يوم', <String, String>{'n': s.n(d)}),
                  selected: days == d && _customError == null,
                  onTap: () => setState(() {
                    days = d;
                    _custom.clear();
                    _customError = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: IqraSpace.s4),
          // The custom entry as its own field: the label above it, the unit
          // inside it, and a line under it that says what is wrong instead of
          // the form silently ignoring the number.
          Text(Tr.t('أو اكتب عددًا آخر'), style: t.bodySmall),
          const SizedBox(height: IqraSpace.s2),
          TextField(
            controller: _custom,
            keyboardType: TextInputType.number,
            inputFormatters: const <TextInputFormatter>[
              ArabicDigitInputFormatter(),
            ],
            decoration: InputDecoration(
              hintText: Tr.t('عدد الأيام'),
              suffixText: Tr.t('يوم'),
              isDense: true,
              errorText: _customError,
            ),
            onChanged: (v) {
              if (v.trim().isEmpty) {
                setState(() => _customError = null);
                return;
              }
              final n = parseEitherDigits(v);
              if (n == null || n < 1 || n > 3650) {
                setState(() => _customError =
                    Tr.t('اكتب عددًا بين ١ و٣٦٥٠ يومًا.'));
                return;
              }
              setState(() {
                _customError = null;
                days = n;
              });
            },
          ),
        ] else ...<Widget>[
          _EqualGrid(
            children: <Widget>[
              for (final d in <int>[7, 14, 30, 60, 90, 180, 365])
                _ChoiceCell(
                  label: fmtGregorian(
                      Khatma.instance.today.add(Duration(days: d - 1)),
                      latin: false),
                  selected: dateDays == d,
                  onTap: () => setState(() => dateDays = d),
                ),
            ],
          ),
        ],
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


/// Equal cells in two columns with one gap: the day presets and the date
/// presets are sets, and a set that is ragged does not read as one.
class _EqualGrid extends StatelessWidget {
  const _EqualGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const double gap = IqraSpace.s3;
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
      final double cell = (c.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: <Widget>[
          for (final Widget child in children)
            SizedBox(width: cell, height: 44, child: child),
        ],
      );
    });
  }
}

/// One cell of a choice set: the same face, the same radius, the same height
/// for every option, with the chosen one raised.
class _ChoiceCell extends StatelessWidget {
  const _ChoiceCell({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Material(
      color: selected ? p.surfaceRaised : p.surfaceSunken,
      borderRadius: BorderRadius.circular(IqraRadius.rCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(IqraRadius.rCard),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(IqraRadius.rCard),
            border: Border.all(
              color: selected ? p.borderControlStrong : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelLarge?.copyWith(
              color: selected ? p.ink : p.inkSecondary,
              fontWeight: selected ? FontWeight.w600 : null,
            ),
          ),
        ),
      ),
    );
  }
}
