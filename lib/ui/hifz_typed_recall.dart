// The typed test: he writes the ayah from memory, word by word, and each word
// locks the moment it matches.
//
// Why typing rather than a word bank: a row of words to pick from tests
// recognition, and recognition is not what a hafiz needs to prove. Typing makes
// him produce the word himself, and the order with it. What a phone keyboard
// cannot produce is the Uthmani vowels, so this screen checks words and order
// and nothing else - no tashkeel, no tajweed, and no claim about his voice.
//
// The rules, each one visible on the screen: the ayah number and its first two
// words are the standing hint; a match locks green; the same word spelled
// differently is amber and is not a mistake; a miss shows the slot and gives him
// one more try before it is revealed; «مش متأكد» reveals the word, costs nothing
// on the score and flags it weak; every hint is one tap and is counted; and no
// number appears here at all, because the number belongs on the result.

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import '../core/strings.dart';
import '../data/hifz_grade.dart';
import 'widgets.dart';

/// How far the hint ladder has been pulled.
enum RecallHint { word, twoWords, ayah }

class TypedRecall extends StatefulWidget {
  const TypedRecall({
    super.key,
    required this.expected,
    required this.ayahNumber,
    required this.onListen,
    this.given = 2,
    required this.onGrade,
    required this.onHelp,
    this.onTick,
  });

  /// The ayah's words as the mushaf has them.
  final List<String> expected;

  final int ayahNumber;

  /// The opening the screen gives him as its standing hint. They are already in
  /// the ayah on the screen, so they are already written: asking him to type
  /// them again is a trick, not a hint.
  final int given;

  /// «اسمع»: plays the ayah and records help used - never a mistake.
  final VoidCallback onListen;

  /// Called on every change with the grade so far, and once more when the last
  /// word is decided.
  final ValueChanged<AyahGrade> onGrade;

  /// A rung of the hint ladder was taken, or the ayah was heard.
  final VoidCallback onHelp;

  /// A light tick for a tap, so the phone answers the same way on every screen.
  final VoidCallback? onTick;

  @override
  State<TypedRecall> createState() => TypedRecallState();
}

class TypedRecallState extends State<TypedRecall> {
  final TextEditingController _c = TextEditingController();
  final FocusNode _focus = FocusNode();

  final List<WordMark> _marks = <WordMark>[];
  final Set<int> _helped = <int>{};

  /// The word he is on, 0-based. The opening is behind him from the start.
  late int _at = widget.given.clamp(0, widget.expected.length);

  /// A miss already happened on this word, so the next one reveals it.
  bool _second = false;

  /// What he wrote on the failed first try, shown in the slot so he can see
  /// what he put there against what the ayah has.
  String? _miss;

  int _hintLevel = 0;

  bool _done = false;

  bool get done => _done;

  /// How many words the screen gave him before he typed anything.
  int get givenWords => _at0;

  int get _at0 => widget.given.clamp(0, _want.length);

  List<String> get _want => widget.expected;

  /// The grade as it stands: the words decided, and the rest as missing once he
  /// has reached the end.
  AyahGrade get grade {
    final List<WordMark> marks = <WordMark>[
      // The opening was given, so it is on the screen and it is right; it is
      // also help he did not have to ask for, and the result says so.
      for (int i = 0; i < _at0 && i < _want.length; i++)
        WordMark(
          index: i,
          expected: _want[i],
          typed: '',
          verdict: WordVerdict.exact,
        ),
      ..._marks,
    ];
    if (_done) {
      for (int i = _at; i < _want.length; i++) {
        marks.add(WordMark(
          index: i,
          expected: _want[i],
          typed: '',
          verdict: WordVerdict.missing,
        ));
      }
    }
    int right = 0;
    int wrong = 0;
    int helped = 0;
    // The three counts are the three parts of the ayah: a word that was given
    // is helped, not right, and never both.
    for (final WordMark m in marks) {
      if (m.verdict.isMistake) {
        wrong++;
      } else if (_helped.contains(m.index) || m.index < _at0) {
        helped++;
      } else {
        right++;
      }
    }
    return AyahGrade(
      marks: marks,
      right: right,
      helped: helped,
      wrong: wrong,
      total: _want.length,
    );
  }

  /// How many rungs of the ladder he has taken.
  int get hintsTaken => _hintLevel;

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _tick() => widget.onTick?.call();

  void _emit() {
    widget.onGrade(grade);
  }

