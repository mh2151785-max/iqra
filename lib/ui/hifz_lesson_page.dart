// The memorisation lesson: the six screens a teacher would give.
//
// Owner, 1 January, then again after the design pass: it should teach, not just
// say "memorise from ayah X to ayah Y". The six screens, in his order:
//
//   1. today        three tracks - the new lesson, the recent revision, the
//                   older material in rotation - and one way in
//   2. listen       one loop, set by him: the ayah recited a word at a time, a
//                   pause as long as the ayah took, again; three rounds at 0.75x
//   3. recall       the text taken away, ghost lines in its own shape, and a
//                   hint that climbs one word, then two, then the whole ayah
//   4. test         production, not recognition: the opening only, the rest from
//                   his own memory, then the ayah to compare against
//   5. result       what he missed, marked on the verse, each word able to be
//                   told «ليست غلطة», and the review ladder it starts
//   6. repeat       the gaps are his own weak words, in their places
//
// It is offline by design: the pacing is a clock and the gaps are the lesson's
// own, so nothing here waits on a network. The three haptic states are the
// qibla's: a light tick on every tap, two quick ticks when right, one longer
// pulse when wrong, and nothing while the text is revealing or the result is
// drawing.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/haptics.dart';
import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/content.dart';
import '../data/hifz_lesson.dart';
import 'quran_page.dart' show surahNameFor;
import 'widgets.dart';

enum HifzLessonResult { done, needsWork }

/// The verse ink on a dark page: warm off-white, never pure white. Pure white on
/// black is the harshest pair there is, and this is read for minutes at a time.
const Color _kWarmInk = Color(0xFFF1EADF);

/// Opens the teacher over one range.
Future<HifzLessonResult?> openHifzLesson(
  BuildContext context, {
  required int surah,
  required int fromAyah,
  required int toAyah,
  required String title,
  DateTime? today,
}) {
  return Navigator.of(context).push<HifzLessonResult>(
    MaterialPageRoute<HifzLessonResult>(
      fullscreenDialog: true,
      builder: (BuildContext c) => HifzLessonPage(
        surah: surah,
        fromAyah: fromAyah,
        toAyah: toAyah,
        title: title,
        today: today,
      ),
    ),
  );
}

class HifzLessonPage extends StatefulWidget {
  const HifzLessonPage({
    super.key,
    required this.surah,
    required this.fromAyah,
    required this.toAyah,
    required this.title,
    this.today,
  });

  final int surah;
  final int fromAyah;
  final int toAyah;
  final String title;

  /// The day the sitting counts as. A test states it; the app takes the clock.
  final DateTime? today;

  @override
  State<HifzLessonPage> createState() => _HifzLessonPageState();
}

class _HifzLessonPageState extends State<HifzLessonPage> {
  late final DateTime _today = hifzDay(widget.today ?? DateTime.now());

  /// 0 today, 1 listen, 2 recall, 3 test, 4 result, 5 repeat.
  int _step = 0;

  HifzDayPlan? _plan;
  String _newText = '';
  int? _working; // the ayah being taught
  HifzLesson? _lesson;
  bool _loading = true;

  // listen
  bool _playing = false;
  bool _hidden = false;
  int _lit = -1;
  int _round = 1;
  static const int kRounds = 3;
  static const List<double> kSpeeds = <double>[0.75, 1.0, 1.25];
  int _speedIndex = 0;
  Timer? _pace;

  // test
  bool _comparing = false;
  final Set<int> _marked = <int>{};

