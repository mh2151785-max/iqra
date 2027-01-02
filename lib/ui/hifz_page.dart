// Hifz: what he is memorising, what is due, and how late it is.
//
// The screen leads with what is due, and says how many days late each one is
// instead of re-basing the schedule to today. Ranges are real: they come from
// the surah's own ayah count, and a range that overlaps one he already keeps is
// refused rather than merged, so the progress number cannot double-count.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../data/content.dart';
import '../data/daily_message.dart';
import '../data/hifz.dart';
import '../data/hifz_lesson.dart';
import 'hifz_lesson_page.dart';
import 'quran_page.dart' show openReader, surahNameFor;
import 'widgets.dart';
import '../core/strings.dart';

class HifzPage extends StatelessWidget {
  const HifzPage({super.key});

  @override
  Widget build(BuildContext context) {
    final h = Hifz.instance;
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    return Scaffold(
      // Same rule as the reader and the counter: a field written in a dialog
      // over this screen must not resize the screen behind it. The dialog
      // carries its own inset.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(Tr.t('الحفظ والمراجعة')),
      ),
      body: ListenableBuilder(
        // Settings too, not only the list: «فهمت» writes the flag that hides
        // the card, and a builder that listened to the list alone left the card
        // on screen until the page was left and opened again.
        listenable: Listenable.merge(<Listenable>[h, Settings.instance]),
        builder: (context, _) {
          final due = h.due;
          final Set<String> dueIds = due.map((HifzItem i) => i.id).toSet();
          final List<HifzItem> held = h.memorised
              .where((HifzItem i) => !dueIds.contains(i.id))
              .toList(growable: false);
          return Column(
            children: <Widget>[
              Expanded(
                child: ListView(
            padding: const EdgeInsets.fromLTRB(
                IqraSpace.s5, IqraSpace.s4, IqraSpace.s5, IqraSpace.s4),
            children: <Widget>[
              // The explanation is a link, not a block: it is the first thing
              // he would need once, and every day after that it was the
              // largest thing on the screen, above his own work.
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => _showIntro(context),
                  icon: const Icon(Icons.help_outline, size: 16),
                  label: Text(Tr.t('كيف يعمل الحفظ؟'),
                      style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                ),
              ),
              if (h.items.isEmpty)
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(Tr.t('لم تُضِف شيئًا بعد'), style: t.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        Tr.t('اختر سورة ونطاق آيات تحفظها. سيظهر النطاق هنا مع موعده.'),
                        style: t.bodySmall
                            ?.copyWith(height: 1.7, color: p.inkTertiary),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                // Nothing due is a line, not a card: a third of the screen
                // spent saying there is nothing to do teaches him to scroll
                // past the section that matters when there is.
                if (due.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                        start: IqraSpace.s1, bottom: IqraSpace.s2),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.check_circle_outline,
                            size: 16, color: p.inkTertiary),
                        const SizedBox(width: 8),
                        Text(Tr.t('لا شيء مستحق اليوم.'),
                            style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                      ],
                    ),
                  )
                else ...<Widget>[
                  IqraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(Tr.t('المستحق اليوم'), style: t.headlineMedium),
                        const SizedBox(height: 4),
                        Text(
                          Tr.t('{n} للمراجعة.', <String, String>{
                            'n': rangeCountPhrase(due.length,
                                latin: s.latinDigits),
                          }),
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: IqraSpace.s3),
                ],
                for (final item in due)
                  Padding(
                    padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                    child: _ItemCard(item: item, showLateness: true),
                  ),
                if (h.learning.isNotEmpty) ...<Widget>[
                  const SizedBox(height: IqraSpace.s3),
                  SectionHeader(Tr.t('قيد الحفظ')),
                  for (final item in h.learning)
                    Padding(
                      padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                      child: _ItemCard(item: item),
                    ),
                ],
                // A range that is due is listed under what is due and nowhere
                // else. It used to be printed in both sections, once as work
                // and once as a record, with «مستحق للمراجعة» on it in the
                // «محفوظ» list - two statements about one range that disagree.
                if (held.isNotEmpty) ...<Widget>[
                  const SizedBox(height: IqraSpace.s3),
                  SectionHeader(Tr.t('محفوظ')),
                  for (final item in held)
                    Padding(
                      padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                      child: _ItemCard(item: item),
                    ),
                ],
              ],
            ],
                ),
              ),
              // The way to add a range, on the screen's own floor and the full
              // width of it, in the app's gold - the shipped page's button,
              // which this one did not have.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s5, IqraSpace.s2, IqraSpace.s5, IqraSpace.s4),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () => showHifzEditor(context),
                    icon: const Icon(Icons.add, size: 20),
                    label: Text(Tr.t('نطاق جديد')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: IqraPageColors.goldNight,
                      side: BorderSide(color: IqraPageColors.goldNight),
                      textStyle: t.titleMedium,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ItemCard extends StatefulWidget {
  const _ItemCard({required this.item, this.showLateness = false});
  final HifzItem item;
  final bool showLateness;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  /// A range rests as one quiet line - the surah, its ayat and a gold badge
  /// saying where it stands - and opens on a tap to show what can be done with
  /// it. The shipped screen has it this way, and it is why a list of ranges
  /// reads as a list rather than as a stack of forms.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final HifzItem item = widget.item;
    final bool showLateness = widget.showLateness;
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final int late = item.daysOverdue(Hifz.instance.today);
    final String name = surahNameFor(item.surah);
    final bool gold = item.state == HifzState.learning;
    return IqraCard(
      onTap: () => setState(() => _open = !_open),
      padding: const EdgeInsets.all(IqraSpace.s4h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('$name | ${_range(item, s)}', style: t.bodyLarge),
                    const SizedBox(height: 3),
                    Text(_progressLine(item, s),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                  ],
                ),
              ),
              // The chip is gone: under a section headed «قيد الحفظ» it said
              // «قيد الحفظ» again, and it was the only thing on the line that
              // was not about this range. What the range itself is doing is in
              // the line under the name now.
              Icon(
                _open ? Icons.expand_less : Icons.expand_more,
                size: 20,
                color: p.inkTertiary,
              ),
            ],
          ),
          if (_open) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            <String>[
              Tr.t('{n} آية', <String, String>{'n': s.n(item.ayahCount)}),
              if (item.lastReviewedAt != null)
                Tr.t('آخر مراجعة {d}', <String, String>{
            'd': fmtGregorian(item.lastReviewedAt!, latin: s.latinDigits),
          }),
              if (showLateness && late > 0)
                Tr.t('متأخر {d}', <String, String>{
            'd': dayCountPhrase(late, latin: s.latinDigits),
          }),
              if (!showLateness && item.nextReviewAt != null)
                Tr.t('المراجعة {d}', <String, String>{
            'd': fmtGregorian(item.nextReviewAt!, latin: s.latinDigits),
          }),
            ].join(' | '),
            style: t.bodySmall?.copyWith(
                color: late > 0 ? p.ink : p.inkTertiary),
          ),
          const SizedBox(height: IqraSpace.s3),
          Wrap(
            spacing: 8,
            children: <Widget>[
              // The lesson, on every range: this is how memorisation happens
              // now, and it is the one action that belongs to the card itself
              // rather than to the clock.
              FilledButton(
                onPressed: () => _startLesson(context),
                child: Text(Tr.t('درس')),
              ),
              // A range still being learnt shows the two ways out of the card -
              // open it in the mushaf, or drop it - and nothing else: the
              // review buttons belong to the question, which is asked when the
              // range comes due, not while it is being learnt.
              if (!gold) ...<Widget>[
                FilledButton.tonal(
                  onPressed: () => Hifz.instance.reviewed(item.id),
                  child: Text(Tr.t('راجعته')),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await Hifz.instance.markNeedsReview(item.id);
                    if (!context.mounted) return;
                    // The badge changes, but a badge is not an answer to «what
                    // did that just do». It comes back tomorrow, and now the
                    // app says so.
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(Tr.t('ستعود للمراجعة غدًا.')),
                      ),
                    );
                  },
                  child: Text(Tr.t('يحتاج مراجعة')),
                ),
              ],
              TextButton(
                onPressed: () => openReader(context,
                    surah: item.surah, ayah: item.fromAyah),
                child: Text(Tr.t('افتح في المصحف')),
              ),
              IconButton(
                tooltip: Tr.t('حذف النطاق'),
                onPressed: () => _confirmDelete(context),
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
          ],
        ],
      ),
    );
  }

  /// Where this range stands, in one line, on the closed card: the ayah he is
  /// on, when it comes back, and what the last sitting came to. It is the
  /// number he opens the screen for, so it cannot be behind a tap.
  String _progressLine(HifzItem item, Settings s) {
    final HifzDayPlan plan = HifzDayPlan.forRange(
      surah: item.surah,
      from: item.fromAyah,
      to: item.toAyah,
      sittings: HifzSittings.instance,
      today: Hifz.instance.today,
    );
    final int late = item.daysOverdue(Hifz.instance.today);
    final String where = plan.newAyah == null
        ? Tr.t('النطاق كامل')
        : Tr.t('التالي: الآية {n}', <String, String>{'n': s.n(plan.newAyah!)});
    final String when = late > 0
        ? Tr.t('متأخر {d}', <String, String>{
            'd': dayCountPhrase(late, latin: s.latinDigits),
          })
        : item.nextReviewAt == null
            ? Tr.t('لم تبدأ مراجعته بعد')
            : Tr.t('تعود {d}', <String, String>{
                'd': fmtGregorian(item.nextReviewAt!, latin: s.latinDigits),
              });
    // The last sitting, from the record the lesson writes.
    int? lastWeak;
    int lastHints = 0;
    for (int a = item.fromAyah; a <= item.toAyah; a++) {
      final HifzSitting? sitting = HifzSittings.instance.at(item.surah, a);
      if (sitting == null) continue;
      lastWeak = (lastWeak ?? 0) + sitting.weak.length;
      lastHints = lastHints + sitting.hints;
    }
    final String last = lastWeak == null
        ? ''
        : lastWeak == 0
            ? Tr.t(' · آخر مرة: بلا أخطاء')
            : Tr.t(' · آخر مرة: {n} كلمة تحتاج إعادة', <String, String>{
                'n': s.n(lastWeak),
              });
    return '$where · $when$last${lastHints > 0 ? '' : ''}';
  }

  static String _range(HifzItem item, Settings s) => item.fromAyah == item.toAyah
      ? Tr.t('الآية {n}', <String, String>{'n': s.n(item.fromAyah)})
      : Tr.t('الآيات {a}–{b}', <String, String>{
            'a': s.n(item.fromAyah),
            'b': s.n(item.toAyah),
          });

  /// Opens the teacher over this range and records what came of it: the same
  /// two calls the review buttons make, so the lesson feeds the one spacing
  /// clock instead of keeping a second one.
  Future<void> _startLesson(BuildContext context) async {
    final Ayah? ayah = await Content.instance.ayahAt(widget.item.surah,
        widget.item.fromAyah);
    if (!context.mounted) return;
    if (ayah == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Tr.t('تعذّر قراءة الآية الآن.'))),
      );
      return;
    }
    final HifzLessonResult? result = await openHifzLesson(
      context,
      surah: widget.item.surah,
      fromAyah: widget.item.fromAyah,
      toAyah: widget.item.toAyah,
      title: '${surahNameFor(widget.item.surah)} · ${_range(widget.item, Settings.instance)}',
    );
    if (result == null || !context.mounted) return;
    if (result == HifzLessonResult.done) {
      if (widget.item.state == HifzState.learning) {
        await Hifz.instance.markMemorised(widget.item.id);
      } else {
        await Hifz.instance.reviewed(widget.item.id);
      }
    } else {
      await Hifz.instance.markNeedsReview(widget.item.id);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Tr.t('حذف النطاق؟')),
        content: Text(Tr.t('يُحذف النطاق وسجل مراجعته. لا يمكن التراجع.')),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(Tr.t('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(Tr.t('احذف'))),
        ],
      ),
    );
    if (ok == true) await Hifz.instance.remove(widget.item.id);
  }
}

