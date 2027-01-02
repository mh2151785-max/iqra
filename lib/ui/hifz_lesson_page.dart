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
import '../data/audio.dart';
import '../data/content.dart';
import '../data/hifz_grade.dart';
import '../data/hifz_lesson.dart';
import 'hifz_typed_recall.dart';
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

  // the lesson's sound: one switch for the whole lesson, remembered, and the
  // three knobs that belong to the loop
  bool _audioOn = Settings.instance.hifzAudio;
  int _repeats = Settings.instance.hifzRepeats;
  double _speed = Settings.instance.hifzSpeed;
  static const double kSpeedMin = 0.5;
  static const double kSpeedMax = 2.0;
  static const double kSpeedStep = 0.25;
  static const int kRepeatsMax = 10;

  // listen
  bool _playing = false;
  bool _hidden = false;
  bool _inGap = false;
  int _lit = -1;
  int _round = 1;
  int? _passes;
  Timer? _pace;

  // test: the typed recall and what it graded. Nothing on that screen is a
  // number; the numbers arrive here, on the result.
  final GlobalKey<TypedRecallState> _testKey = GlobalKey<TypedRecallState>();
  AyahGrade? _grade;
  bool _testDone = false;
  int _listens = 0;
  int _hintTaps = 0;
  bool _audioFailed = false;

  /// The words he told us were not mistakes, so the result can take them off
  /// the marks and the repeat.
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
    // The lesson does not leave the recitation playing behind it.
    AudioService.instance.player.pause();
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
      _inGap = false;
      _lit = -1;
      _round = 1;
      _grade = null;
      _testDone = false;
      _listens = 0;
      _hintTaps = 0;
      _marked.clear();
      _picked = null;
      _checked = false;
    });
    // No autoplay: the lesson opens silent, and the ayah is heard when he asks
    // for it. A screen that starts talking by itself takes the choice away.
  }

  void _go(int step) {
    _pace?.cancel();
    setState(() {
      _step = step;
      _playing = false;
      _inGap = false;
      _lit = -1;
    });
  }

  /// The end of the lesson: what he missed, what he cleared, and the rung of the
  /// ladder it starts, written once.
  Future<void> _finish() async {
    final HifzLesson? l = _lesson;
    if (l == null) return;
    final Set<int> weak = _weakPositions(l);
    final int ayah = _working ?? widget.fromAyah;
    final HifzSitting? before = HifzSittings.instance.at(widget.surah, ayah);
    await HifzSittings.instance.finish(
      surah: widget.surah,
      ayah: ayah,
      hints: l.hints + _hintTaps + _listens,
      missed: weak,
      cleared: l.cleared,
      strength: _strengths(before, l),
      today: _today,
    );
    if (!mounted) return;
    Navigator.of(context).pop(
      weak.isEmpty ? HifzLessonResult.done : HifzLessonResult.needsWork,
    );
  }

  // ---- the loop

  /// The ayah's window in the recitation, in milliseconds, from the timing map
  /// that ships with the app. Null when there is no map for this reciter.
  int? _ayahMs() {
    final List<AyahTiming>? t = AudioService.instance.timings;
    if (t == null) return null;
    final int ayah = _working ?? widget.fromAyah;
    for (final AyahTiming e in t) {
      if (e.ayah == ayah && e.endMs > e.startMs) return e.endMs - e.startMs;
    }
    return null;
  }

  /// Loads the surah's recitation and puts the player on this ayah. The app
  /// already plays recitation in the mushaf, so this uses the same player and
  /// the same per-ayah timings rather than inventing any: the lesson seeks to
  /// the ayah's own window and plays it.
  Future<bool> _loadRecitation() async {
    final AudioService a = AudioService.instance;
    final int ayah = _working ?? widget.fromAyah;
    final Recitation? rec = RecitationCatalogue.instance
            .byCode(Settings.instance.reciterCode) ??
        (RecitationCatalogue.instance.all.isEmpty
            ? null
            : RecitationCatalogue.instance.all.first);
    if (rec == null) return false;
    if (a.surah == widget.surah && a.recitation?.code == rec.code) {
      await a.seekToAyah(ayah);
    } else {
      final List<Ayah> ayahs = await Content.instance.ayahsOfSurah(widget.surah);
      if (ayahs.isEmpty) return false;
      await a.play(
        rec: rec,
        surahNo: widget.surah,
        name: surahNameFor(widget.surah),
        ayahCount: ayahs.length,
        startAyah: ayah,
      );
      Settings.instance.reciterCode = rec.code;
    }
    if (a.error != null) return false;
    if (a.timings == null || a.timings!.isEmpty) return false;
    await a.seekToAyah(ayah);
    return true;
  }

  /// Plays the ayah, once or as many times as the loop is set to. It starts
  /// only when he presses play: the lesson opens silent, and the switch at the
  /// top of it is the one thing that decides whether there is any sound.
  Future<void> _startPacing({int? passes}) async {
    _pace?.cancel();
    _passes = passes;
    if (!_audioOn) {
      setState(() {
        _playing = false;
        _inGap = false;
      });
      return;
    }
    setState(() {
      _playing = true;
      _inGap = false;
      _audioFailed = false;
    });
    final bool ok = await _loadRecitation();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _playing = false;
        _audioFailed = true;
      });
      return;
    }
    await AudioService.instance.setSpeed(_speed);
    if (!mounted) return;
    _pass();
  }

  /// One pass of the ayah, then the pause, then the next one.
  void _pass() {
    final AudioService a = AudioService.instance;
    final int len = _ayahMs() ?? 6000;
    a.player.play();
    _pace = Timer(Duration(milliseconds: (len / _speed).round()), () {
      if (!mounted || !_playing) return;
      a.player.pause();
      if (_round >= (_passes ?? _repeats)) {
        setState(() {
          _playing = false;
          _inGap = false;
          _passes = null;
        });
        return;
      }
      setState(() => _inGap = true);
      // The pause: the ayah's own length, plus about a second, so there is
      // time to say it himself before it comes again.
      _pace = Timer(
          Duration(milliseconds: ((len + 1000) / _speed).round()), () {
        if (!mounted || !_playing) return;
        setState(() {
          _round++;
          _inGap = false;
        });
        _loadRecitation().then((bool ok) {
          if (!mounted || !_playing) return;
          if (ok) {
            _pass();
          } else {
            setState(() {
              _playing = false;
              _audioFailed = true;
            });
          }
        });
      });
    });
  }

  void _stopPacing() {
    _pace?.cancel();
    AudioService.instance.player.pause();
    setState(() {
      _playing = false;
      _inGap = false;
      _passes = null;
    });
  }

  Future<void> _setAudio(bool on) async {
    _pulse(LessonTap.touch);
    setState(() => _audioOn = on);
    if (!on) _stopPacing();
    await Settings.instance.setHifzAudio(on);
  }

  Future<void> _setRepeats(int n) async {
    _pulse(LessonTap.touch);
    final int v = n.clamp(1, kRepeatsMax);
    setState(() {
      _repeats = v;
      if (_round > v) _round = v;
    });
    await Settings.instance.setHifzRepeats(v);
  }

  Future<void> _setSpeed(double v) async {
    _pulse(LessonTap.touch);
    final double next = (v.clamp(kSpeedMin, kSpeedMax) * 100).round() / 100;
    setState(() => _speed = next);
    await Settings.instance.setHifzSpeed(next);
    if (_playing) await AudioService.instance.setSpeed(next);
  }

  /// «اسمع» on the recall and the test: one pass of the ayah, and it is written
  /// down as help used - never as a mistake, because hearing it is what a
  /// teacher would do.
  void _listenOnce() {
    _listens++;
    _startPacing(passes: 1);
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
      top: _audioRow(context),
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
          // No time estimate: a number of minutes for the whole day was a
          // guess about him, and it was the one figure on the screen that no
          // part of the app could stand behind.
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
      top: _audioRow(context),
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
                        lit: -1,
                        marked: const <int>{},
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          IqraCard(
            child: Column(
              children: <Widget>[
                Row(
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
                        decoration: BoxDecoration(
                            color: _audioOn ? cs.primary : p.hairline,
                            shape: BoxShape.circle),
                        child: Icon(
                          _playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: _audioOn ? cs.onPrimary : p.inkDisabled,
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
                              _audioOn
                                  ? Tr.t('يعيدها لك {n} مرات',
                                      <String, String>{
                                        'n': Settings.instance.n(_repeats),
                                      })
                                  : Tr.t('الصوت مغلق، والآية أمامك'),
                              style: t.bodyMedium?.copyWith(color: p.ink)),
                          const SizedBox(height: 2),
                          Text(
                              _inGap
                                  ? Tr.t('وقفة، ثم تعود')
                                  : Tr.t('بعد كل مرة وقفة بقدرها'),
                              style:
                                  t.bodySmall?.copyWith(color: p.inkSecondary)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _setSpeed(_speed + kSpeedStep),
                      onLongPress: () => _setSpeed(_speed - kSpeedStep),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.surfaceSunken,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(_speedLabel(Settings.instance, _speed),
                            style: t.bodyMedium),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // The two knobs the loop has: how many times, and how fast.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                  children: <Widget>[
                    Text(Tr.t('التكرار'),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    const SizedBox(width: 8),
                    _Step(
                      icon: Icons.remove_rounded,
                      onTap: _repeats > 1 ? () => _setRepeats(_repeats - 1) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(Settings.instance.n(_repeats),
                          style: t.titleSmall?.copyWith(color: p.ink)),
                    ),
                    _Step(
                      icon: Icons.add_rounded,
                      onTap: _repeats < kRepeatsMax
                          ? () => _setRepeats(_repeats + 1)
                          : null,
                    ),
                    const SizedBox(width: 18),
                    Text(Tr.t('السرعة'),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                    const SizedBox(width: 8),
                    _Step(
                      icon: Icons.remove_rounded,
                      onTap: _speed > kSpeedMin
                          ? () => _setSpeed(_speed - kSpeedStep)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    _Step(
                      icon: Icons.add_rounded,
                      onTap: _speed < kSpeedMax
                          ? () => _setSpeed(_speed + kSpeedStep)
                          : null,
                    ),
                  ],
                  ),
                ),
              ],
            ),
          ),
          if (_audioFailed) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              Tr.t('التلاوة تحتاج اتصالًا بالإنترنت، والنص يعمل بدونه.'),
              textAlign: TextAlign.center,
              style: t.bodySmall?.copyWith(color: p.warning),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              // The bars are the rounds: one fills as each pass is reached, so
              // the marks and «الدورة ١ من ٣» always say the same thing.
              for (int i = 0; i < _repeats; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Container(
                    width: _repeats > 6 ? 16 : 26,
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
                    'a': Settings.instance.n(math.min(_round, _repeats)),
                    'b': Settings.instance.n(_repeats),
                  }),
                  style: t.bodySmall?.copyWith(color: p.inkSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  /// The switch at the top of the lesson: one control, the whole lesson, and
  /// the value it was left at the last time.
  Widget _audioRow(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return Row(
      children: <Widget>[
        Icon(
          _audioOn ? Icons.volume_up_outlined : Icons.volume_off_outlined,
          size: 18,
          color: _audioOn ? p.inkSecondary : p.inkTertiary,
        ),
        const SizedBox(width: 8),
        Text(Tr.t('الصوت'), style: t.bodyMedium?.copyWith(color: p.ink)),
        const SizedBox(width: 4),
        Switch(
          value: _audioOn,
          onChanged: _setAudio,
        ),
        const Spacer(),
        if (!_audioOn)
          Text(Tr.t('مغلق في الدرس كله'),
              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
      ],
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
      top: _audioRow(context),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              TextButton.icon(
                onPressed: () {
                  _pulse(LessonTap.touch);
                  _listenOnce();
                },
                icon: Icon(Icons.volume_up_outlined, size: 18, color: p.accent),
                label: Text(Tr.t('اسمع'),
                    style: t.bodyMedium?.copyWith(color: p.accent)),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(Tr.t('سماعها هنا يُحسب مساعدة، لا خطأ'),
                    style: t.bodySmall?.copyWith(color: p.inkTertiary)),
              ),
            ],
          ),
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
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    return _Frame(
      title: Tr.t('اختبر نفسك'),
      step: 3,
      onBack: () => _go(2),
      // One way on, and it says what it does. The test screen carries no score
      // and no percentage: the number belongs on the result, where the ayah it
      // came from is on the same page.
      action: _testDone
          ? _Primary(Tr.t('إلى النتيجة'),
              icon: Icons.arrow_forward_rounded, onTap: () => _go(4))
          : _Primary(Tr.t('انتهيت من الكتابة'),
              icon: Icons.check_rounded, onTap: _endTest),
      child: TypedRecall(
        key: _testKey,
        expected: l.words,
        ayahNumber: _working ?? widget.fromAyah,
        onListen: () {
          _pulse(LessonTap.touch);
          _listenOnce();
        },
        onHelp: () {
          _hintTaps++;
        },
        onTick: () => _pulse(LessonTap.touch),
        onGrade: (AyahGrade g) {
          final bool finished = _testKey.currentState?.done ?? false;
          setState(() {
            _grade = g;
            _testDone = finished;
          });
        },
      ),
    );
  }

  /// «انتهيت من الكتابة»: the rest of the ayah is counted as missing, so a test
  /// he stops early still says what he did not write.
  void _endTest() {
    _pulse(LessonTap.touch);
    _testKey.currentState?.finishEarly();
    setState(() {
      _grade = _testKey.currentState?.grade ?? _grade;
      _testDone = true;
    });
  }

  // ----------------------------------------------------------------- 5. result

  Widget _result(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final HifzLesson? l = _lesson;
    if (l == null) return const SizedBox.shrink();
    final AyahGrade? g = _grade;
    final Set<int> weak = _weakPositions(l);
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
              icon: Icons.replay_rounded, onTap: _startRepeat),
      secondary: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (weak.isNotEmpty)
            _quiet(context, Tr.t('تم، سجّل المراجعة'), onTap: _finish),
          _quiet(context, Tr.t('إلى القائمة بلا تسجيل'),
              onTap: () => Navigator.of(context).pop()),
        ],
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          // The number he earned, and what it is a share of.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                Tr.t('{n}٪', <String, String>{
                  'n': Settings.instance.n(g?.percent ?? 0),
                }),
                style: t.displaySmall?.copyWith(color: p.ink),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(Tr.t('من كلمات الآية في موضعها'),
                    style: t.bodySmall?.copyWith(color: p.inkSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _Count(
                label: Tr.t('صحيحة'),
                value: g?.right ?? 0,
                ink: p.success,
                fill: p.successContainer,
              ),
              const SizedBox(width: 8),
              _Count(
                label: Tr.t('بمساعدة'),
                value: g?.helped ?? 0,
                ink: p.warning,
                fill: p.warningContainer,
              ),
              const SizedBox(width: 8),
              _Count(
                label: Tr.t('خطأ'),
                value: g?.wrong ?? 0,
                ink: p.error,
                fill: p.errorContainer,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // The ayah with the differences marked: his word above the mushaf's,
          // so the difference is the thing he reads.
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: _GradedAyah(marks: g?.marks ?? const <WordMark>[]),
          ),
          const SizedBox(height: 12),
          for (final WordMark m in (g?.marks ?? const <WordMark>[])
              .where((WordMark m) => m.verdict.isMistake))
            if (!_marked.contains(m.index))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: IqraCard(
                  color: p.surfaceSunken,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(
                    children: <Widget>[
                      Text(m.expected,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              fontFamily: IqraFonts.mushaf,
                              fontSize: 22,
                              color: p.ink)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          m.typed.isEmpty
                              ? Tr.t('لم تُكتب')
                              : Tr.t('كتبت: {w}',
                                  <String, String>{'w': m.typed}),
                          style: t.bodySmall?.copyWith(color: p.inkTertiary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          _pulse(LessonTap.touch);
                          setState(() {
                            _marked.add(m.index);
                            l.cleared.add(m.index);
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
                      style: t.bodySmall?.copyWith(color: p.inkSecondary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // The limit, said plainly on the page where the number is: a keyboard
          // cannot write the Uthmani vowels, so this judged words and order.
          Text(
            Tr.t('ما حكم هنا هو الكلمات وترتيبها. التشكيل والتجويد لا يقيسهما لوحة المفاتيح، والتلاوة تبقى في شاشة السماع.'),
            style: t.bodySmall?.copyWith(color: p.inkTertiary, height: 1.6),
          ),
          const SizedBox(height: 6),
          Text(_summaryLine(l, weak),
              style: t.bodySmall?.copyWith(color: p.inkTertiary)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  /// Everything the result and the repeat call a mistake: the grade's own
  /// words, the ones he marked himself, less the ones he cleared.
  Set<int> _weakPositions(HifzLesson l) => <int>{
        for (final WordMark m in _grade?.marks ?? const <WordMark>[])
          if (m.verdict.isMistake) m.index,
        ...l.missed,
      }..removeAll(<int>{..._marked, ...l.cleared});

  /// Each word's strength after this sitting: a clean correct adds one, a peek
  /// takes one, a wrong or missing word takes two.
  Map<int, WordStrength> _strengths(HifzSitting? before, HifzLesson l) {
    final String day = _today.toIso8601String().substring(0, 10);
    final Set<int> helped = <int>{
      for (final WordMark m in _grade?.marks ?? const <WordMark>[])
        if (m.verdict.isRight && m.typed.isEmpty) m.index,
    };
    final Map<int, WordStrength> out = <int, WordStrength>{};
    for (int i = 0; i < l.words.length; i++) {
      final WordMark? m = (_grade?.marks ?? const <WordMark>[])
          .where((WordMark m) => m.index == i)
          .firstOrNull;
      final bool wrong = m == null || m.verdict.isMistake;
      final bool peeked = !wrong && helped.contains(i);
      out[i] = (before?.strength[i] ?? const WordStrength())
          .after(clean: !wrong && !peeked, peeked: peeked, day: day);
    }
    return out;
  }

  /// Into the repeat with the words he missed, and one word from a look-alike
  /// ayah in the row beside them: a row of only the right words can be guessed
  /// by shape, and the decoy is what makes him choose.
  Future<void> _startRepeat() async {
    _pulse(LessonTap.touch);
    final HifzLesson? l = _lesson;
    if (l == null) return;
    final List<int> weak = _weakPositions(l).toList()..sort();
    String? decoy;
    final int ayah = _working ?? widget.fromAyah;
    // The look-alike: the ayah of this surah that shares the most words with
    // this one, out of the text we already ship. No similarity search beyond
    // that, and no network: the words are the measure.
    final List<Ayah> all = await Content.instance.ayahsOfSurah(widget.surah);
    Ayah? best;
    double bestScore = 0;
    for (final Ayah other in all) {
      if (other.ayah == ayah) continue;
      final double score = ayahOverlap(l.words, lessonWords(other.text));
      if (score > bestScore) {
        bestScore = score;
        best = other;
      }
    }
    // A pair that shares almost nothing is not a look-alike, and a word from it
    // would be a word from anywhere.
    if (best != null && bestScore >= 0.2) {
      final Set<String> mine = <String>{
        for (final String w in l.words) normaliseWord(w),
      };
      for (final String w in lessonWords(best.text)) {
        if (!mine.contains(normaliseWord(w))) {
          decoy = w;
          break;
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _repeatLesson = HifzLesson.repeatOf(l, weak, decoy: decoy);
      _picked = null;
      _checked = false;
      _step = 5;
    });
  }

  /// The line under the result: what is left to repeat, and nothing else.
  ///
  /// It used to open with how much help the sitting took, which set a number
  /// about the sitting beside a number about the ayah's words and left the
  /// reader to reconcile them. The chips above carry the help, and they carry
  /// it in the ayah's own words, so this line says nothing about hints.
  String _summaryLine(HifzLesson l, Set<int> weak) {
    final Settings s = Settings.instance;
    if (weak.isEmpty) return Tr.t('الآية تامة');
    return switch (weak.length) {
      1 => Tr.t('وكلمة واحدة تحتاج إعادة'),
      2 => Tr.t('وكلمتان تحتاجان إعادة'),
      _ => Tr.t('و{n} كلمات تحتاج إعادة',
          <String, String>{'n': s.n(weak.length)}),
    };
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
                if (picked < 0) {
                  // The decoy: it is not in this ayah, so no gap will take it.
                  _pulse(LessonTap.wrong);
                  return;
                }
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
                    alignment: WrapAlignment.center,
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
                      // The decoy: one word from a look-alike ayah, in the same
                      // row and the same shape as the right ones, so choosing
                      // means knowing the ayah rather than the row.
                      if (l.decoy != null && !_checked)
                        GestureDetector(
                          onTap: () {
                            _pulse(LessonTap.wrong);
                            setState(() => _picked = -1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 12),
                            decoration: BoxDecoration(
                              color: _picked == -1
                                  ? p.accentContainer
                                  : p.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _picked == -1 ? p.accent : p.hairline,
                                width: _picked == -1 ? 1.4 : 1,
                              ),
                            ),
                            child: Text(l.decoy!,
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
            child: Text(
                l.decoy == null
                    ? Tr.t('كل الكلمات من الآية')
                    : Tr.t('كلمة واحدة في الصف ليست من هذه الآية'),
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

/// One of the result's three counts: what it counts, and the number.
class _Count extends StatelessWidget {
  const _Count({
    required this.label,
    required this.value,
    required this.ink,
    required this.fill,
  });

  final String label;
  final int value;
  final Color ink;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(Settings.instance.n(value),
                style: t.titleMedium?.copyWith(color: ink)),
            const SizedBox(height: 2),
            Text(label,
                style: t.bodySmall?.copyWith(color: ink),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// A small round stepper, the same shape for both knobs.
class _Step extends StatelessWidget {
  const _Step({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: onTap == null ? p.surfaceSunken : p.surfaceRaised,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: p.hairline),
        ),
        child: Icon(icon,
            size: 18, color: onTap == null ? p.inkDisabled : p.inkSecondary),
      ),
    );
  }
}

/// The ayah with the differences marked: the right words in ink, and every word
/// he missed carrying his own word above the mushaf's, so the two are read
/// together.
class _GradedAyah extends StatelessWidget {
  const _GradedAyah({required this.marks});

  final List<WordMark> marks;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color ink = dark ? _kWarmInk : p.ink;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.start,
      runSpacing: 6,
      spacing: 4,
      textDirection: TextDirection.rtl,
      children: <Widget>[
        for (final WordMark m in marks)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: m.verdict.isMistake
                      ? p.errorContainer
                      : m.verdict == WordVerdict.same
                          ? p.warningContainer
                          : null,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  m.expected,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: IqraFonts.mushaf,
                    fontSize: 27,
                    height: 1.9,
                    color: m.verdict.isMistake ? p.error : ink,
                  ),
                ),
              ),
              // Under the word it should have been: what he wrote, struck.
              if (m.verdict.isMistake && m.typed.isNotEmpty)
                Text(
                  m.typed,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: IqraFonts.mushaf,
                    fontSize: 16,
                    color: p.error,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: p.error,
                  ),
                ),
            ],
          ),
      ],
    );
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
    this.top,
  });

  final String title;
  final int step;
  final Widget child;
  final Widget action;
  final Widget? secondary;
  final VoidCallback? onBack;

  /// The lesson's sound switch, above the screen's own content.
  final Widget? top;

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
                    // Back points out of the screen, the way the language
                    // leaves it: right in Arabic, left in English.
                    //
                    // The glyph is pinned in an LTR scope, because Flutter
                    // mirrors arrow icons in a right-to-left direction: the
                    // Arabic screen asked for a forward arrow and was given a
                    // left-pointing one, which points into the screen. Picking
                    // the glyph by language AND letting the framework mirror it
                    // corrects the same thing twice. Every other screen in the
                    // app uses the AppBar's own back button, which Material
                    // mirrors once, so this is the only place that needed it.
                    icon: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(
                        Tr.isEnglish ? Icons.arrow_back : Icons.arrow_forward,
                        size: 20,
                      ),
                    ),
                    color: p.inkSecondary,
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    // The title sits beside the arrow, on the side the
                    // language starts from, the way every AppBar in the app
                    // puts it. Aligned to the end instead, the Arabic screen
                    // pushed it to the far left, an empty corner where the eye
                    // lands first, and no other screen does that.
                    child: Text(title,
                        textAlign: TextAlign.start,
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
              if (top != null) ...<Widget>[
                const SizedBox(height: 10),
                top!,
              ],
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
  });

  final List<String> words;
  final int lit;
  final Set<int> marked;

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
          Container(
            key: ValueKey<String>('lesson-word-$i'),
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
