// The first launch's language question, asked before the walkthrough.
//
// It comes first because the walkthrough has words in it: a person who reads
// English should not have to read four Arabic pages to find the switch in
// settings. One tap sets the chrome's language and its direction at once, so the
// screen answers in the language that was chosen before the button under it is
// pressed - the choice is seen working, not promised.
//
// The two rows are written in their own languages and never pass through Tr:
// «العربية» says Arabic to everyone, and "English" says English. The Quran is not
// part of this question. Its text, and the mushaf's own headers, are Arabic in
// both, and the line under the headline says so plainly.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import '../core/strings.dart';
import 'welcome_page.dart' show WelcomeMetrics;
import 'widgets.dart';

/// One answer to the question, written in the language it offers.
class LanguageChoice {
  const LanguageChoice(this.code, this.name, this.note, {required this.rtl});

  /// The value stored in settings: 'ar' or 'en'.
  final String code;

  /// The language's own name, in its own script.
  final String name;

  /// What choosing it does, in that same language.
  final String note;

  final bool rtl;
}

/// The two languages the chrome speaks. Arabic first: it is what the app does
/// when nobody answers, so the default is visible rather than hidden.
const List<LanguageChoice> kLanguageChoices = <LanguageChoice>[
  LanguageChoice('ar', 'العربية', 'الواجهة والشرح بالعربية', rtl: true),
  LanguageChoice('en', 'English', 'The interface and the help in English',
      rtl: false),
];

class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key, required this.onDone});

  /// Called when the question is answered and the person goes on.
  final VoidCallback onDone;

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final String chosen = Settings.instance.language;
    return Scaffold(
      backgroundColor: dark ? IqraDarkColors.bg : IqraLightColors.bg,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // The same navy field the walkthrough opens on, so the two screens
            // read as one first run rather than two unrelated ones.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.sizeOf(context).height * 0.42,
              child: const ColoredBox(color: Color(0xFF131629)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 42,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WelcomeMetrics.gutter,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.menu_book_outlined,
                          size: 60,
                          color: IqraPageColors.goldNight,
                        ),
                        const SizedBox(height: IqraSpace.s5),
                        Text(
                          Tr.t('بأي لغة تقرأ؟'),
                          textAlign: TextAlign.center,
                          style: t.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: IqraSpace.s3),
                        Text(
                          Tr.t('القرآن يبقى عربيًا في اللغتين.'),
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 58,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WelcomeMetrics.gutter,
                    ),
                    child: Column(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              for (final LanguageChoice c in kLanguageChoices)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: IqraSpace.s3,
                                  ),
                                  child: _Choice(
                                    choice: c,
                                    selected: chosen == c.code,
                                    onTap: () => _choose(c.code),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: WelcomeMetrics.button,
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _done,
                            child: Text(
                              Tr.t('متابعة'),
                              style: t.titleMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: IqraSpace.s4),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// One tap is the answer: the chrome turns into the chosen language as the
  /// finger leaves the row, direction and all, and the button under it is
  /// already speaking it.
  Future<void> _choose(String code) async {
    if (Settings.instance.language == code) return;
    await Settings.instance.setLanguage(code);
    if (mounted) setState(() {});
  }

  Future<void> _done() async {
    await Settings.instance.markLanguageChosen();
    widget.onDone();
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  final LanguageChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return IqraCard(
      onTap: onTap,
      borderColor: selected ? p.accent : null,
      padding: const EdgeInsets.symmetric(
        horizontal: IqraSpace.s4,
        vertical: IqraSpace.s4,
      ),
      child: Row(
        children: <Widget>[
          // The check is the answer as it stands, not a button to press: the
          // row itself is the control.
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? p.accent : Colors.transparent,
              border: Border.all(
                color: selected ? p.accent : p.inkTertiary,
                width: 1.2,
              ),
            ),
            child: selected
                ? Icon(Icons.check, size: 15, color: p.onAccentContainer)
                : null,
          ),
          const SizedBox(width: IqraSpace.s3),
          Expanded(
            // Each row is read in its own direction: an English note on the
            // right-hand side of an Arabic line would start at the wrong end.
            child: Directionality(
              textDirection:
                  choice.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    choice.name,
                    style: t.titleMedium?.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    choice.note,
                    style: t.bodySmall?.copyWith(color: p.inkSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
