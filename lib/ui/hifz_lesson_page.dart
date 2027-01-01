// The memorisation lesson: five steps, the way a teacher gives one.
//
// Owner, 1 January: it should teach, not just say "memorise from ayah X to ayah
// Y" - it recites, he repeats with it, it hides the text, it quizzes him, and it
// corrects him. It is offline: the pacing is a clock and the gaps are the
// lesson's own, so nothing here waits on a network.
//
// The three haptic states, one sentence each, as with the qibla:
//   a light tick on every tap      - «لمستُ شيئًا»
//   two quick ticks when right     - «أصبت»
//   one longer pulse when wrong    - «أخطأت، وأعدها»
// and nothing at all while the text is revealing or the result is drawing.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/haptics.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/hifz_lesson.dart';
import 'widgets.dart';

enum HifzLessonResult { done, needsWork }

/// Opens the lesson over one ayah. Resolves to what the sitting came to, or
/// null when he left it without finishing.
Future<HifzLessonResult?> openHifzLesson(
  BuildContext context, {
  required String title,
  required String text,
}) {
  return Navigator.of(context).push<HifzLessonResult>(
    MaterialPageRoute<HifzLessonResult>(
      fullscreenDialog: true,
      builder: (BuildContext c) => HifzLessonPage(title: title, text: text),
    ),
  );
}

class HifzLessonPage extends StatefulWidget {
  const HifzLessonPage({super.key, required this.title, required this.text});
  final String title;
  final String text;

  @override
  State<HifzLessonPage> createState() => _HifzLessonPageState();
}

class _HifzLessonPageState extends State<HifzLessonPage> {
  late HifzLesson _lesson = HifzLesson(text: widget.text, title: widget.title);

  /// 0 listen, 1 hidden, 2 quiz, 3 result.
  int _step = 0;
  bool _playing = false;
  bool _revealed = false;
  int? _picked; // the word chip in hand
  int _wrongTaps = 0;
  Timer? _pace;

  @override
  void dispose() {
    _pace?.cancel();
    super.dispose();
  }

  // ---- haptics: the three states, and silence where it belongs

  Future<void> _pulse(LessonTap tap) async {
    for (final int ms in hapticPatternFor(tap)) {
      await hapticTick(ms: ms);
      if (ms != hapticPatternFor(tap).last) {
        await Future<void>.delayed(const Duration(milliseconds: 70));
      }
    }
  }

  Future<void> _tap() => _pulse(LessonTap.touch);

  Future<void> _right() => _pulse(LessonTap.right);

  Future<void> _wrong() => _pulse(LessonTap.wrong);

  void _startPacing() {
    _pace?.cancel();
    setState(() => _playing = true);
    _pace = Timer.periodic(const Duration(milliseconds: 900), (Timer t) {
      if (!mounted) return;
      setState(() {
        _lesson.lit++;
        if (_lesson.lit >= _lesson.words.length) {
          _lesson.lit = 0;
          _lesson.reps++;
        }
      });
    });
  }

  void _stopPacing() {
    _pace?.cancel();
    setState(() {
      _playing = false;
      _lesson.lit = -1;
    });
  }

