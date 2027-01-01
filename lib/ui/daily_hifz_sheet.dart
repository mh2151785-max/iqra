// The question, the answer, and the ayah again if the answer was no.
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import '../data/content.dart';
import '../data/daily_hifz.dart';
import '../data/daily_message.dart';
import '../data/home_ayah.dart';
import 'hifz_lesson_page.dart';
import 'quran_page.dart' show openReader, surahNameFor;
import '../core/clock.dart';
import '../core/settings.dart';

/// Shows the day's question, once. Returns when the sheet is closed, however it
/// was closed: dismissing it is an answer too, and it does not come back today.
///
/// The day is recorded only after the ayah has been read, and only if it has
/// been read: a question that cannot be shown must not burn the day it belonged
/// to. Before 27 December the day was written down first, so a cold start with
/// no content lost the question silently.
Future<void> maybeShowDailyHifz(BuildContext context) async {
  final DateTime now = appNow();
  final DailyHifz hifz = DailyHifz.instance;
  if (!hifz.shouldAsk(now)) return;
  final HifzSession? session = await hifz.session(now);
  if (session == null || !context.mounted) return;
  // The sitting is the lesson now. A question about a range he is memorising
  // opens the teacher - listen, repeat, hide, quiz, correct - and the answer it
  // records is the same answer the yes/no sheet recorded, so the spacing clock
  // is untouched. The sheet stays for the one question that has no range behind
  // it: yesterday's home ayah.
  final HifzQuestion first = session.questions.first;
  if (first.itemId != null) {
    await hifz.markShown(now);
    if (!context.mounted) return;
    final HifzLessonResult? result = await openHifzLesson(
      context,
      surah: first.ref.surah,
      fromAyah: first.ref.ayah,
      toAyah: first.ref.ayah,
      title: '${surahNameFor(first.ref.surah)} · '
          '${Tr.t('الآية {n}', <String, String>{'n': Settings.instance.n(first.ref.ayah)})}',
    );
    if (result == null) return;
    await hifz.answerFor(
      result == HifzLessonResult.done ? HifzAnswer.yes : HifzAnswer.no,
      now,
      itemId: first.itemId,
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext c) => _HifzSheet(session: session, now: now),
  );
}

/// The sheet on its own, so a harness can photograph it without opening a
/// modal route: the same widget the modal shows, at the same size.
@visibleForTesting
Widget dailyHifzSheetForTest(
        {required HifzSession session, required DateTime now}) =>
    _HifzSheet(session: session, now: now);

class _HifzSheet extends StatefulWidget {
  const _HifzSheet({required this.session, required this.now});
  final HifzSession session;
  final DateTime now;

  @override
  State<_HifzSheet> createState() => _HifzSheetState();
}

class _HifzSheetState extends State<_HifzSheet> {
  HifzAnswer? _answer;

  /// Which question of the sitting is on screen, and whether the sitting is
  /// over. The day is written down only when it is over: closing the sheet
  /// half-way leaves the rest due, so the next opening picks them up instead of
  /// losing them to a day that was already marked.
  int _index = 0;
  bool _finished = false;

  HifzQuestion get _q => widget.session.questions[_index];
  int get _total => widget.session.questions.length;

  /// One style for both answers, so neither can drift into looking preferred.
  ButtonStyle _pairStyle(BuildContext context) {
    final IqraPalette p = context.midad;
    final TextTheme t = Theme.of(context).textTheme;
    return OutlinedButton.styleFrom(
      backgroundColor: p.surface,
      foregroundColor: p.ink,
      side: BorderSide(color: p.hairline, width: 1),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(
        horizontal: IqraSpace.s4,
        vertical: IqraSpace.s3,
      ),
      textStyle: (t.bodyLarge ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
      ),
    ).copyWith(
      // One overlay for both, so a pressed or focused button tints the same way
      // on either side of the pair and neither reads as the chosen one.
      overlayColor: WidgetStatePropertyAll<Color>(
        p.ink.withValues(alpha: 0.06),
      ),
    );
  }

  Future<void> _pick(HifzAnswer a) async {
    setState(() => _answer = a);
    // The answer goes to the hifz item when there is one: «حفظته» starts or
    // advances the review spacing, «يحتاج مراجعة» sends it back to tomorrow.
    await DailyHifz.instance.answerFor(a, widget.now, itemId: _q.itemId);
  }

  /// Moves to the next question, or ends the sitting and records the day.
  Future<void> _next() async {
    if (_index + 1 < _total) {
      setState(() {
        _index += 1;
        _answer = null;
      });
      return;
    }
    await DailyHifz.instance.markShown(widget.now);
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final AyahRef ref = _q.ref;
    final String name = surahNameFor(ref.surah);
    final String reference = ayahReference(
      name.isEmpty ? Content.instance.surahNameOf(ref.surah) : name,
      ref.ayah,
    );
    // One name for one feature: this sheet is the hifz, and the Quran tab
    // calls it «الحفظ» too. It used to be called «آية الأمس» on the fallback
    // question, which named the wrong thing - and that fallback is gone.
    final String title =
        _q.review ? Tr.t('مراجعة الحفظ') : Tr.t('الحفظ');
    final String ask = Tr.t('هل حفظت هذه الآية؟');
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          IqraSpace.s5,
          0,
          IqraSpace.s5,
          IqraSpace.s5,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_answer == null) ...<Widget>[
              Text(title, style: t.titleLarge),
              const SizedBox(height: 6),
              Text(
                ask,
                style: t.bodyMedium?.copyWith(height: 1.7),
              ),
              const SizedBox(height: 4),
              Text(
                reference,
                style: t.bodySmall?.copyWith(color: p.inkSecondary),
              ),
              const SizedBox(height: IqraSpace.s4),
              // The pair is even-handed on purpose: «yes» and «no» are two
              // answers to one question, not a recommended action and a way
              // out. A filled «نعم» beside an outlined «لا» made one of them
              // the app's opinion, and the owner asked for two identical
              // buttons on 27 December - same width, same height, same 1 dp
              // navy border, same white ground, same ink and weight.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pick(HifzAnswer.yes),
                      style: _pairStyle(context),
                      child: Text(Tr.t('حفظته')),
                    ),
                  ),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pick(HifzAnswer.no),
                      style: _pairStyle(context),
                      child: Text(Tr.t('يحتاج مراجعة')),
                    ),
                  ),
                ],
              ),
              ),
            ] else ...<Widget>[
              Text(
                _answer == HifzAnswer.yes
                    ? Tr.t('أحسنت بارك الله فيك')
                    : title,
                style: t.titleLarge,
              ),
              const SizedBox(height: 8),
              if (_answer == HifzAnswer.yes)
                Text(
                  reference,
                  style: t.bodySmall?.copyWith(color: p.inkSecondary),
                )
              else ...<Widget>[
                Text(
                  _q.ayah.text,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'UthmanicHafs',
                    fontSize: 22,
                    height: 2.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  reference,
                  style: t.bodySmall?.copyWith(color: p.inkSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  DailyHifz.instance.nudge(widget.now),
                  style: t.bodySmall?.copyWith(height: 1.7),
                ),
              ],
              const SizedBox(height: IqraSpace.s3),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        openReader(
                          context,
                          surah: ref.surah,
                          ayah: ref.ayah,
                        );
                      },
                      style: _pairStyle(context),
                      child: Text(Tr.t('افتح في المصحف')),
                    ),
                  ),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: _pairStyle(context),
                      child: Text(Tr.t('تم')),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