/// The explanation, on request: the same words the card carried, in a sheet
/// that closes.
Future<void> _showIntro(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext c) {
      final TextTheme t = Theme.of(c).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              IqraSpace.s6, 0, IqraSpace.s6, IqraSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(Tr.t('كيف يعمل الحفظ؟'), style: t.titleLarge),
              const SizedBox(height: IqraSpace.s4),
              Text(
                Tr.t('تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها. يسألك عنها بعد يوم، ثم بعد ٣ و٧ و١٤ و٣٠ يومًا كلما ثبت حفظك. '
                    '«راجعته» يعد السؤال، و«يحتاج مراجعة» يرجعه غدًا.'),
                style: t.bodyMedium?.copyWith(height: 1.8),
              ),
              const SizedBox(height: IqraSpace.s5),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Settings.instance.setHifzIntroSeen(true);
                    Navigator.of(c).pop();
                  },
                  child: Text(Tr.t('فهمت')),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Add a range: the surah, the first and last ayah, and whether it is already
/// held. The ayah bounds come from the surah's own count, so an impossible
/// range cannot be entered.
/// Open the add-range sheet. With [surah] and [fromAyah] it arrives already
/// filled - that is the «أكمل من الآية ٨» row: the next range starts where the
/// held one stopped, and he should not have to retype what the app already
/// knows. [toAyah] fills the end too; without it the range runs to the end of
/// the surah, as the sheet always did.
Future<void> showHifzEditor(
  BuildContext context, {
  int? surah,
  int? fromAyah,
  int? toAyah,
}) async {
  final List<Surah> surahs = await Content.instance.surahs();
  if (!context.mounted) return;
  Surah? initial;
  for (final Surah s in surahs) {
    if (s.number == surah) initial = s;
  }
  await showDialog<void>(
    context: context,
    builder: (ctx) => HifzEditorDialog(
      surahs: surahs,
      initialSurah: initial,
      initialFrom: fromAyah,
      initialTo: toAyah,
    ),
  );
}