  /// One typed word, against the word the ayah has at this position.
  void _judge(String raw) {
    final String word = raw.trim();
    if (word.isEmpty) return;
    final String want = _want[_at];
    final String a = normaliseWord(word);
    final String b = normaliseWord(want);

    if (a == b) {
      // Green when it is the mushaf's own spelling, amber when it is the right
      // word written the way a keyboard can write it. Amber is not a mistake:
      // it is the difference the keyboard makes, and nothing else.
      _lock(WordMark(
        index: _at,
        expected: want,
        typed: word,
        verdict: word == want ? WordVerdict.exact : WordVerdict.same,
      ));
      return;
    }

    if (!_second) {
      // One more try: the slot stays open and shows what he put in it.
      setState(() {
        _second = true;
        _miss = word;
      });
      _c.clear();
      return;
    }

    _lock(WordMark(
      index: _at,
      expected: want,
      typed: word,
      verdict: WordVerdict.wrong,
    ));
  }

  void _lock(WordMark mark) {
    setState(() {
      _marks.add(mark);
      _at = mark.index + 1;
      _second = false;
      _miss = null;
      if (_at >= _want.length) _done = true;
      _c.clear();
    });
    _tick();
    _emit();
    if (!_done) _focus.requestFocus();
  }

  /// «مش متأكد»: the word comes out, the score does not move, and the word is
  /// flagged weak - which is what puts it in the repeat.
  void _peek() {
    if (_done) return;
    _tick();
    final int i = _at;
    setState(() => _helped.add(i));
    widget.onHelp();
    _lock(WordMark(
      index: i,
      expected: _want[i],
      typed: '',
      verdict: WordVerdict.same,
    ));
  }

  /// One tap of the ladder: the next word, then the next two, then the ayah.
  void _hint() {
    if (_done) return;
    _tick();
    final int before = _at;
    setState(() {
      _hintLevel++;
      switch (_hintLevel) {
        case 1:
          _helped.add(_at);
        case 2:
          _helped
            ..add(_at)
            ..add(_at + 1);
        default:
          for (int i = _at; i < _want.length; i++) {
            _helped.add(i);
          }
      }
    });
    widget.onHelp();
    if (_hintLevel >= 3) {
      // The whole ayah is on the screen, so there is nothing left to type: the
      // test ends where it is and the rest are counted as helped.
      setState(() {
        for (int i = before; i < _want.length; i++) {
          _marks.add(WordMark(
            index: i,
            expected: _want[i],
            typed: '',
            verdict: WordVerdict.same,
          ));
        }
        _at = _want.length;
        _done = true;
      });
      _emit();
      return;
    }
    _emit();
  }