  // repeat
  HifzLesson? _repeatLesson;
  int? _picked;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pace?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    await HifzSittings.instance.load();
    final HifzDayPlan plan = HifzDayPlan.forRange(
      surah: widget.surah,
      from: widget.fromAyah,
      to: widget.toAyah,
      sittings: HifzSittings.instance,
      today: _today,
    );
    String newText = '';
    final int? first = plan.newAyah;
    if (first != null) {
      final Ayah? a = await Content.instance.ayahAt(widget.surah, first);
      newText = a?.text ?? '';
    }
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _newText = newText;
      _loading = false;
    });
  }

  // ---- haptics

  Future<void> _pulse(LessonTap tap) async {
    final List<int> pattern = hapticPatternFor(tap);
    for (final int ms in pattern) {
      await hapticTick(ms: ms);
      if (ms != pattern.last) {
        await Future<void>.delayed(const Duration(milliseconds: 70));
      }
    }
  }

  // ---- moving between the six screens

  Future<void> _begin(int ayah) async {
    await _pulse(LessonTap.touch);
    final Ayah? a = await Content.instance.ayahAt(widget.surah, ayah);
    if (!mounted) return;
    if (a == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Tr.t('تعذّر قراءة الآية الآن.'))),
      );
      return;
    }
    _pace?.cancel();
    setState(() {
      _working = ayah;
      _lesson = HifzLesson(text: a.text, title: widget.title);
      _step = 1;
      _playing = false;
      _hidden = false;
      _lit = -1;
      _round = 1;
      _comparing = false;
      _marked.clear();
      _picked = null;
      _checked = false;
    });
    _startPacing();
  }

  void _go(int step) {
    _pace?.cancel();
    setState(() {
      _step = step;
      _playing = false;
      _lit = -1;
    });
  }

  /// The end of the lesson: what he missed, what he cleared, and the rung of the
  /// ladder it starts, written once.
  Future<void> _finish() async {
    final HifzLesson? l = _lesson;
    if (l == null) return;
    final Set<int> weak = l.weakPositions.toSet();
    await HifzSittings.instance.finish(
      surah: widget.surah,
      ayah: _working ?? widget.fromAyah,
      hints: l.hints,
      missed: <int>{...l.missed, ..._marked},
      cleared: l.cleared,
      today: _today,
    );
    if (!mounted) return;
    Navigator.of(context).pop(
      weak.isEmpty && _marked.isEmpty
          ? HifzLessonResult.done
          : HifzLessonResult.needsWork,
    );
  }

  // ---- the loop

  void _startPacing() {
    _pace?.cancel();
    setState(() {
      _playing = true;
      if (_lit < 0) _lit = 0;
    });
    _pace = Timer.periodic(
      Duration(milliseconds: HifzLesson.paceMs ~/ kSpeeds[_speedIndex]),
      (Timer t) {
        if (!mounted) return;
        setState(() {
          final int words = _lesson?.words.length ?? 0;
          _lit++;
          if (_lit >= words) {
            if (_round < kRounds) {
              _round++;
              _lit = 0;
            } else {
              _lit = -1;
              _playing = false;
              t.cancel();
            }
          }
        });
      },
    );
  }

  void _stopPacing() {
    _pace?.cancel();
    setState(() {
      _playing = false;
      _lit = -1;
    });
  }

  void _cycleSpeed() {
    _pulse(LessonTap.touch);
    setState(() => _speedIndex = (_speedIndex + 1) % kSpeeds.length);
    if (_playing) _startPacing();
  }

  // ---- what the result says the review does

  String get _scheduleLine {
    final List<int> after = kReviewLadderDays.skip(1).toList();
    return Tr.t('المراجعة غدًا، ثم بعد {list} يومًا', <String, String>{
      'list': Tr.listJoin(<int>[...after].map(Settings.instance.n).toList()),
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return switch (_step) {
      0 => _day(context),
      1 => _listen(context),
      2 => _recall(context),
      3 => _test(context),
      4 => _result(context),
      _ => _repeat(context),
    };
  }

  // ------------------------------------------------------------------ 1. today

  Widget _day(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzDayPlan? plan = _plan;
    final Settings s = Settings.instance;
    String ref(int ayah) =>
        '${surahNameFor(widget.surah)} · ${Tr.t('الآية {n}', <String, String>{'n': s.n(ayah)})}';
    final int? start = plan?.newAyah ?? plan?.due.firstOrNull;
    return _Frame(
      title: Tr.t('الحفظ'),
      step: 0,
      onBack: () => Navigator.of(context).pop(),
      action: _Primary(
        Tr.t('ابدأ الدرس الجديد'),
        icon: Icons.play_arrow_rounded,
        on: start != null,
        onTap: start == null ? null : () => _begin(start),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          Text(Tr.t('عمل اليوم'), style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 6),
          Text(
            Tr.t('الدرس ست خطوات: عمل اليوم، ثم اسمع وأعد، ثم قلها من حفظك، ثم اختبر نفسك، ثم نتيجتك، ثم إعادة ما أخطأت فيه.'),
            style: t.bodySmall?.copyWith(color: p.inkTertiary, height: 1.6),
          ),
          const SizedBox(height: 10),
          if (plan?.newAyah != null)
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.accentContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(Tr.t('جديد'),
                            style: t.bodySmall
                                ?.copyWith(color: p.onAccentContainer)),
                      ),
                      const SizedBox(width: 8),
                      Text(ref(plan!.newAyah!),
                          style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ],
                  ),
                  if (_newText.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      _newText.replaceAll('\n', ' '),
                      textAlign: TextAlign.start,
                      textDirection: TextDirection.rtl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: IqraFonts.mushaf,
                        fontSize: 22,
                        height: 1.9,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? _kWarmInk
                            : p.ink,
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            IqraCard(
              color: p.surfaceSunken,
              child: Text(Tr.t('هذا النطاق كله محفوظ. الدور الآن على المراجعة.'),
                  style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
            ),
          if (plan != null && plan.recent.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.history_rounded, size: 18, color: p.inkSecondary),
                      const SizedBox(width: 8),
                      Text(Tr.t('مراجعة الدروس الأخيرة'),
                          style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                      const Spacer(),
                      Text(
                          Tr.t('{n} دروس',
                              <String, String>{'n': s.n(plan.recent.length)}),
                          style: t.bodyMedium),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final int a in plan.recent)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: p.accent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(ref(a), style: t.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (plan != null && plan.rotation.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            IqraCard(
              color: p.surfaceSunken,
              child: Row(
                children: <Widget>[
                  Icon(Icons.autorenew_rounded, size: 18, color: p.inkSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(Tr.t('مراجعة قديمة'),
                            style:
                                t.bodyMedium?.copyWith(color: p.inkSecondary)),
                        const SizedBox(height: 4),
                        Text(
                            Tr.t('التالي: {r}',
                                <String, String>{'r': ref(plan.rotation.first)}),
                            style: t.bodyLarge),
                      ],
                    ),
                  ),
                  Text(
                      Tr.t('{n} في الدوران',
                          <String, String>{'n': s.n(plan.rotation.length)}),
                      style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Center(
            child: Text(
                plan == null || plan.items == 0
                    ? ''
                    : Tr.t('نحو {n} دقيقة لليوم كله',
                        <String, String>{'n': s.n(plan.minutes)}),
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- 2. listen

  Widget _listen(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    return _Frame(
      title: Tr.t('اسمع وأعد'),
      step: 1,
      onBack: () => _go(0),
      action: _Primary(Tr.t('انتهيت من التكرار'),
          icon: Icons.check_rounded, onTap: () => _go(2)),
      secondary: _quiet(
        context,
        _hidden ? Tr.t('أظهر الآية') : Tr.t('أخفِ الآية'),
        icon: _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        onTap: () {
          _pulse(LessonTap.touch);
          setState(() => _hidden = !_hidden);
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: IqraCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Align(
                alignment: const Alignment(0, -0.2),
                child: _hidden
                    ? _GhostLines(
                        count: _lineCount(
                          context,
                          l.text,
                          MediaQuery.sizeOf(context).width - 64,
                        ),
                      )
                    : _AyahText(
                        words: l.words,
                        lit: _lit,
                        marked: const <int>{},
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          IqraCard(
            child: Row(
              children: <Widget>[
                GestureDetector(
                  onTap: () {
                    _pulse(LessonTap.touch);
                    if (_playing) {
                      _stopPacing();
                    } else {
                      _startPacing();
                    }
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration:
                        BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                    child: Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: cs.onPrimary,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                          Tr.t('يعيدها لك {n} مرات',
                              <String, String>{'n': Settings.instance.n(kRounds)}),
                          style: t.bodyMedium?.copyWith(color: p.ink)),
                      const SizedBox(height: 2),
                      Text(Tr.t('بعد كل مرة وقفة بقدرها'),
                          style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _cycleSpeed,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.surfaceSunken,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_speedLabel(Settings.instance, kSpeeds[_speedIndex]),
                        style: t.bodyMedium),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              // The bars are the rounds: one fills as each round is reached, so
              // the three marks and «الدورة ١ من ٣» always say the same thing.
              for (int i = 0; i < kRounds; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Container(
                    width: 26,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < _round ? p.accent : p.hairline,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              const Spacer(),
              Text(
                  Tr.t('الدورة {a} من {b}', <String, String>{
                    'a': Settings.instance.n(math.min(_round, kRounds)),
                    'b': Settings.instance.n(kRounds),
                  }),
                  style: t.bodySmall?.copyWith(color: p.inkSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- 3. recall

  Widget _recall(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    final bool done = l.revealed;
    return _Frame(
      title: Tr.t('قلها من حفظك'),
      step: 2,
      onBack: () => _go(1),
      // One button that counts what it has given, and one that shows the ayah.
      // The hint button used to rename itself «كلمة واحدة» then «كلمتان» then
      // «أظهر الآية», which made one control read as three.
      action: done
          ? _Primary(Tr.t('اختبر نفسك'), icon: Icons.mic_none_rounded,
              onTap: () => _go(3))
          : _Primary(
              l.hints == 0
                  ? Tr.t('تلميح')
                  : Tr.t('تلميح آخر ({n})', <String, String>{
                      'n': Settings.instance.n(l.hints),
                    }),
              icon: Icons.lightbulb_outline,
              onTap: l.revealed
                  ? null
                  : () {
                      _pulse(LessonTap.touch);
                      setState(l.takeHint);
                    },
            ),
      secondary: l.revealed
          ? null
          : _quiet(context, Tr.t('أظهر الآية'),
              icon: Icons.visibility_outlined,
              onTap: () {
                _pulse(LessonTap.touch);
                setState(() {
                  while (!l.revealed) {
                    l.takeHint();
                  }
                });
              }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // No surah name and no ayah number: they are a hint too, and the
          // whole point of this screen is that nothing names the ayah.
          Text(Tr.t('الآية التي حفظتها الآن'),
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          Expanded(
            child: IqraCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  // The ghost and the hint are one group at the foot of the
                  // card: the shape of the ayah, and under it what he has been
                  // given of it so far.
                  const Spacer(),
                  if (l.revealed)
                    _AyahText(words: l.words, lit: -1, marked: const <int>{})
                  else
                    _GhostLines(
                      count: _lineCount(
                        context,
                        l.text,
                        MediaQuery.sizeOf(context).width - 80,
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (l.hintWords.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.surfaceSunken,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.lightbulb_outline,
                              size: 18, color: p.warning),
                          const SizedBox(width: 8),
                          Text(Tr.t('تبدأ بـ'),
                              style:
                                  t.bodySmall?.copyWith(color: p.inkSecondary)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l.hintWords.join(' '),
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: IqraFonts.mushaf,
                                fontSize: 22,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
                l.hints == 0
                    ? Tr.t('بلا تلميح حتى الآن')
                    : Tr.t('أخذت {n} تلميحًا، ويُحسب في نتيجتك',
                        <String, String>{'n': Settings.instance.n(l.hints)}),
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------- 4. test

  Widget _test(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return _Frame(
      title: Tr.t('اختبر نفسك'),
      step: 3,
      onBack: () => _go(2),
      action: _comparing
          ? _Primary(Tr.t('إلى النتيجة'), icon: Icons.arrow_forward_rounded,
              onTap: () => _go(4))
          : _Primary(Tr.t('أكملت الآية'), icon: Icons.check_rounded, onTap: () {
              _pulse(LessonTap.touch);
              setState(() => _comparing = true);
            }),
      secondary: _comparing
          ? null
          : _quiet(context, Tr.t('أظهر الآية وأقارن'),
              icon: Icons.visibility_outlined,
              onTap: () {
                _pulse(LessonTap.touch);
                setState(() => _comparing = true);
              }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
              _comparing
                  ? Tr.t('المس الكلمة التي أخطأت فيها، أو تجاوز إن لم تخطئ. التعليم اختياري، وما لم تعلّمه لا يُحسب عليك.')
                  : Tr.t('قلها بصوتك من أولها، والباقي من حفظك'),
              style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          const SizedBox(height: 14),
          Expanded(
            child: IqraCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 40),
                  if (_comparing)
                    _AyahText(
                      words: l.words,
                      lit: -1,
                      marked: _marked,
                      onTapWord: (int i) {
                        _pulse(LessonTap.touch);
                        setState(() {
                          if (!_marked.remove(i)) _marked.add(i);
                        });
                      },
                    )
                  else ...<Widget>[
                    // Production, not recognition: the opening only.
                    Text(
                      '${l.words.take(3).join(' ')} …',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: IqraFonts.mushaf,
                        fontSize: 27,
                        height: 1.95,
                        fontWeight: FontWeight.w400,
                        color: dark ? _kWarmInk : p.ink,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _GhostLines(
                      count: math.max(
                          1,
                          _lineCount(context, l.text,
                                  MediaQuery.sizeOf(context).width - 80) -
                              1),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
                _comparing
                    ? Tr.t('ما تُعلّمه الآن هو ما تعود إليه المراجعة')
                    : Tr.t('ثم تظهر الآية، وتعلّم منها ما أخطأت فيه'),
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- 5. result

  Widget _result(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    final Set<int> weak = <int>{...l.weakPositions, ..._marked};
    return _Frame(
      title: Tr.t('النتيجة'),
      step: 4,
      onBack: () => _go(3),
      // One action, chosen by the outcome: he missed, so the repeat is the way
      // on; he did not, so the sitting is recorded and done.
      action: weak.isEmpty
          ? _Primary(Tr.t('تم، سجّل المراجعة'),
              icon: Icons.check_rounded, onTap: _finish)
          : _Primary(Tr.t('أعد ما أخطأت فيه'),
              icon: Icons.replay_rounded,
              onTap: () {
                _pulse(LessonTap.touch);
                setState(() {
                  // The words that go to the repeat are the ones the result
                  // named: what the quiz missed and what he marked himself.
                  _repeatLesson = HifzLesson.repeatOf(
                    l,
                    weak.toList()..sort((int a, int b) => a.compareTo(b)),
                  );
                  _picked = null;
                  _checked = false;
                  _step = 5;
                });
              }),
      // Three ways out, and each says what it does: the repeat, recording the
      // sitting, or leaving to the list with nothing written.
      secondary: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (weak.isNotEmpty)
            _quiet(context, Tr.t('تم، سجّل المراجعة'), onTap: _finish),
          _quiet(context, Tr.t('إلى القائمة بلا تسجيل'),
              onTap: () => Navigator.of(context).pop()),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Spacer(),
          Text(Tr.t('ما أخطأت فيه - بحسب ما علّمته أنت، لا بحسب سماع'),
              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          const SizedBox(height: 10),
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: _AyahText(
              words: l.words,
              lit: -1,
              marked: weak,
            ),
          ),
          const SizedBox(height: 12),
          for (final int i in weak.toList()..sort())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IqraCard(
                color: p.surfaceSunken,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: <Widget>[
                    Text(l.words[i],
                        style: TextStyle(
                            fontFamily: IqraFonts.mushaf,
                            fontSize: 22,
                            color: p.ink)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _pulse(LessonTap.touch);
                        setState(() {
                          l.clearMiss(i);
                          _marked.remove(i);
                        });
                      },
                      child: Text(Tr.t('ليست غلطة'),
                          style:
                              t.bodySmall?.copyWith(color: p.inkSecondary)),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          IqraCard(
            color: p.surfaceSunken,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Icon(Icons.event_repeat_outlined,
                    size: 18, color: p.inkSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_scheduleLine,
                      style:
                          t.bodySmall?.copyWith(color: p.inkSecondary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(_summaryLine(l, weak), style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          const Spacer(),
        ],
      ),
    );
  }

  String _summaryLine(HifzLesson l, Set<int> weak) {
    final Settings s = Settings.instance;
    final String hints = switch (l.hints) {
      0 => Tr.t('بلا تلميح'),
      1 => Tr.t('تلميح واحد'),
      2 => Tr.t('تلميحان'),
      _ => Tr.t('{n} تلميحات', <String, String>{'n': s.n(l.hints)}),
    };
    if (weak.isEmpty) return Tr.t('{h}، والآية تامة', <String, String>{'h': hints});
    final String words = switch (weak.length) {
      1 => Tr.t('وكلمة واحدة تحتاج إعادة'),
      2 => Tr.t('وكلمتان تحتاجان إعادة'),
      _ => Tr.t('و{n} كلمات تحتاج إعادة',
          <String, String>{'n': s.n(weak.length)}),
    };
    return Tr.t('{h}، {w}', <String, String>{'h': hints, 'w': words});
  }

  // ----------------------------------------------------------------- 6. repeat

  Widget _repeat(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzLesson? l = _repeatLesson;
    if (l == null) return const SizedBox.shrink();
    final List<int> gaps = l.blanks;
    final bool ready = l.isDone;
    final bool right = _checked && l.missed.isEmpty;
    return _Frame(
      title: Tr.t('أعد ما أخطأت فيه'),
      step: 5,
      onBack: () => _go(4),
      action: _Primary(
        _checked
            ? (right ? Tr.t('تم، سجّل الإعادة') : Tr.t('حاول مرة أخرى'))
            : Tr.t('تحقق'),
        icon: Icons.check_rounded,
        on: _checked || ready,
        onTap: () {
          if (!_checked) {
            _pulse(LessonTap.touch);
            setState(() => _checked = true);
            return;
          }
          if (right) {
            _finish();
            return;
          }
          // A second attempt at the same gaps, cleanly: the words go back to
          // the row and the marks come off.
          setState(() {
            _checked = false;
            _picked = null;
            l.placed.clear();
            l.missed.clear();
          });
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
              _checked
                  ? (right
                      ? Tr.t('كل الكلمات في مواضعها. سيُسجَّل أن الإعادة تامة.')
                      : Tr.t('الكلمات المعلَّمة بالأحمر ليست في مواضعها. لك محاولة أخرى، ولا يُسجَّل شيء حتى تُتمها.'))
                  : Tr.t('ضع الكلمة التي أخطأت فيها في مكانها، ثم اضغط تحقق. تحقق يريد كل الفراغات مملوءة.'),
              style: t.bodyMedium?.copyWith(
                color: _checked && !right ? p.error : p.inkSecondary,
              )),
          const SizedBox(height: 14),
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            child: _ClozeText(
              lesson: l,
              gaps: gaps,
              checked: _checked,
              onTapGap: (int pos) {
                final int? picked = _picked;
                if (picked == null || _checked) return;
                _pulse(l.place(picked, pos) ? LessonTap.right : LessonTap.wrong);
                setState(() {
                  if (l.placed.containsKey(pos)) _picked = null;
                });
              },
            ),
          ),
          const SizedBox(height: 18),
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(_checked ? Tr.t('ما وقع') : Tr.t('الكلمة الناقصة'),
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 12),
                if (l.bankPositions.every(l.placed.containsValue))
                  Text(Tr.t('كل الكلمات في الآية الآن.'),
                      style: t.bodySmall?.copyWith(color: p.inkTertiary))
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      for (final int w in l.bankPositions)
                        if (!l.placed.containsValue(w))
                          GestureDetector(
                            onTap: _checked
                                ? null
                                : () {
                                    _pulse(LessonTap.touch);
                                    setState(() => _picked = w);
                                  },
                            // A word is a raised chip with an edge; a gap is a
                            // sunken slot. They were the same shape before, so
                            // the screen did not say which was which.
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 12),
                              decoration: BoxDecoration(
                                color: _picked == w
                                    ? p.accentContainer
                                    : p.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _picked == w ? p.accent : p.hairline,
                                  width: _picked == w ? 1.4 : 1,
                                ),
                              ),
                              child: Text(l.words[w],
                                  style: TextStyle(
                                      fontFamily: IqraFonts.mushaf,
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
          Center(
            child: Text(Tr.t('الكلمة التي علّمتها بنفسك'),
                style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          ),
        ],
      ),
    );
  }

  /// The lines the real ayah takes at this width, so the ghost is the shape of
  /// the page he is recalling rather than a fixed number of bars.
  int _lineCount(BuildContext context, String text, double width) {
    final TextStyle style = TextStyle(
      fontFamily: IqraFonts.mushaf,
      fontSize: 27,
      height: 1.95,
      color: context.midad.ink,
    );
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: math.max(120, width));
    final int n = tp.computeLineMetrics().length;
    tp.dispose();
    return n.clamp(1, 6);
  }
}

/// The speed as the control writes it: «٠٫٧٥×» in Arabic, «0.75×» in English -
/// the app's own decimal formatter, so the separator follows the language the
/// way it does on every other number.
String _speedLabel(Settings s, double v) =>
    '${fmtDecimal(v, latin: s.latinDigits, decimals: 2)}×';

// ---------------------------------------------------------------- the frame

/// The grid the six screens share: one header with a way back, one body, and
/// the action area at the bottom with one primary and at most one quiet way
/// sideways.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.step,
    required this.child,
    required this.action,
    this.secondary,
    this.onBack,
  });

  final String title;
  final int step;
  final Widget child;
  final Widget action;
  final Widget? secondary;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              IqraSpace.s5, IqraSpace.s2, IqraSpace.s5, IqraSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: onBack,
                    // Back points the way the language reads: right in Arabic,
                    // left in English. A forward arrow on an English screen
                    // says «onward», which is the opposite of what it does.
                    icon: Icon(
                      Tr.isEnglish ? Icons.arrow_back : Icons.arrow_forward,
                      size: 20,
                    ),
                    color: p.inkSecondary,
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Text(title,
                        textAlign: TextAlign.end,
                        style: t.titleMedium?.copyWith(color: p.ink)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  for (int i = 0; i < 6; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: Container(
                        width: i == step ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i <= step ? p.accent : p.hairline,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: IqraSpace.s4),
              Expanded(child: child),
              const SizedBox(height: IqraSpace.s3),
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
  const _Primary(this.label, {this.icon, this.onTap, this.on = true});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: on ? onTap : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(label,
                style: t.titleMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onPrimary)),
            if (icon != null) ...<Widget>[
              const SizedBox(width: 8),
              Icon(icon,
                  size: 20, color: Theme.of(context).colorScheme.onPrimary),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _quiet(BuildContext context, String label,
    {IconData? icon, VoidCallback? onTap}) {
  final TextTheme t = Theme.of(context).textTheme;
  final IqraPalette p = context.midad;
  return TextButton(
    onPressed: onTap,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
        if (icon != null) ...<Widget>[
          const SizedBox(width: 6),
          Icon(icon, size: 18, color: p.inkSecondary),
        ],
      ],
    ),
  );
}

// ------------------------------------------------------------- the ayah, drawn

/// The verse, one word at a time: the pacing lights a word, and the result marks
/// the ones he missed. Never bold, never shrunk, and on a dark page the ink is
/// warm off-white.
class _AyahText extends StatelessWidget {
  const _AyahText({
    required this.words,
    required this.lit,
    required this.marked,
    this.onTapWord,
  });

  final List<String> words;
  final int lit;
  final Set<int> marked;
  final void Function(int index)? onTapWord;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color ink = dark ? _kWarmInk : p.ink;
    // A word is a box of its own, so the pacing's light is the word's own box -
    // ascenders, marks and all - and a tap lands on a word rather than on a
    // character inside a paragraph.
    return Wrap(
      alignment: WrapAlignment.center,
      runSpacing: 2,
      spacing: 2,
      children: <Widget>[
        for (int i = 0; i < words.length; i++)
          GestureDetector(
            key: ValueKey<String>('lesson-word-$i'),
            onTap: onTapWord == null ? null : () => onTapWord!(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: i == lit
                  ? BoxDecoration(
                      color: p.accentContainer,
                      borderRadius: BorderRadius.circular(6),
                    )
                  : null,
              child: Text(
                words[i],
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: IqraFonts.mushaf,
                  fontSize: 27,
                  height: 1.9,
                  fontWeight: FontWeight.w400,
                  color: ink,
                  decoration: marked.contains(i)
                      ? TextDecoration.underline
                      : TextDecoration.none,
                  decorationColor: p.warning,
                  decorationThickness: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The ayah with the gaps he has to fill, at his own weak words.
class _ClozeText extends StatelessWidget {
  const _ClozeText({
    required this.lesson,
    required this.gaps,
    required this.onTapGap,
    this.checked = false,
  });

  final HifzLesson lesson;
  final List<int> gaps;
  final void Function(int position) onTapGap;

  /// After «تحقق»: a gap he got wrong is marked, and a gap he got right keeps
  /// its word.
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color ink = dark ? _kWarmInk : p.ink;
    return RichText(
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
          fontFamily: IqraFonts.mushaf,
          fontSize: 27,
          height: 1.95,
          fontWeight: FontWeight.w400,
          color: ink,
        ),
        children: <InlineSpan>[
          for (int i = 0; i < lesson.words.length; i++)
            if (gaps.contains(i))
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: GestureDetector(
                  onTap: () => onTapGap(i),
                  child: Container(
                    width: 64,
                    height: 30,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lesson.placed.containsKey(i)
                          ? p.accentContainer
                          : p.surfaceSunken,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: checked
                            ? (lesson.missed.contains(i) ? p.error : p.success)
                            : p.hairline,
                        width: checked ? 1.4 : 1,
                      ),
                    ),
                    child: lesson.placed.containsKey(i)
                        ? Text(lesson.words[i],
                            style: TextStyle(
                                fontFamily: IqraFonts.mushaf,
                                fontSize: 19,
                                color: p.ink))
                        : null,
                  ),
                ),
              )
            else
              TextSpan(text: '${lesson.words[i]} '),
        ],
      ),
    );
  }
}

/// The lines the ayah occupies, drawn empty: the shape of the page he is
/// recalling, with nothing on it to read.
class _GhostLines extends StatelessWidget {
  const _GhostLines({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    // The lines are the ayah's own shape: full width, then a line a little
    // shorter - the way a line of verse ends - and only the last line of three
    // or more is short enough to read as the end of a paragraph.
    double widthFor(int i) {
      if (count <= 1) return 0.82;
      if (i == count - 1) return count == 2 ? 0.94 : 0.62;
      return i.isEven ? 1.0 : 0.96;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: FractionallySizedBox(
              widthFactor: widthFor(i),
              child: Container(
                height: 20,
                decoration: BoxDecoration(
                  color: p.surfaceSunken,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