  void _go(int step) {
    _tap();
    _pace?.cancel();
    setState(() {
      _step = step;
      _playing = false;
      _lesson.lit = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: IqraSpace.s4),
              Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_forward, size: 22),
                    tooltip: Tr.t('رجوع'),
                  ),
                  const SizedBox(width: IqraSpace.s2),
                  Expanded(
                    child: Text(_titleFor(), style: t.titleLarge),
                  ),
                  for (int i = 0; i < 4; i++) _dot(i),
                ],
              ),
              const SizedBox(height: IqraSpace.s5),
              Expanded(child: _body(t)),
            ],
          ),
        ),
      ),
    );
  }

  String _titleFor() => switch (_step) {
        0 => Tr.t('اسمع وأعد'),
        1 => Tr.t('اقرأ من حفظك'),
        2 => Tr.t('اختبر نفسك'),
        _ => Tr.t('النتيجة'),
      };

  Widget _dot(int i) {
    final p = context.midad;
    final bool on = i <= _step;
    return Container(
      width: i == _step ? 22 : 8,
      height: 8,
      margin: const EdgeInsets.only(left: 6),
      decoration: BoxDecoration(
        color: on ? p.accent : p.hairline,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _body(TextTheme t) {
    switch (_step) {
      case 0:
        return _listen(t);
      case 1:
        return _hidden(t);
      case 2:
        return _quiz(t);
      default:
        return _result(t);
    }
  }

  // ---- 1. listen and repeat

  Widget _listen(TextTheme t) {
    final p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IqraCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          child: _Ayah(
            words: _lesson.words,
            lit: _lesson.lit,
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
        Row(
          children: <Widget>[
            GestureDetector(
              onTap: () {
                _tap();
                if (_playing) {
                  _stopPacing();
                } else {
                  _startPacing();
                }
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: cs.onPrimary,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(Tr.t('يقرؤها عليك كلمة كلمة'), style: t.bodyLarge),
                  const SizedBox(height: 2),
                  Text(
                    Tr.t('أعدت معه {n} مرة', <String, String>{
                      'n': Settings.instance.n(_lesson.reps),
                    }),
                    style: t.bodySmall?.copyWith(color: p.inkSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: IqraSpace.s5),
        IqraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                Tr.t('أعد معه ثلاث مرات قبل أن تُخفى'),
                style: t.bodyMedium?.copyWith(color: p.inkSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                Tr.t('الكلمة المظلَّلة هي التي تُقرأ الآن'),
                style: t.bodySmall?.copyWith(color: p.inkTertiary, height: 1.6),
              ),
            ],
          ),
        ),
        const Spacer(),
        _BigButton(
          label: Tr.t('أعدت معه'),
          icon: Icons.repeat_rounded,
          onTap: () {
            _right();
            setState(() => _lesson.reps++);
          },
        ),
        const SizedBox(height: IqraSpace.s3),
        Center(
          child: TextButton(
            onPressed: () => _go(1),
            child: Text(Tr.t('أخفِ النص'),
                style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
      ],
    );
  }

  // ---- 2. the hidden text

  Widget _hidden(TextTheme t) {
    final p = context.midad;
    if (_revealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            child: _Ayah(words: _lesson.words, lit: -1),
          ),
          const SizedBox(height: IqraSpace.s4),
          Text(
            Tr.t('قارن ما قلته بما هو مكتوب، ثم اختبر نفسك.'),
            style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
          ),
          const Spacer(),
          _BigButton(
            label: Tr.t('اختبر نفسك'),
            icon: Icons.check_rounded,
            onTap: () => _go(2),
          ),
          const SizedBox(height: IqraSpace.s3),
          Center(
            child: TextButton(
              onPressed: () => _go(0),
              child: Text(Tr.t('أعد الاستماع'),
                  style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
            ),
          ),
          const SizedBox(height: IqraSpace.s4),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IqraCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 26),
          child: Column(
            children: <Widget>[
              Icon(Icons.visibility_off_outlined, size: 26, color: p.inkTertiary),
              const SizedBox(height: 10),
              Text(Tr.t('النص مخفي'), style: t.titleMedium),
              const SizedBox(height: 6),
              Text(
                Tr.t('اقرأ الآية من حفظك، ثم أظهرها وقارن'),
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
              ),
            ],
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
        IqraCard(
          child: Row(
            children: <Widget>[
              Icon(Icons.lightbulb_outline, size: 20, color: p.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Tr.t('تلميح: تبدأ بـ «{w}»', <String, String>{
                    'w': _lesson.words.isEmpty ? '' : _lesson.words.first,
                  }),
                  style: t.bodyMedium?.copyWith(color: p.inkSecondary),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _BigButton(
          label: Tr.t('أظهر النص وقارن'),
          icon: Icons.visibility_outlined,
          onTap: () {
            _tap();
            setState(() => _revealed = true);
          },
        ),
        const SizedBox(height: IqraSpace.s3),
        Center(
          child: TextButton(
            onPressed: () => _go(0),
            child: Text(Tr.t('لم أتذكرها'),
                style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
      ],
    );
  }

  // ---- 3. the quiz

  Widget _quiz(TextTheme t) {
    final p = context.midad;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IqraCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          child: _Ayah(
            words: _lesson.words,
            lit: -1,
            blanks: _lesson.blanks,
            placed: _lesson.placed,
            picked: _picked,
            onSlot: _onSlot,
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
        Row(
          children: <Widget>[
            Text(Tr.t('ضع الكلمة في مكانها'), style: t.bodyMedium),
            const Spacer(),
            Text(
              Tr.t('{a} من {b}', <String, String>{
                'a': Settings.instance.n(_lesson.correct),
                'b': Settings.instance.n(_lesson.blanks.length),
              }),
              style: t.bodyMedium?.copyWith(color: p.accent),
            ),
          ],
        ),
        const SizedBox(height: IqraSpace.s4),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          textDirection: TextDirection.rtl,
          children: <Widget>[
            for (final int i in _lesson.bankPositions)
              if (!_lesson.placed.containsKey(i))
                GestureDetector(
                  onTap: () {
                    _tap();
                    setState(() => _picked = _picked == i ? null : i);
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: _picked == i ? p.accentContainer : p.surfaceRaised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _lesson.words[i],
                      style: TextStyle(
                        fontFamily: 'UthmanicHafs',
                        fontSize: 20,
                        color: _picked == i ? p.onAccentContainer : p.ink,
                      ),
                    ),
                  ),
                ),
          ],
        ),
        const SizedBox(height: IqraSpace.s4),
        IqraCard(
          color: p.surfaceSunken,
          child: Row(
            children: <Widget>[
              Icon(Icons.touch_app_outlined, size: 20, color: p.inkTertiary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Tr.t('اضغط الكلمة ثم الفراغ، ويُحسب لك'),
                  style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _BigButton(
          label: Tr.t('تحقق من إجابتي'),
          icon: Icons.check_rounded,
          onTap: _lesson.isDone ? () => _go(3) : null,
        ),
        const SizedBox(height: IqraSpace.s4),
      ],
    );
  }

  void _onSlot(int slot) {
    if (_picked == null) {
      _tap();
      return;
    }
    final int word = _picked!;
    final bool right = _lesson.place(word, slot);
    if (right) {
      _right();
    } else {
      _wrong();
      _wrongTaps++;
    }
    setState(() => _picked = null);
  }

  // ---- 4. the result

  Widget _result(TextTheme t) {
    final p = context.midad;
    final HifzLesson? weak = _lesson.weakRepeat;
    final bool allRight = _lesson.correct == _lesson.blanks.length && _wrongTaps == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IqraCard(
          child: Column(
            children: <Widget>[
              Icon(
                allRight ? Icons.check_circle_outline : Icons.refresh_rounded,
                size: 30,
                color: p.accent,
              ),
              const SizedBox(height: 10),
              Text(
                Tr.t('{a} من {b} صحيحة', <String, String>{
                  'a': Settings.instance.n(_lesson.correct),
                  'b': Settings.instance.n(_lesson.blanks.length),
                }),
                style: t.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                allRight
                    ? Tr.t('أتممتها كلها')
                    : Tr.t('كلمة تحتاج إعادة'),
                style: t.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ],
          ),
        ),
        if (weak != null) ...<Widget>[
          const SizedBox(height: IqraSpace.s4),
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(Tr.t('ما أخطأت فيه'),
                    style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Icon(Icons.close_rounded, size: 18, color: p.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lesson.missedText,
                        style: TextStyle(
                            fontFamily: 'UthmanicHafs', fontSize: 24, color: p.ink),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const Spacer(),
        if (weak != null) ...<Widget>[
          _BigButton(
            label: Tr.t('أعد ما أخطأت فيه'),
            icon: Icons.replay_rounded,
            onTap: () {
              _tap();
              setState(() {
                _lesson = weak;
                _step = 2;
                _picked = null;
                _wrongTaps = 0;
              });
            },
          ),
          const SizedBox(height: IqraSpace.s3),
        ],
        Center(
          child: TextButton(
            onPressed: () {
              _tap();
              Navigator.of(context).pop(
                allRight || weak == null
                    ? HifzLessonResult.done
                    : HifzLessonResult.needsWork,
              );
            },
            child: Text(
              Tr.t('تم، سجّل المراجعة'),
              style: t.bodyMedium?.copyWith(color: p.inkSecondary),
            ),
          ),
        ),
        const SizedBox(height: IqraSpace.s4),
      ],
    );
  }
}

class _Ayah extends StatelessWidget {
  const _Ayah({
    required this.words,
    required this.lit,
    this.blanks = const <int>[],
    this.placed = const <int, int>{},
    this.picked,
    this.onSlot,
  });

  final List<String> words;
  final int lit;
  final List<int> blanks;
  final Map<int, int> placed;
  final int? picked;
  final void Function(int slot)? onSlot;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    return RichText(
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'UthmanicHafs',
          fontSize: 27,
          height: 2.0,
          color: p.ink,
        ),
        children: <InlineSpan>[
          for (int i = 0; i < words.length; i++)
            if (blanks.contains(i))
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: GestureDetector(
                  onTap: onSlot == null ? null : () => onSlot!(i),
                  child: Container(
                    width: 58,
                    height: 30,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: placed.containsKey(i) ? p.accentContainer : p.surfaceSunken,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: placed.containsKey(i)
                        ? Text(
                            words[i],
                            style: TextStyle(
                              fontFamily: 'UthmanicHafs',
                              fontSize: 20,
                              color: p.onAccentContainer,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              )
            else
              TextSpan(
                text: '${words[i]} ',
                style: i == lit
                    ? TextStyle(
                        backgroundColor: p.accentContainer,
                        color: p.onAccentContainer,
                      )
                    : null,
              ),
        ],
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.onTap,
    this.icon,
  });
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            Text(label,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
