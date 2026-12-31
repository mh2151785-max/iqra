// Khatma: the plan screen.
//
// One number leads: what is still on him today. It is worked out each day from
// what is actually left over the days that are left, so a missed day raises it
// by itself. The plan can be set by a number of days or by a finish date, and
// the pages per day it shows are pages of the mushaf this app ships.
import 'dart:math' as math;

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
    if (names.length == 1) {
      return Tr.t('سورة {s} كاملة', <String, String>{'s': names.first});
    }
    // The names are joined here, not in the sentence: the separator is part of
    // the language, and «، ثم » is not English.
    final String rest = names.skip(1).join(Tr.either(', then ', '، ثم '));
    return Tr.t('سورة {s}، ثم {rest}',
        <String, String>{'s': names.first, 'rest': rest});
  }
  if (first.surah == last.surah) {
    if (first.ayah == last.ayah) {
      return Tr.t('سورة {s}، الآية {n}', <String, String>{
        's': firstSurah,
        'n': digit(first.ayah),
      });
    }
    return Tr.t('سورة {s}، من الآية {a} إلى {b}', <String, String>{
      's': firstSurah,
      'a': digit(first.ayah),
      'b': digit(last.ayah),
    });
  }
  return Tr.t('من {s1} {a} إلى {s2} {b}', <String, String>{
    's1': firstSurah,
    'a': digit(first.ayah),
    's2': surahNameFor(last.surah),
    'b': digit(last.ayah),
  });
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