class HifzEditorDialog extends StatefulWidget {
  const HifzEditorDialog({
    super.key,
    required this.surahs,
    this.initialSurah,
    this.initialFrom,
    this.initialTo,
  });
  final List<Surah> surahs;
  final Surah? initialSurah;
  final int? initialFrom;
  final int? initialTo;

  @override
  State<HifzEditorDialog> createState() => _HifzEditorState();
}

class _HifzEditorState extends State<HifzEditorDialog> {
  late Surah _surah = widget.surahs.first;
  final TextEditingController _from =
      TextEditingController(text: Settings.instance.n(1));
  late final TextEditingController _to =
      TextEditingController(text: Settings.instance.n(_surah.ayahCount));
  bool _memorised = false;
  String? _error;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  /// What is wrong with the range as it stands, in the words the fields answer
  /// with. It is read while he types, not only when he presses «أضف», so the
  /// sentence appears under the field the moment it is true.
  String? _rangeProblem(Settings s) {
    final int? from = _fromValue;
    final int? to = _toValue;
    final int max = _surah.ayahCount;
    if (from == null || to == null) {
      return Tr.t('اكتب رقمين بين ١ و{n}', <String, String>{'n': s.n(max)});
    }
    if (from < 1 || from > max) {
      return Tr.t('«من» من ١ إلى {n}', <String, String>{'n': s.n(max)});
    }
    if (to < 1 || to > max) {
      return Tr.t('«إلى» من ١ إلى {n}', <String, String>{'n': s.n(max)});
    }
    if (to < from) return Tr.t('«إلى» لا تسبق «من»');
    return null;
  }