  /// «انتهيت من الكتابة»: the words he did not write are counted as missing,
  /// so a test he stops early still says what is not there.
  void finishEarly() {
    if (_done) return;
    setState(() {
      _at = _want.length;
      _done = true;
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final int shown = _at0 + _hintLevel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The standing hint: the ayah's number and its opening, and nothing
        // else of it.
        Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: p.surfaceSunken,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                Tr.t('الآية {n}', <String, String>{
                  'n': Settings.instance.n(widget.ayahNumber),
                }),
                style: t.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${_want.take(shown).join(' ')} …',
                textDirection: TextDirection.rtl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: IqraFonts.mushaf,
                  fontSize: 21,
                  color: p.inkSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: IqraCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: Center(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      textDirection: TextDirection.rtl,
                      children: <Widget>[
                        // The opening he was given, already in the ayah: it is
                        // on the screen from the first moment, and it is marked
                        // as given rather than as work he did.
                        for (int i = 0; i < _at0; i++)
                          _LockedWord(
                            mark: WordMark(
                              index: i,
                              expected: _want[i],
                              typed: '',
                              verdict: WordVerdict.exact,
                            ),
                            helped: true,
                          ),
                        for (final WordMark m in _marks)
                          _LockedWord(mark: m, helped: _helped.contains(m.index)),
                        if (!_done)
                          // The slot he is filling: its own word when a first
                          // try has been spent, so he sees what he wrote.
                          Container(
                            constraints: const BoxConstraints(
                                minWidth: 46, minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: p.surfaceSunken,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _second ? p.error : p.hairline,
                                width: _second ? 1.6 : 1,
                              ),
                            ),
                            child: Text(
                              _second ? (_miss ?? '') : '…',
                              textDirection: TextDirection.rtl,
                              style: _second
                                  // His own word, in the verse's own hand.
                                  ? TextStyle(
                                      fontFamily: IqraFonts.mushaf,
                                      fontSize: 24,
                                      color: p.error,
                                    )
                                  // The empty slot's mark is not Arabic: the
                                  // mushaf face has no ellipsis, so this one is
                                  // set in the app's own font or it shows as
                                  // nothing at all.
                                  : TextStyle(
                                      fontSize: 26,
                                      height: 1.2,
                                      color: p.inkSecondary,
                                    ),
                            ),
                          ),
                        // The shape of the ayah still to come: one faint bar a
                        // word, so the screen says how much is left without
                        // saying what any of it is.
                        if (!_done)
                          for (int i = _at + 1; i < _want.length; i++)
                            Container(
                              width: 16 +
                                  (_want[i].length * 4).clamp(8, 44).toDouble(),
                              height: 10,
                              margin:
                                  const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: p.surfaceSunken,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                if (_second)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      Tr.t('المكان هنا، والكلمة ليست هذه. لك محاولة أخرى، ثم تظهر.'),
                      textAlign: TextAlign.center,
                      style: t.bodySmall?.copyWith(color: p.error),
                    ),
                  ),
                if (!_done)
                  TextField(
                    controller: _c,
                    focusNode: _focus,
                    autofocus: true,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(
                      fontFamily: IqraFonts.mushaf,
                      fontSize: 26,
                      height: 1.6,
                      color: dark ? const Color(0xFFF4EFE4) : p.ink,
                    ),
                    decoration: InputDecoration(
                      hintText: Tr.t('اكتب الكلمة'),
                      hintStyle: t.bodyMedium?.copyWith(color: p.inkTertiary),
                      filled: true,
                      fillColor: p.surfaceSunken,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: _judge,
                  ),
              ],
            ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (!_done)
          Row(
            children: <Widget>[
              // «مش متأكد» sits beside the two answers, not under them: it is
              // a third way out, not a failure of the other two.
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _peek,
                  icon: Icon(Icons.help_outline, size: 18, color: p.inkSecondary),
                  label: Text(Tr.t('مش متأكد'),
                      style: t.bodyMedium?.copyWith(color: p.inkSecondary)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hint,
                  icon: Icon(Icons.lightbulb_outline, size: 18, color: p.inkSecondary),
                  label: Text(
                    switch (_hintLevel) {
                      0 => Tr.t('تلميح'),
                      1 => Tr.t('تلميحان'),
                      _ => Tr.t('أظهر الآية'),
                    },
                    style: t.bodyMedium?.copyWith(color: p.inkSecondary),
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            TextButton.icon(
              onPressed: () {
                _tick();
                widget.onListen();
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
      ],
    );
  }
}

/// One word as he left it: green when it is the mushaf's, amber when it is the
/// right word the keyboard had to spell differently, blue when help put it
/// there, red when it is not the word at all.
/// What a word on the test screen is, as one value: the colour, the ink and the
/// label under it all read from this and nothing else.
///
/// It used to read the fill from «is it a mistake» and the label from the
/// verdict, so a word typed the way a keyboard writes it came out green with
/// «التشكيل مختلف» under it - the two halves of one chip disagreeing, and the
/// screen saying two things at once.
enum _WordTone { exact, same, helped, mistake }

class _LockedWord extends StatelessWidget {
  const _LockedWord({required this.mark, required this.helped});

  final WordMark mark;
  final bool helped;

  _WordTone get _tone {
    if (mark.verdict.isMistake) return _WordTone.mistake;
    if (helped) return _WordTone.helped;
    if (mark.verdict == WordVerdict.same) return _WordTone.same;
    return _WordTone.exact;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final _WordTone tone = _tone;
    final bool right = tone != _WordTone.mistake;
    final Color ink = switch (tone) {
      _WordTone.mistake => p.error,
      _WordTone.helped => p.warning,
      _WordTone.same => p.warning,
      _WordTone.exact => p.success,
    };
    final Color fill = switch (tone) {
      _WordTone.mistake => p.errorContainer,
      _WordTone.helped => p.warningContainer,
      _WordTone.same => p.warningContainer,
      _WordTone.exact => p.successContainer,
    };
    // The label is the same decision as the colour: one tone, one sentence.
    final String? note = switch (tone) {
      _WordTone.helped => Tr.t('مساعدة'),
      _WordTone.same => Tr.t('التشكيل مختلف'),
      _ => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            right ? mark.expected : (mark.typed.isEmpty ? '—' : mark.typed),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: 24,
              height: 1.5,
              color: ink,
            ),
          ),
        ),
        // Under a wrong word, the word the ayah has: the difference is the
        // lesson, so both are on the screen at once.
        if (!right)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              mark.expected,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: IqraFonts.mushaf,
                fontSize: 17,
                color: p.success,
              ),
            ),
          )
        else if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(note, style: t.labelSmall?.copyWith(color: ink)),
          ),
      ],
    );
  }
}