/// A juz named by where it begins and where it ends, in the print's own terms.
///
/// The surah is named once when both ends are in the same one, and at both ends
/// when they are not: «الجزء ١ — من الفاتحة ١ إلى البقرة ١٤١», «الجزء ٣ — من
/// البقرة ٢٥٣ إلى آل عمران ٩٢».
String khatmaJuzInWords(Division d, String Function(int) digit) {
  final String startName = surahNameFor(d.startSurah);
  final String endName = surahNameFor(d.endSurah);
  if (d.startSurah == d.endSurah) {
    return Tr.t('الجزء {j} — من {s} {a} إلى {b}', <String, String>{
      'j': digit(d.index),
      's': startName,
      'a': digit(d.startAyah),
      'b': digit(d.endAyah),
    });
  }
  return Tr.t('الجزء {j} — من {s} {a} إلى {e} {b}', <String, String>{
    'j': digit(d.index),
    's': startName,
    'a': digit(d.startAyah),
    'e': endName,
    'b': digit(d.endAyah),
  });
}

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key});

  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  /// The mushaf's own juz boundaries, read once when the screen opens. Until
  /// they land the card simply omits the juz end: a flash of an empty line is
  /// worse than a line arriving.
  List<Division>? _juzList;

  @override
  void initState() {
    super.initState();
    Content.instance.divisions('juz').then(
      (List<Division> d) {
        if (mounted) setState(() => _juzList = d);
      },
      onError: (Object _) {},
    );
  }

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
                      child: GestureDetector(
                        // Tapping a day opens the mushaf where that day
                        // started. The row does not change how it looks.
                        behavior: HitTestBehavior.opaque,
                        onTap: day.pages.isEmpty
                            ? null
                            : () => openReader(context,
                                page: day.pages.reduce(math.min)),
                        child: Row(
                        children: <Widget>[
                          Icon(Icons.check_circle_outline,
                              size: 18, color: p.prayerNext),
                          const SizedBox(width: IqraSpace.s3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  fmtGregorian(DateTime.parse(day.date),
                                      latin: false),
                                  style: t.bodyMedium,
                                ),
                                if (day.pages.isNotEmpty)
                                  Text(
                                    khatmaPortionInWords(
                                        day.pages.reduce(math.min),
                                        day.pages.reduce(math.max),
                                        Settings.instance.n),
                                    style: t.bodySmall
                                        ?.copyWith(color: p.inkSecondary),
                                  ),
                              ],
                            ),
                          ),
                          // What he read, not how many: «من صفحة ٢٠ إلى ٣١»
                          // says more than «١٢ صفحة», and a page is where he
                          // left off.
                          Text(
                              day.pages.isEmpty
                                  ? Tr.t('{n} صفحة', <String, String>{
                                      'n': Settings.instance.n(day.count)
                                    })
                                  : Tr.t('من صفحة {a} إلى {b}', <String, String>{
                                      'a': Settings.instance.n(
                                          day.pages.reduce(math.min)),
                                      'b': Settings.instance.n(
                                          day.pages.reduce(math.max)),
                                    }),
                              style: t.bodySmall),
                        ],
                      )),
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
                final List<Ayah> here =
                    MushafLayout.instance.ayahsOfPage(from);
                // The juz he is standing in comes from the ayah itself, so the
                // number is right on the first frame - no waiting on the
                // divisions to load before the card can say what today is.
                final int juz = here.isEmpty ? 0 : here.first.juz;
                final String words = khatmaPortionInWords(from, to, s.n);
                if (words.isEmpty) {
                  return k.todayDone ? Tr.t('تمّ ورد اليوم') : Tr.t('عليك اليوم');
                }
                if (juz <= 0) return words;
                final List<Division>? list = _juzList;
                if (list != null) {
                  for (final Division d in list) {
                    if (d.index == juz) return khatmaJuzInWords(d, s.n);
                  }
                }
                return Tr.t('الجزء {j} — {words}',
                    <String, String>{'j': s.n(juz), 'words': words});
              }(),
              key: const ValueKey<String>('khatma-portion'),
              style: t.headlineMedium,
            ),
            const SizedBox(height: 4),
            // The card says what today is once. The big count, the from-page
            // and to-page line and the sentence under them each said the same
            // thing in a different shape, and two of them printed the same
            // figure twice (his screenshot, 31 December).
            const SizedBox(height: 2),
            // The sentence's own line box, tall enough to hold its glyphs, and
            // clearance under it: the track used to sit on the lower half of
            // the text because the line's box was shorter than what it painted.
            Padding(
              padding: EdgeInsetsDirectional.only(bottom: IqraSpace.s5),
              child: Text(
                // What is left and when it ends, in one line. The old line
                // read «قرأت اليوم ٢٩٢ من ٢٩٢» - a ratio of a number to itself
                // - and a four-cell row repeated the same facts beside it.
                '${Tr.t('بقي')} ${s.n(plan.toPage - plan.fromPage + 1 - k.pagesRead)} '
                '${Tr.t('صفحة')} · ${Tr.t('ينتهي')} '
                '${fmtGregorian(plan.targetDate, latin: false)}',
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

/// What one day of a plan is, in ajza: thirty days is a whole juz a day, sixty
/// a half, ninety a third, and any other count the nearest honest fraction of
/// the thirty.
String khatmaDayInWords(int days, String Function(int) digit) {
  if (days <= 0) return '';
  if (days == 30) return Tr.t('كل يوم: جزء واحد');
  if (days == 60) return Tr.t('كل يوم: نصف جزء');
  if (days == 90) return Tr.t('كل يوم: ثلث جزء');
  if (days < 30) {
    final int n = (30 / days).round();
    return Tr.t('كل يوم: {n} أجزاء', <String, String>{'n': digit(n)});
  }
  final int n = (days / 30).round();
  if (n <= 1) return Tr.t('كل يوم: جزء واحد');
  return Tr.t('كل يوم: جزء كل {n} أيام', <String, String>{'n': digit(n)});
}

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
        // What a day costs, in the unit the plan is kept in. He is choosing a
        // plan; the screen owes him the size of a day before he starts, not
        // after. The mushaf is thirty ajza, so the days divide that: thirty is
        // one juz a day, sixty a half, ninety a third.
        Text(
          khatmaDayInWords(chosen, (int v) => s.n(v)),
          key: const ValueKey<String>('khatma-per-day'),
          style: t.bodyMedium?.copyWith(color: p.inkSecondary),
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