  int? get _fromValue => parseEitherDigits(_from.text.trim());
  int? get _toValue => parseEitherDigits(_to.text.trim());

  Future<void> _submit() async {
    final int? from = _fromValue;
    final int? to = _toValue;
    if (from == null || to == null || from < 1 || to > _surah.ayahCount || to < from) {
      setState(() => _error =
          Tr.t('المدى غير صحيح: من ١ إلى {n}', <String, String>{
          'n': Settings.instance.n(_surah.ayahCount),
        }));
      return;
    }
    final HifzItem? clash = Hifz.instance.overlapping(_surah.number, from, to);
    if (clash != null) {
      setState(() => _error = Tr.t('هذا المدى يتقاطع مع نطاق محفوظ بالفعل'));
      return;
    }
    await Hifz.instance.add(
      surah: _surah.number,
      fromAyah: from,
      toAyah: to,
      surahAyahCount: _surah.ayahCount,
      state: _memorised ? HifzState.memorised : HifzState.learning,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final p = context.midad;
    // A large text scale turns two buttons side by side into two half-words, so
    // they go one above the other and each takes the full width.
    final bool stackActions = MediaQuery.textScalerOf(context).scale(14) > 20;

    // One axis: the title and every block below it start at the same edge, and
    // every field takes the whole width of the dialog. The two ayah fields used
    // to share a row inside a dialog that was never wider than a phone column,
    // which is what he saw as squeezed - «محتاج يكبر ويبقى منسق شويه» (31
    // December).
    Widget labelled(String label, Widget field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(label, style: t.labelMedium?.copyWith(color: p.inkSecondary)),
            const SizedBox(height: IqraSpace.s2h),
            field,
          ],
        );

    Widget ayahField(String label, TextEditingController c) => labelled(
          label,
          TextField(
            controller: c,
            textAlign: TextAlign.start,
            keyboardType: TextInputType.number,
            inputFormatters: const <TextInputFormatter>[
              ArabicDigitInputFormatter(),
            ],
            decoration: const InputDecoration(),
            onChanged: (_) => setState(() => _error = null),
          ),
        );

    final Widget addButton = FilledButton(
      onPressed: _submit,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      child: Text(Tr.t('أضف')),
    );
    final Widget cancelButton = TextButton(
      onPressed: () => Navigator.of(context).pop(),
      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      child: Text(Tr.t('إلغاء')),
    );

    // A width of its own, not the platform's column: the dialog used to be
    // whatever the framework chose - narrow on a large screen, and a stretch of
    // empty box inside it - which is what he saw. 520 is a reading column; on a
    // phone it is the screen less a margin either side. The size is set on the
    // box itself because a dialog's child is laid out with a tight width, so a
    // maximum alone is ignored.
    final double dialogWidth = math.min(
        MediaQuery.sizeOf(context).width - IqraSpace.s5 * 2, 520.0);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
          horizontal: IqraSpace.s5, vertical: IqraSpace.s6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IqraRadius.rLg)),
      child: SizedBox(
        key: const ValueKey<String>('hifzRangeDialog'),
        width: dialogWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              IqraSpace.s6, IqraSpace.s6, IqraSpace.s6, IqraSpace.s5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(Tr.t('نطاق حفظ جديد'), style: t.titleLarge),
              const SizedBox(height: IqraSpace.s5),
              labelled(
                Tr.t('السورة'),
                DropdownButtonFormField<Surah>(
                  value: _surah,
                  isExpanded: true,
                  decoration: const InputDecoration(),
                  items: <DropdownMenuItem<Surah>>[
                    for (final Surah su in widget.surahs)
                      DropdownMenuItem<Surah>(
                        value: su,
                        child: Text(
                            '${s.n(su.number)} | ${Tr.isEnglish ? surahNameFor(su.number) : plainArabic(su.displayName)}',
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (Surah? su) {
                    if (su == null) return;
                    setState(() {
                      _surah = su;
                      _from.text = Settings.instance.n(1);
                      _to.text = Settings.instance.n(su.ayahCount);
                      _error = null;
                    });
                  },
                ),
              ),
              const SizedBox(height: IqraSpace.s4),
              ayahField(Tr.t('من الآية'), _from),
              const SizedBox(height: IqraSpace.s4),
              ayahField(Tr.t('إلى الآية'), _to),
              const SizedBox(height: IqraSpace.s4),
              // What will be recorded, before it is recorded: the range, its
              // length, and when the first question comes. Its own block, set
              // apart from the fields, so it reads as the result of both rather
              // than as a caption on the field above it.
              Builder(builder: (BuildContext c) {
                final int? from = _fromValue;
                final int? to = _toValue;
                if (from == null || to == null || to < from) {
                  return const SizedBox.shrink();
                }
                final int n = to - from + 1;
                final Settings st = Settings.instance;
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: IqraSpace.s4, vertical: IqraSpace.s3),
                  decoration: BoxDecoration(
                    color: p.ink.withAlpha(10),
                    borderRadius: BorderRadius.circular(IqraRadius.rMd),
                  ),
                  child: Text(
                    // The count carries its own Arabic number word: «١ آية»,
                    // «٢ آيتان», «٣–١٠ آيات», «١١ فأكثر آية». A single «آيات»
                    // printed «١ آيات» and «٢ آيات» for a one- and a two-ayah
                    // range, and this line ships to people.
                    Tr.t('سيُسجَّل: {s} {r} | {n} {w} | أول مراجعة غدًا',
                        <String, String>{
                          's': Tr.isEnglish
                              ? surahNameFor(_surah.number)
                              : plainArabic(_surah.displayName),
                          'r': '${st.n(from)}\u200E–\u200E${st.n(to)}',
                          'n': st.n(n),
                          'w': _ayahWord(n),
                        }),
                    textAlign: TextAlign.center,
                    style: t.bodySmall
                        ?.copyWith(color: p.inkSecondary, height: 1.5),
                  ),
                );
              }),
              const SizedBox(height: IqraSpace.s2h),
              // The surah's length is not a line of its own: it is the range
              // the two fields accept, written under them, and the sentence
              // they answer with when what he typed is outside it.
              const SizedBox(height: IqraSpace.s2),
              Text(
                _rangeProblem(s) ??
                    Tr.t('أرقام الآيات في هذه السورة من ١ إلى {n}', <String, String>{
                      'n': s.n(_surah.ayahCount),
                    }),
                style: t.bodySmall?.copyWith(
                  color: _rangeProblem(s) == null ? p.inkTertiary : p.error,
                ),
              ),
              const SizedBox(height: IqraSpace.s3),
              // The switch row: the caption and its explanation on one axis, the
              // switch on the other, and the whole row is the label for it.
              InkWell(
                onTap: () => setState(() => _memorised = !_memorised),
                borderRadius: BorderRadius.circular(IqraRadius.rSm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: IqraSpace.s2h),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(Tr.t('أحفظه بالفعل'), style: t.bodyMedium),
                            const SizedBox(height: 2),
                            Text(
                              _memorised
                                  ? Tr.t('يبدأ في جدول المراجعة من اليوم')
                                  : Tr.t('يبقى «قيد الحفظ» حتى تحفظه، ولا يُسأل عنه'),
                              style: t.bodySmall
                                  ?.copyWith(color: p.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: IqraSpace.s3),
                      Switch(
                        value: _memorised,
                        onChanged: (bool v) => setState(() => _memorised = v),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: IqraSpace.s2),
                  child: Text(_error!,
                      style: t.bodySmall?.copyWith(color: p.error)),
                ),
              const SizedBox(height: IqraSpace.s5),
              // The buttons on their own line under the content, never beside
              // the fields: each is at least 48 dp tall and takes half the width
              // - the whole width when the text is large.
              if (stackActions) ...<Widget>[
                addButton,
                const SizedBox(height: IqraSpace.s2h),
                cancelButton,
              ] else
                Row(
                  children: <Widget>[
                    Expanded(child: cancelButton),
                    const SizedBox(width: IqraSpace.s3),
                    Expanded(child: addButton),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A range as it must be read: «١–٧», never «٧–١».
///
/// Arabic-Indic digits are their own bidi class, and the en dash between two
/// such runs takes the paragraph's direction, so in an RTL paragraph the range
/// printed backwards - «البقرة ٧–١» for al-Baqarah 1-7. Seven ways of writing
/// it were rendered side by side and looked at (test/_rtl_variants.dart): an
/// isolate around the whole run (FSI, LRE, LRI) changed nothing, a plain
/// hyphen changed nothing, and what works is a LEFT-TO-RIGHT MARK on each side
/// of the dash - «١‎–‎٧» - which makes the dash itself strong-LTR and
/// stops it from carrying the paragraph's direction between the two numbers.
String hifzRangeText(HifzItem item, Settings s) => item.fromAyah == item.toAyah
    ? Tr.t('الآية {n}', <String, String>{'n': s.n(item.fromAyah)})
    : Tr.t('الآيات {r}', <String, String>{
        'r': '${s.n(item.fromAyah)}\u200E–\u200E${s.n(item.toAyah)}',
      });

/// The Arabic number word that goes with a count of ayahs: one ayah, two
/// ayahs, three to ten ayahs, then the singular again from eleven up.
String _ayahWord(int n) {
  // English counts its own way; the Arabic forms below are for the Arabic line
  // only, and a translated template still carries whatever this returns.
  if (Tr.isEnglish) return n == 1 ? 'verse' : 'verses';
  // Arabic counts its verses in three forms; English has two, and the plural
  // is right from two upwards.
  if (Tr.isEnglish) return n == 1 ? 'verse' : 'verses';
  if (n == 1) return 'آية';
  if (n == 2) return 'آيتان';
  if (n >= 3 && n <= 10) return 'آيات';
  return 'آية';
}
