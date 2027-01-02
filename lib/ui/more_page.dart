// More: display, audio, sources and licences, about, permissions.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/app_links.dart';
import '../core/format.dart';
import '../core/links.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../core/surah_names_en.dart';
import '../data/update_check.dart';
import '../core/version.dart';
import '../data/audio.dart';
import '../data/content.dart';
import 'adhkar_page.dart' show dhikrSpan;
import 'backup_page.dart';
import 'guide_page.dart';
import 'help_page.dart';
import 'licenses_page.dart' show LicencesPage;
import 'whats_new_page.dart';
import 'widgets.dart';
import 'prayer_page.dart' show AlertsPage;
import 'quran_page.dart' show BookmarksPage, NotesPage;
import 'direction.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // The page's own words come from the settings, and this tab is built once
    // inside a const list: without listening here a language change would leave
    // the page in the old language until something else rebuilt it.
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (BuildContext context, _) => SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
        children: <Widget>[
          const SizedBox(height: IqraSpace.s2),
          Text(Tr.t('المزيد'), style: t.headlineLarge),
          const SizedBox(height: IqraSpace.s4),
          // The shipped screen opens on the guide, above every section: a
          // page for each part of the app. It was reachable only from inside
          // «عن التطبيق», two sections down.
          IqraCard(
            padding: EdgeInsets.zero,
            child: _row(
              context,
              Icons.menu_book_outlined,
              Tr.t('دليل المستخدم'),
              () => _push(context, const GuidePage()),
              subtitle: Text(Tr.t('صفحة لكل جزء من التطبيق'),
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
          const SizedBox(height: IqraSpace.s4),
          // The shipped screen files the alert settings under the prayer, not
          // under the display: they are a prayer setting before they are a
          // preference.
          _group(context, Tr.t('التنبيهات والصلاة'), <Widget>[
            _row(
              context,
              Icons.notifications_none,
              Tr.t('التنبيهات والأذان'),
              () => _push(context, const AlertsPage()),
            ),
          ]),
          _group(context, Tr.t('القراءة'), <Widget>[
            // One row, one destination. Two rows that opened the same page
            // looked like two different settings and told him nothing.
            _row(
              context,
              Icons.palette_outlined,
              Tr.t('المظهر وحجم الخط'),
              () => _push(context, const DisplayPage()),
            ),
            // Hidden in every shipped build until the conversion is complete:
            // a half-English app reads as work that was cut off mid-way.
            if (Tr.languageRowEnabled) _languageRow(context),
          ]),
          _group(context, Tr.t('بياناتك'), <Widget>[
            _row(
              context,
              Icons.archive_outlined,
              Tr.t('النسخ الاحتياطي والاستعادة'),
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupPage()),
              ),
            ),
          ]),
          _group(context, Tr.t('عن التطبيق'), <Widget>[
            // The frame opens this card with what changed in the build, so the
            // first row is the notes rather than the sources.
            _row(
              context,
              Icons.campaign_outlined,
              Tr.t('ما الجديد في هذا الإصدار'),
              () => _push(context, const WhatsNewPage()),
            ),
            _row(
              context,
              Icons.description_outlined,
              Tr.t('المصادر والتراخيص'),
              () => _push(context, const SourcesPage()),
            ),
            // The open-source licences used to have a row of their own here,
            // beside the sources. He asked for the package list to stop being
            // part of the visible surface (30 December): it is a page a person
            // reaches from «عن iqra», not a door on the More tab. The texts
            // stay in the app and in the repository, unedited.
            // Privacy is a page about the app, so it is the last row of this
            // card. It used to have a section header of its own with one row
            // under it, which printed the word «الخصوصية» twice and gave the
            // same destination a second door.
            _row(
              context,
              Icons.shield_outlined,
              Tr.t('الخصوصية'),
              () => _push(context, const PrivacyPage()),
            ),
            // The permanent door to the update. The card on home is the passive
            // notice; this row is always here and always tells the truth about
            // what the last check established - including that it could not
            // check, which is never reported as being up to date.
            // The frame files the share and the account after the app's own
            // pages, not before them.
            _row(
              context,
              Icons.share_outlined,
              Tr.t('شارك التطبيق'),
              () async {
                final bool shared = await shareApp();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      shared
                          ? Tr.t('الرابط جاهز للمشاركة')
                          : Tr.t('تعذّرت المشاركة على هذا الجهاز'),
                    ),
                  ),
                );
              },
            ),
            _row(
              context,
              Icons.info_outline,
              Tr.t('عن iqra'),
              () => _push(context, const AboutPage()),
              title: _mixedLabel(context, Tr.t('عن'), 'iqra'),
            ),
            AnimatedBuilder(
              animation: UpdateCheck.instance,
              builder: (BuildContext context, _) {
                final UpdateCheck u = UpdateCheck.instance;
                final bool hasUpdate = u.state == UpdateState.update;
                final bool busy = u.state == UpdateState.checking;
                return _row(
                  context,
                  Icons.system_update_alt,
                  Tr.t('التحديثات'),
                  () async {
                    if (busy) return;
                    if (hasUpdate) {
                      openLink(UpdateCheck.downloadUrl);
                      return;
                    }
                    // The press answers on the same frame with a spinner: the
                    // request has a timeout of its own, and nothing on this
                    // screen waits for it (owner, 30 December: the press felt
                    // laggy and gave no sign it had been heard).
                    await u.checkNow();
                    if (u.state == UpdateState.update) {
                      openLink(UpdateCheck.downloadUrl);
                    }
                  },
                  trailing: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  subtitle: Text(
                    u.rowSubtitle,
                    key: const ValueKey<String>('updatesRowState'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          // Gold for news, the accent's red only for a
                          // failure: at a glance the two used to be the same
                          // colour (owner, 30 December through the lead).
                          color: hasUpdate
                              ? IqraPageColors.gold(
                                  Theme.of(context).brightness ==
                                      Brightness.dark)
                              : context.midad.inkTertiary,
                        ),
                  ),
                );
              },
            ),
            // The account the app posts from: the row says where it goes, and
            // the browser opens it - nothing is loaded inside the app.
            _row(
              context,
              Icons.music_note_outlined,
              Tr.t('تابعنا على تيك توك'),
              () => openLink('https://www.tiktok.com/@iqraappofficial'),
            ),
          
          ]),
          _group(context, Tr.t('المساعدة'), <Widget>[
            _row(
              context,
              Icons.help_outline,
              Tr.t('المساعدة والأسئلة الشائعة'),
              () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const HelpPage())),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IqraSpace.s5),
            child: _VersionFooter(),
          ),
        ],
      ),
      ),
    );
  }

  /// "العلامات" with the count in Arabic-Indic digits when there is one, so the
  /// row says how much is in there without a second line.
  static String _counted(String label, int count) {
    if (count == 0) return label;
    return '$label (${Settings.instance.n(count)})';
  }

  static void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _group(BuildContext context, String title, List<Widget> rows) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
            top: IqraSpace.s3,
            bottom: 4,
          ),
          child: Text(Tr.t(title),
              style: t.labelLarge?.copyWith(color: context.midad.inkTertiary)),
        ),
        IqraCard(
          padding: EdgeInsets.zero,
          child: Column(children: rows),
        ),
      ],
    );
  }

  /// The app's own language, as a row like every other row on this screen:
  /// the name, the language it is set to underneath it, the same icon and the
  /// same chevron. It used to be two bare text labels inline in the row with
  /// no container and no control shape, so it read as text dropped into a card
  /// rather than a setting (owner, 31 December).
  Widget _languageRow(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final String current = s.language == 'en' ? 'English' : 'العربية';
    return AnimatedBuilder(
      animation: s,
      builder: (BuildContext context, _) => _row(
        context,
        Icons.translate,
        Tr.t('اللغة'),
        () => _pickLanguage(context),
        subtitle: Text(current, style: t.bodySmall),
      ),
    );
  }

  /// The choice itself: the same equal-segment control the khatma form uses,
  /// in a sheet, so the app has one way of showing a two-way choice.
  Future<void> _pickLanguage(BuildContext context) async {
    final Settings s = Settings.instance;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        final IqraPalette p = ctx.midad;
        final TextTheme t = Theme.of(ctx).textTheme;
        return StatefulBuilder(builder: (BuildContext ctx, StateSetter setSheet) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(IqraSpace.s4),
              child: Container(
                padding: const EdgeInsets.all(IqraSpace.s4),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(IqraRadius.rCard),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(Tr.t('اللغة'), style: t.titleMedium),
                    const SizedBox(height: IqraSpace.s3),
                    SegmentChoice<String>(
                      options: const <(String, String)>[
                        ('ar', 'العربية'),
                        ('en', 'English'),
                      ],
                      value: s.language,
                      onChanged: (String code) {
                        s.language = code;
                        setSheet(() {});
                      },
                    ),
                    const SizedBox(height: IqraSpace.s3),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(Tr.t('تم')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
  }

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    Widget? subtitle,
    Widget? title,
    Widget? trailing,
  }) {
    final t = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, size: 22),
      title: title ?? Text(Tr.t(label), style: t.bodyLarge),
      subtitle: subtitle,
      trailing: trailing ?? chevronForward(context, size: 20),
    );
  }

  /// A label that mixes Arabic and the product's Latin name, set so the two
  /// words share one size and one baseline: the Latin name is the app's name
  /// and stays Latin (owner, 30 December), but it sat a touch small and off
  /// the Arabic word's baseline when both were one string with a fallback
  /// face. Same family, same style, and the row aligns on the baseline.
  Widget _mixedLabel(BuildContext context, String arabic, String latin) {
    final t = Theme.of(context).textTheme;
    final TextStyle? style = t.bodyLarge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Text(arabic, style: style),
        const SizedBox(width: 5),
        Text(latin,
            style: style?.copyWith(fontFamily: 'IBMPlexSansArabic')),
      ],
    );
  }
}

class DisplayPage extends StatelessWidget {
  const DisplayPage({super.key});

  /// The five sizes, named the way the shipped screen names them. The number
  /// beside each name is the size itself, so a name and a number can never
  /// disagree.
  static const List<String> _sizeNames = <String>[
    'صغير',
    'متوسط',
    'كبير',
    'أكبر',
    'الأكبر',
  ];

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('العرض'))),
      body: AnimatedBuilder(
        animation: s,
        builder: (context, _) => ListView(
          // 14.6, not 16: measured off the shipped page's own frame - the card
          // is 784 px wide there against an 843 px screen, and the same ratio
          // on a 390 dp phone puts the page's margin here.
          padding: const EdgeInsets.symmetric(
            horizontal: 14.6,
            vertical: IqraSpace.s5,
          ),
          children: <Widget>[
            Text(Tr.t('المظهر'), style: t.labelLarge),
            const SizedBox(height: IqraSpace.s3),
            // Three pages, not three words: each choice is a small mushaf page
            // drawn in the colours it stands for, with its name under it, and
            // the chosen one wears a gold frame and a gold tick.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final (int i, List<Object> m) in <List<Object>>[
                  <Object>[ThemeMode.light, Tr.t('فاتح')],
                  <Object>[ThemeMode.dark, Tr.t('داكن')],
                  <Object>[ThemeMode.system, Tr.t('حسب النظام')],
                ].indexed)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: i == 0 ? 0 : IqraSpace.s2,
                      ),
                      child: Column(
                        children: <Widget>[
                          _ThemePreview(
                            mode: m[0] as ThemeMode,
                            selected: s.themeMode == m[0],
                            onTap: () => s.themeMode = m[0] as ThemeMode,
                          ),
                          const SizedBox(height: IqraSpace.s2),
                          Text(
                            m[1] as String,
                            style: t.bodySmall?.copyWith(
                              color:
                                  s.themeMode == m[0] ? p.ink : p.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: IqraSpace.s5),
            Text(Tr.t('حجم خط المصحف'), style: t.labelLarge),
            const SizedBox(height: IqraSpace.s3),
            // One row per size, and the row is the sample: «قُلْ هُوَ اللَّهُ
            // أَحَدٌ» drawn at the size it chooses. A row of numbers alone asks
            // a person to imagine what the largest looks like on the page.
            for (int i = 0; i < IqraMushafText.steps.length; i++)
              Padding(
                // 7.5 dp between rows: the shipped page's own gap, measured
                // between the white bands of two cards. Ours was 4.
                padding: const EdgeInsets.only(bottom: 7.5),
                child: _SizeRow(
                  step: i,
                  name: Tr.t(_sizeNames[i]),
                  size: IqraMushafText.steps[i].size,
                  selected: s.mushafStep == i,
                  onTap: () => s.mushafStep = i,
                ),
              ),
            const SizedBox(height: IqraSpace.s1),
            Text(
              Tr.t(
                'أصغر حجم هو الذي تُعرض به الصفحة كاملة بلا تمرير. وإذا لم يتّسع النص لإطار الصفحة عند حجم أكبر نُمرّر الصفحة عموديًا ولا نُصغّر.',
              ),
              style: t.bodySmall?.copyWith(color: p.inkTertiary, height: 1.6),
            ),
            const SizedBox(height: IqraSpace.s5),
            Text(Tr.t('لون صفحة المصحف'), style: t.labelLarge),
            const SizedBox(height: IqraSpace.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final (int i, List<Object> tone) in <List<Object>>[
                  <Object>['paper', Tr.t('ورق'), IqraPageTone.paper],
                  <Object>['sand', Tr.t('رملي'), IqraPageTone.sand],
                  <Object>['night', Tr.t('ليل'), IqraPageTone.night],
                ].indexed)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: i == 0 ? 0 : IqraSpace.s2,
                      ),
                      child: Column(
                        children: <Widget>[
                          // The name is IN the card, on the paper it names.
                          // Under the card it read as a caption for the row
                          // («ضع الأسماء بداخل الكارت وليس خارجه», 29
                          // December), and the shipped screen has it inside.
                          InkWell(
                            onTap: () => s.pageTone = tone[0] as String,
                            borderRadius: BorderRadius.circular(IqraRadius.rSm),
                            child: Container(
                              // 49 dp: the shipped page's own colour card.
                              height: 49,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: (tone[2] as IqraPageTone).page,
                                borderRadius:
                                    BorderRadius.circular(IqraRadius.rSm),
                                border: Border.all(
                                  color: s.pageTone == tone[0]
                                      ? p.prayerNext
                                      : IqraPageColors.edgeOn(
                                          (tone[2] as IqraPageTone).page,
                                          Theme.of(context)
                                              .scaffoldBackgroundColor,
                                          p.hairline,
                                        ),
                                  width: s.pageTone == tone[0] ? 1.4 : 1,
                                ),
                              ),
                              child: Text(
                                tone[1] as String,
                                style: t.bodySmall?.copyWith(
                                  // The ink follows the PAPER the name sits on,
                                  // not the app's theme: «ليل» is a black page
                                  // in light mode and «ورق» is cream in dark
                                  // mode. Reading the theme's own ink made
                                  // «رملي» and «ورق» nearly invisible in the
                                  // dark theme.
                                  color: (tone[2] as IqraPageTone)
                                              .page
                                              .computeLuminance() <
                                          0.4
                                      ? IqraPageColors.nightInk
                                      : IqraPageColors.paperInk,
                                ),
                              ),
                            ),
                          ),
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
}

/// One of the three appearance choices, drawn as a page: the paper, a few
/// lines of words, and the print's terracotta rule under them.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const Color gold = IqraPageColors.goldLight;

    Widget page(Color bg, Color fg) => Container(
          color: bg,
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // Two lines and the rule, as the shipped page draws them.
              for (int i = 0; i < 2; i++) ...<Widget>[
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 2),
              Container(
                height: 4,
                margin: const EdgeInsetsDirectional.only(end: 18),
                decoration: BoxDecoration(
                  color: IqraPageColors.paperMarker,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(IqraRadius.rSm),
      child: Container(
        height: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(IqraRadius.rSm),
          border: Border.all(
            color: selected ? gold : context.midad.hairline,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(IqraRadius.rSm),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: mode == ThemeMode.system
                    // Both pages at once, which is what «حسب النظام» means:
                    // the dark one beside the light one.
                    ? Row(
                        children: <Widget>[
                          Expanded(
                            child: page(IqraPageColors.paperPage,
                                IqraPageColors.paperInk),
                          ),
                          Expanded(
                            child: page(IqraPageColors.nightPage,
                                IqraPageColors.nightInk),
                          ),
                        ],
                      )
                    : page(
                        mode == ThemeMode.dark
                            ? IqraPageColors.nightPage
                            : IqraPageColors.paperPage,
                        mode == ThemeMode.dark
                            ? IqraPageColors.nightInk
                            : IqraPageColors.paperInk,
                      ),
              ),
              if (selected)
                // The shipped page puts the tick in the card's top-LEFT
                // corner, not the right: measured off its own frame on 29
                // December (crop /downloads/theme_cmp2.png, top row).
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: gold,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, size: 12, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One mushaf size: the sample on the right at its own size, the name and the
/// number on the left, and a tick beside the sample of the chosen one.
class _SizeRow extends StatelessWidget {
  const _SizeRow({
    required this.step,
    required this.name,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final int step;
  final String name;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    // The row is the sample, and the sample is drawn at the size it chooses.
    //
    // Two versions came before this one and both were wrong in the same way.
    // The first grew each row with its sample (60, 60, 64, 70, 75 dp) and the
    // column read as a staircase. The second pinned every row to 57.5 dp and
    // put the sample in a FittedBox that scaled it DOWN to fit - so all five
    // samples came out the same apparent size and the row told the reader a
    // number instead of showing him the size (owner, 30 December: «الصورة مش
    // بتعكس حجم الخط خالص»). A box that scales the sample cannot show a size.
    //
    // So: the sample is laid out at its own size, the row is at least as tall
    // as the shipped card and taller when the sample needs it, and the name
    // block keeps its own column on the far side with the same gutter the card
    // has on the other edge.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 57.5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: IqraSpace.s3,
            vertical: IqraSpace.s2h,
          ),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(IqraRadius.rSm),
            border: Border.all(
              color: selected ? p.prayerNext : p.hairline,
              // 1.4 dp: the shipped card's own frame, measured at ~3 px.
              width: selected ? 1.4 : 1,
            ),
          ),
          // Right to left: the sample at the start (the right edge), its tick
          // immediately to its left, and the name and its number in one column
          // at the far end. Both halves sit on the row's centre line, so a
          // taller row grows around them instead of pushing one up.
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          textDirection: TextDirection.rtl,
                          style: IqraMushafText.at(step, color: p.ink),
                        ),
                      ),
                      if (selected) ...<Widget>[
                        const SizedBox(width: IqraSpace.s2),
                        Icon(Icons.check, size: 18, color: p.prayerNext),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: IqraSpace.s3),
              // One block, one edge: the name and its number share the column's
              // start edge so they read as a pair, and the column is as wide as
              // its own content - a fixed 64 dp box left the value hanging at
              // the card's edge, away from everything else on the row.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(name, style: t.bodySmall?.copyWith(color: p.ink)),
                  Text(
                    // A whole size prints whole: «٢٠» and «٢٢», not «٢٠٫٠».
                    // The shipped screen padded every value to one decimal and
                    // the owner read the trailing zero as a defect (30
                    // December). A half step still prints its fraction with the
                    // Arabic separator: «١٨٫٧».
                    fmtDecimal(size, latin: s.latinDigits),
                    style: t.bodySmall?.copyWith(color: p.inkTertiary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SourcesPage extends StatefulWidget {
  const SourcesPage({super.key});
  @override
  State<SourcesPage> createState() => _SourcesPageState();
}

class _SourcesPageState extends State<SourcesPage> {
  String? _tanzil;
  /// The adhkar corpus's provenance, read once with the page: the waqf notice
  /// the edition's terms require, the year, the ISBN, the book's page, and the
  /// corpus's own attribution sentence.
  Map<String, String?> _adhkar = const <String, String?>{};
  List<Map<String, Object?>> _tafsirSources = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // The verbatim notice the Qur'an database carries. It used to ask for a
    // key called `tanzil_copyright`, which no database has, so the screen fell
    // back to the app's own English sentence while the real copyright block
    // sat unread in `text_notice_verbatim`. The block is shown as it stands,
    // with its line breaks and its capitals: shortening it would be editing a
    // notice whose own first line asks that it not be changed.
    final copyright =
        await Content.instance.meta('text_notice_verbatim') ??
        await Content.instance.meta('text_license') ??
        await Content.instance.meta('tanzil_copyright') ??
        await Content.instance.meta('copyright');
    final sources = await Content.instance.tafsirSources();
    final adhkar = <String, String?>{
      'waqf': await Content.instance.adhkarMeta('waqf_notice'),
      'year': await Content.instance.adhkarMeta('edition_year'),
      'isbn': await Content.instance.adhkarMeta('edition_isbn'),
      'page': await Content.instance.adhkarMeta('source_page'),
      'text': await Content.instance.adhkarAttribution(),
    };
    if (mounted) {
      setState(() {
        _tanzil = copyright;
        _tafsirSources = sources;
        _adhkar = adhkar;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('المصادر والتراخيص'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(IqraSpace.s5),
              children: <Widget>[
                Text(
                  Tr.t('كل محتوى في التطبيق موثّق بمصدره وترخيصه.'),
                  style: t.bodySmall,
                ),
                SectionHeader(Tr.t('التلاوة وخريطة الوقت')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(_timingTitle(), style: t.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        _timingLine(),
                        style: t.bodySmall?.copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
                SectionHeader(Tr.t('القرآن الكريم')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(Tr.t('نص المصحف، Tanzil Project'), style: t.titleLarge),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _tanzil ?? 'Tanzil Quran text, CC BY 3.0. Verbatim copies only, source named with a link to tanzil.net.',
                              textAlign: TextAlign.left,
                              style: t.bodySmall?.copyWith(height: 1.6),
                            ),
                            const SizedBox(height: 2),
                            // A real link: tapping it opens the site in the
                            // browser. A printed URL is not a link.
                            InkWell(
                              onTap: () async {
                                final bool ok = await openLink(
                                  'https://tanzil.net',
                                );
                                if (!ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        Tr.t('لم يُفتح المتصفح. العنوان: https://tanzil.net'),
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Text(
                                'https://tanzil.net',
                                textAlign: TextAlign.left,
                                style: t.bodySmall?.copyWith(
                                  color: p.prayerNext,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SectionHeader(Tr.t('التاريخ الهجري')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(Tr.t('دار الإفتاء المصرية'), style: t.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        Tr.t('التاريخ الهجري المعلن. يُطلب مرة واحدة في اليوم، ويُحفظ التاريخ '
                            'الذي أُعلن مع اليوم الميلادي الذي ورد فيه، ثم يُعدّ منه بقية '
                            'الشهر. وإن تعذّر الطلب عُرض التاريخ المحسوب على تقويم أم القرى '
                            'مع بيان ذلك. والتقويم الهجري عند أهله يقوم على رؤية الهلال لا '
                            'على الحساب، فقد يختلف اليوم بين بلد وبلد بيوم، والتاريخ هنا '
                            'ليس حكمًا شرعيًا.'),
                        style: t.bodySmall?.copyWith(height: 1.6),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'https://di107.dar-alifta.org/api/HijriDate?langID=1',
                          textAlign: TextAlign.left,
                          style: t.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                SectionHeader('التفسير'),
                for (final s in _tafsirSources)
                  Padding(
                    padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                    child: IqraCard(
                      padding: const EdgeInsets.all(IqraSpace.s4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(s['name'] as String? ?? '', style: t.bodyLarge),
                          Text(
                            '${s['provider']} | ${s['version']}',
                            style: t.bodySmall,
                          ),
                          // Their terms are a re-publishing permission, not a
                          // licence granted to this app, and the version has to
                          // be visible - it is one of their conditions.
                          Text(
                            Tr.t('يُعاد نشره وفق شروط إعادة النشر المعلنة على '
                                'QuranEnc.com، والنص كما هو دون تغيير | ') + ' '
                            // A retrieval date describes the app's own
                            // record-keeping, not scripture, so it stays in
                            // Latin digits whatever the display preference is.
                            // The same rule as the copyright year and the
                            // build number: the digits that describe the app
                            // are the ones a person compares against a file
                            // name or a release page.
                            '${Tr.t('جُلب في')} ${fmtIsoDate('${s['retrieved'] ?? ''}', latinDigits: true)}',
                            style: t.bodySmall?.copyWith(
                              color: p.inkSecondary,
                              height: 1.6,
                            ),
                          ),
                          Text(s['url'] as String? ?? '', style: t.bodySmall),
                          const SizedBox(height: 4),
                          // Their condition is that the publisher be named, not
                          // only the site, and that the version is visible. The
                          // version is on the line above; this names the
                          // publisher behind each text.
                          Text(
                            Tr.t(
                              s['id'] == 'mokhtasar'
                                  ? 'الناشر: مركز تفسير للدراسات القرآنية، عن طريق QuranEnc.com.'
                                  : 'المؤلف: الشيخ عبد الرحمن بن ناصر السعدي، عن طريق QuranEnc.com.',
                            ),
                            style: t.bodySmall?.copyWith(height: 1.6),
                          ),
                          const SizedBox(height: 4),
                          // Their conditions, where they publish them: the home
                          // page's terms dialog, and the route they give for a
                          // note on a translation. Their summary states that a
                          // reader's observation is to be sent to the source,
                          // and until now the app had no way to honour it.
                          Wrap(
                            spacing: IqraSpace.s3,
                            runSpacing: 2,
                            children: <Widget>[
                              InkWell(
                                onTap: () async {
                                  final bool ok = await openLink(
                                    'https://quranenc.com/ar/home#terms',
                                  );
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          Tr.t(
                                            'لم يُفتح المتصفح. العنوان: https://quranenc.com/ar/home',
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  Tr.t('شروط النشر عند QuranEnc'),
                                  style: t.bodySmall?.copyWith(
                                    color: p.prayerNext,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () async {
                                  final bool ok = await openLink(
                                    'https://quranenc.com/ar/home/contact_us',
                                  );
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          Tr.t(
                                            'لم يُفتح المتصفح. العنوان: https://quranenc.com/ar/home/contact_us',
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  Tr.t('أبلغ عن ملاحظة على التفسير'),
                                  style: t.bodySmall?.copyWith(
                                    color: p.prayerNext,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                SectionHeader(Tr.t('التلاوات')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // The block agreed with the auditor, verbatim, with the
                      // date and the closing line. It quotes MP3Quran's own
                      // published statement as theirs and cites the page they
                      // offer as proof; it never says permission, licence or
                      // granted, because their statement is theirs and we cite
                      // it. The last line is the third-party caveat: an
                      // operator's statement cannot bind the reciters, the
                      // mosques or the production houses, and a screen that
                      // stopped at "all rights are available" would read as
                      // though it did.
                      Text(Tr.t('التلاوات وخريطة وقت الآيات'), style: t.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        Tr.t('المصدر: MP3Quran.net، https://www.mp3quran.net'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      Text(
                        Tr.t('الصوت يُبثّ من مضيف MP3Quran ولا يُضمَّن داخل التطبيق.'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      Text(
                        Tr.t('خرائط وقت الآيات مبنية على بيانات MP3Quran ومضمّنة داخل التطبيق.'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      Text(
                        Tr.t('بيان الحقوق كما ينشره الموقع: «جميع الحقوق متاحة للجميع، ويحق لأي زائر أو مطور استخدام أي مادة أو رابط من الموقع»'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'https://mp3quran.net/eng/privacy',
                          style: t.bodySmall?.copyWith(
                            fontSize: IqraType.micro.size,
                          ),
                        ),
                      ),
                      Text(
                        Tr.t('تاريخ التحقق: 25 ديسمبر 2026'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      Text(
                        Tr.t('التلاوات بأصوات قرّائها، وحقوق التسجيلات لأصحابها.'),
                        style: t.bodySmall?.copyWith(height: 1.7),
                      ),
                      const SizedBox(height: 8),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'audio: cdn.mp3quran.net/audio/{code}/{surah}.mp3',
                              style: t.bodySmall?.copyWith(
                                fontSize: IqraType.micro.size,
                              ),
                            ),
                            Text(
                              'maps: assets/timings/{id}.json',
                              style: t.bodySmall?.copyWith(
                                fontSize: IqraType.micro.size,
                              ),
                            ),
                            Text(
                              'retrieved: 2026-12-25',
                              style: t.bodySmall?.copyWith(
                                fontSize: IqraType.micro.size,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: IqraSpace.s3),
                SectionHeader(Tr.t('الخطوط')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // The mushaf's own face. Its licence is not an OFL: it
                      // is the King Fahd Complex's end-user agreement, it
                      // travels inside the font file, and it must travel with
                      // the font here too - so the whole text is an asset of
                      // the app and the row opens it. Three things this block
                      // must never say: that the Complex gave permission (it
                      // granted use, copy and distribution free of cost, and
                      // no letter exists), that it reviewed or endorses the
                      // app, or that the face is ours or was adapted. It is
                      // theirs, shipped unmodified.
                      _LicenseRow(
                        title: Tr.t('الخط العثماني حفص، مجمع الملك فهد'),
                        note: Tr.t(
                            'الخط العثماني حفص من إنتاج مجمع الملك فهد لطباعة '
                            'المصحف الشريف، المدينة المنورة، ويُوزَّع هنا دون '
                            'تعديل ودون مقابل، بموجب اتفاقية ترخيص المستخدم '
                            'النهائي المنشورة بأكملها في هذا القسم.'),
                        asset: 'assets/licenses/EULA-UthmanicHafs.txt',
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: IqraSpace.s1),
                        // LTR: an English sentence inside an RTL page takes the
                        // paragraph direction of the page otherwise, and the
                        // full stops jump to the wrong end of the line.
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            'The Uthmani Hafs font is by the King Fahd '
                            'Glorious Quran Printing Complex, Madinah, and is '
                            'redistributed here unmodified and free of charge '
                            'under the Complex\'s end-user licence agreement. '
                            'The full text of that agreement is one button '
                            'above, on this screen.',
                            textAlign: TextAlign.left,
                            style: t.bodySmall?.copyWith(
                              color: p.inkTertiary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: IqraSpace.s1),
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            'info@qurancomplex.gov.sa',
                            style: t.bodySmall?.copyWith(
                              color: p.inkTertiary,
                              fontSize: IqraType.micro.size,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: IqraSpace.s5),
                      _LicenseRow(
                        title: Tr.t('Iqra Naskh، رخصة OFL 1.1'),
                        note: Tr.t(
                            'نسخة معدّلة من خط Scheherazade New: اختُصر الخط '
                            'لتقليل حجم التطبيق، ورخصة OFL لا تسمح لنسخة معدّلة '
                            'بحمل الاسم المحفوظ، فلذلك سُمّي باسم آخر.'),
                        asset: 'assets/licenses/OFL-IqraNaskh.txt',
                      ),
                      const Divider(height: IqraSpace.s5),
                      _LicenseRow(
                        title: Tr.t('IBM Plex Sans Arabic، رخصة OFL 1.1'),
                        note: Tr.t('خط الواجهة، كما هو من IBM دون تعديل.'),
                        asset: 'assets/licenses/OFL-IBMPlexSansArabic.txt',
                      ),
                    ],
                  ),
                ),
                SectionHeader('الأذكار'),
                IqraCard(
                  child: Builder(
                    builder: (BuildContext context) {
                      // The corpus's own attribution, verbatim: the book, the
                      // author, the publisher of the approved edition and the
                      // permission it is reused under. Nothing here is written
                      // by the app.
                      final String? source = _adhkar['text'];
                      final String? waqf = _adhkar['waqf'];
                      final String? year = _adhkar['year'];
                      final String? isbn = _adhkar['isbn'];
                      final String? page = _adhkar['page'];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // The edition's own terms put this line on the cover,
                          // and the app was carrying it nowhere. It is the
                          // corpus's value, not a string typed here, and it
                          // stands alone on its line as the cover sets it.
                          if (waqf != null && waqf.trim().isNotEmpty) ...<Widget>[
                            Text(
                              waqf,
                              style: t.bodyMedium?.copyWith(
                                color: p.ink,
                                height: 1.7,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          // The wording the register agreed: what the source
                          // is, what it says about the edition, the terms it
                          // is reused under, and an explicit refusal to claim
                          // a licence nobody granted.
                          Text(
                            Tr.t('حصن المسلم من أذكار الكتاب والسنة، تأليف د. سعيد بن '
                                'علي بن وهف القحطاني.'),
                            style: t.bodySmall?.copyWith(height: 1.7),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Tr.t('النص والتخريج من النسخة المنشورة على موقع دار الإسلام '
                                '(IslamHouse)، وهي التي يسميها الموقع «الطبعة المعتمدة».'),
                            style: t.bodySmall?.copyWith(height: 1.7),
                          ),
                          if (year != null && year.trim().isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              Tr.t('سنة النشر: {y}', <String, String>{'y': year}),
                              style: t.bodySmall?.copyWith(height: 1.7),
                            ),
                          ],
                          if (isbn != null && isbn.trim().isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              // The number is an LTR run inside an RTL
                              // paragraph: without the isolate the bidi
                              // algorithm reverses its hyphen-separated
                              // groups, and the ISBN printed itself backwards
                              // (978-603-01-8927-4 as 4-8927-01-603-978).
                              Tr.t('ردمك: {i}',
                                  <String, String>{'i': ltrRun(isbn)}),
                              style: t.bodySmall?.copyWith(height: 1.7),
                            ),
                          ],
                          if (page != null && page.trim().isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            // The book's own page, as a link: a printed address
                            // is not a link, the same rule the Tanzil row keeps.
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: InkWell(
                                onTap: () async {
                                  final bool ok = await openLink(page);
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          Tr.t('لم يُفتح المتصفح. العنوان: {u}',
                                              <String, String>{'u': page}),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  page,
                                  textAlign: TextAlign.left,
                                  style: t.bodySmall?.copyWith(
                                    color: p.prayerNext,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            Tr.t('يُعاد استخدامه كما هو دون تغيير في المحتوى، مع الإشارة '
                                'إلى المؤلف وإلى المصدر، وفق شروط النشر المعلنة على الموقع.'),
                            style: t.bodySmall?.copyWith(height: 1.7),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            Tr.t('لا ندّعي ترخيصًا من ناشر الكتاب، ولا ننسب النص إلى غير '
                                'مؤلفه.'),
                            style: t.bodySmall?.copyWith(height: 1.7),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            Tr.t('نص المصدر كما ورد:'),
                            style: t.labelSmall?.copyWith(color: p.inkTertiary),
                          ),
                          const SizedBox(height: 4),
                          // The corpus's own attribution, verbatim and in full.
                          // It is English because the corpus wrote it that way;
                          // summarising it would be editing the source.
                          Text(
                            source ?? '—',
                            textDirection: TextDirection.ltr,
                            style: t.bodySmall?.copyWith(
                              height: 1.6,
                              color: p.inkSecondary,
                              fontSize: IqraType.micro.size,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            Tr.t('لا يُعرض عدد التكرار إلا حيث نصّ المصدر عليه.'),
                            style: t.bodySmall?.copyWith(
                              height: 1.7,
                              color: p.inkTertiary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                SectionHeader(Tr.t('حقوق النشر')),
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _CopyrightLine(),
                      const SizedBox(height: 2),
                      const _VersionLine(),
                      const SizedBox(height: 4),
                      // Centred like the two lines above it: the block reads
                      // as one notice, and a line that starts at the edge
                      // while the others sit in the middle is the one thing
                      // the eye catches (owner, 31 December). Full width with
                      // a centred run, so it holds in both languages and both
                      // themes without depending on the ambient direction.
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          Tr.t('هذا بيان ملكية التطبيق، وليس ترخيصًا للمحتوى.'),
                          style: t.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: IqraSpace.s7),
              ],
            ),
    );
  }
}

/// The owner's own notice, not a licence: one Arabic sentence, centred.
///
/// It used to be wrapped in a forced LTR run to keep the Latin name in place,
/// and that is what made the line read as a bidi mess (owner, 30 December).
/// The sentence is Arabic now and carries no Latin run, so it is drawn in the
/// ambient direction and nothing can reorder it.
class _CopyrightLine extends StatelessWidget {
  const _CopyrightLine();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final style = t.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.5,
    );
    return SizedBox(
      width: double.infinity,
      child: Text(
        kCopyright,
        style: style,
        textAlign: TextAlign.center,
        // The line is Latin: it runs left to right even here (owner, 30
        // December: «© في أول السطر من الشمال»).
        textDirection: TextDirection.ltr,
      ),
    );
  }
}

/// The version, on its own line under the notice and aligned with it: the
/// owner's decision on 30 December is two lines, the sentence and then the
/// build, never one line holding both.
class _VersionLine extends StatelessWidget {
  const _VersionLine();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final String version = AppVersion.name;
    if (version.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: Text(
        'iqra ${ar(version, latin: true)}',
        style: t.bodySmall?.copyWith(
          color: context.midad.inkTertiary,
          height: 1.5,
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      ),
    );
  }
}

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});
  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  /// The version the installed package actually carries. One reader for the
  /// whole app: this screen, the footer under it, and the bug report all ask
  /// the platform through [AppVersion], so none of them can drift from the
  /// build.
  Future<void> _loadVersion() async {
    await AppVersion.refresh();
    if (!mounted || AppVersion.name.isEmpty) return;
    // The version is a technical identifier and stays in Latin digits, on
    // every screen that prints it. It is the one carve-out from the app's own
    // numerals, and it is deliberate: he compares builds by this number, and
    // «١٥٫٥» style digits turn a build id into something he has to transliterate.
    // His own words on the date line are the same rule: «2026 بالانجلش مش
    // بالعربي». The digit form is fixed here, so no locale and no setting can
    // move it.
    setState(() => _version = Tr.t('الإصدار {v}',
          <String, String>{'v': ar(AppVersion.label, latin: true)}));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final List<String> stanzas = <String>[
      Tr.t('هذا العمل صدقةٌ لوجه الله تعالى.'),
      Tr.t('سهرتُ عليه ليالٍ، وتعبْتُ فيه، ولم أُرد به دنيا.'),
      Tr.t('إن انتفعْتَ به، فادعُ الله أن ينفع به، وأن يتقبّله خالصًا لوجهه الكريم.'),
      Tr.t('وإن وجدتَ فيه خطأً فسدِّده لي، وإن وجدتَ فيه خيرًا فانشره.'),
      Tr.t('ولا تنسَني من دعوةٍ صادقة؛ فربَّ دعوةٍ بظهر الغيب تُغيّر كل شيء.'),
    ];
    return Scaffold(
      // One name in both languages: «عن iqra» in Arabic, «About iqra» in
      // English. His line of 27 December ended the two-script spelling -
      // «سيبك من العربي هنوحد iqra في كل حاجه» - and this title bar was the
      // last place that still printed the Arabic name.
      appBar: AppBar(title: Text(Tr.t('عن iqra'))),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          // One screen, no scrolling. The dedication is the centre of this
          // page, so it keeps its generous size where there is room and gives
          // way on a short phone instead of pushing the last line out of view.
          final bool roomy = c.maxHeight >= 720;
          final double dedicationSize = roomy ? 19 : 15.5;
          final double stanzaGap = roomy ? 10 : 3;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              IqraSpace.s5,
              roomy ? IqraSpace.s3 : IqraSpace.s1,
              IqraSpace.s5,
              IqraSpace.s3,
            ),
            children: <Widget>[
              Center(
                child: Column(
                  children: <Widget>[
                    // The product's own mark, not a Material glyph. This is
                    // the same file the launcher is built from -
                    // assets/brand/app_icon.png is the master, and the
                    // mipmap-*/ic_launcher PNGs are that master downscaled -
                    // so About and the home screen can never show two
                    // different logos. A stock book icon here read as a
                    // template, and it was the first thing the eye landed on.
                    Image.asset(
                      'assets/brand/app_icon.png',
                      width: roomy ? 40 : 32,
                      height: roomy ? 40 : 32,
                      filterQuality: FilterQuality.high,
                    ),
                    SizedBox(height: roomy ? 4 : 2),
                    Text('iqra', style: t.headlineSmall),
                    Text(_version ?? ' ', style: t.bodySmall),
                  ],
                ),
              ),
              SizedBox(height: roomy ? IqraSpace.s3 : IqraSpace.s2),
              Text(
                Tr.t('تطبيق للقرآن الكريم والتلاوة والتفسير ومواقيت الصلاة والأذكار، '
                    'يعمل دون اتصال في وظائفه الأساسية، وبياناتك محفوظة على جهازك، '
                    'ولا يخرج منه شيء إلا البلاغ الذي ترسله بنفسك.'),
                style: t.bodySmall?.copyWith(height: 1.5),
              ),
              SizedBox(height: roomy ? IqraSpace.s4 : IqraSpace.s3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s3),
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < stanzas.length; i++) ...<Widget>[
                      if (i > 0) SizedBox(height: stanzaGap),
                      // The same rule as the tasbih counter: the du'a is set in
                      // the Hafs face, and that face draws the Arabic comma as
                      // its own ornate mark, which at this size reads as a dark
                      // disc in a ring in the middle of a line. Runs of
                      // scripture stay in the scripture face; punctuation is
                      // set in the interface face through the same helper.
                      Text.rich(
                        dhikrSpan(
                          stanzas[i],
                          TextStyle(
                            fontFamily: IqraFonts.mushaf,
                            fontSize: dedicationSize,
                            height: roomy ? 1.6 : 1.45,
                            color: context.midad.ink,
                          ),
                          punctuationStyle: TextStyle(
                            fontFamily: IqraFonts.ui,
                            fontSize: dedicationSize * 0.66,
                            height: (roomy ? 1.6 : 1.45) * 1.5,
                            color: context.midad.ink,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: roomy ? IqraSpace.s5 : IqraSpace.s3),
              FilledButton.icon(
                onPressed: () async {
                  final shared = await shareApp();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        shared
                            ? Tr.t('الرابط جاهز للمشاركة')
                            : Tr.t('تعذّرت المشاركة على هذا الجهاز'),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.share, size: 18),
                label: Text(Tr.t('شارك التطبيق')),
              ),
              // This card held two rows - المصادر والتراخيص and الخصوصية - and
              // both of those pages are rows on the More tab already. A page
              // that opens onto the page behind it is a loop, which is what he
              // described: About keeps its icon, name, version, description,
              // du'a, share button and copyright, and nothing else.
              SizedBox(height: roomy ? IqraSpace.s4 : IqraSpace.s3),
              // The one door to the licences. The texts are the same texts the
              // app ships - nothing was removed - but the package list is no
              // longer part of what a person sees while using the app.
              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LicencesPage(),
                    ),
                  ),
                  icon: const Icon(Icons.code_outlined, size: 18),
                  label: Text(Tr.t('التراخيص')),
                ),
              ),
              SizedBox(height: roomy ? IqraSpace.s4 : IqraSpace.s3),
              const Center(child: _CopyrightLine()),
            ],
          );
        },
      ),
    );
  }
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  /// One card per idea, the heading inside its own card. The page was plain
  /// paragraphs on the bare background while every other screen in the app is
  /// built from cards, and the third paragraph had no heading at all so it read
  /// as a continuation of the second (owner, 31 December). The words are
  /// unchanged; only the layout is.
  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    Widget section(String heading, String body) => IqraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(Tr.t(heading), style: t.titleMedium),
              const SizedBox(height: IqraSpace.s2),
              Text(body, style: t.bodyLarge?.copyWith(height: 1.7)),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('الخصوصية'))),
      body: ListView(
        padding: const EdgeInsets.all(IqraSpace.s5),
        children: <Widget>[
          section(
            'ما يُحفظ على جهازك',
            Tr.t('موضع القراءة، إعدادات العرض، تقدم الأذكار، عدد المسبحة، وتفضيلات التنبيه، كلها محفوظة محليًا.'),
          ),
          const SizedBox(height: IqraSpace.s3),
          section(
            'ما يخرج من جهازك',
            Tr.t('لا يُرسل شيء عن قراءتك. التلاوات تُبثّ من MP3Quran عند التشغيل، '
                'ويُطلب توقيت الآيات من نفس الخدمة عند الحاجة. الموقع يُستخدم على الجهاز فقط.'),
          ),
          const SizedBox(height: IqraSpace.s3),
          section(
            'التاريخ الهجري',
            Tr.t('ويُطلب التاريخ الهجري مرة واحدة في اليوم من موقع دار الإفتاء المصرية '
                '(dar-alifta.org) لقراءة التاريخ المعلن. الطلب لا يحمل أي شيء عنك: لا اسم ولا موقع '
                'ولا معرّف جهاز، وإن تعذّر الطلب يعمل التطبيق كما هو بالتاريخ المحسوب.'),
          ),
          const SizedBox(height: IqraSpace.s5),
        ],
      ),
    );
  }
}

/// The size as it is written on the control: whole numbers as they are, and the
/// half step with the Arabic decimal separator.
String _sizeLabel(Settings s, double size) =>
    fmtDecimal(size, latin: s.latinDigits);

/// Which recitation is playing, in the reader's own words.
String _timingTitle() {
  final Recitation? r = AudioService.instance.recitation;
  if (r == null) return Tr.t('لا تلاوة قيد التشغيل الآن');
  final int? surah = AudioService.instance.surah;
  // The name here is chrome in a settings row, so it follows the language: the
  // service holds the mushaf's Arabic and the number is what looks the English
  // one up.
  final String name = Tr.isEnglish && surah != null && surahNameEn(surah).isNotEmpty
      ? surahNameEn(surah)
      : AudioService.instance.surahName;
  return surah == null ? r.label : '$name | ${r.label}';
}

/// The highlight's state, named honestly: the map is either installed and
/// checked against the file that is playing, installed and not yet checked, or
/// not installed at all. If it ever fails again, this line says which.
String _timingLine() {
  switch (AudioService.instance.timingsState) {
    case 'verified':
      // The one fact the app can compute: the map's length equals the file's.
      // It cannot say the map is correct - nobody checked it against the words
      // - so it does not say so.
      return Tr.t('خريطة وقت الآيات مثبّتة، وطولها يطابق طول ملف التلاوة الذي يعمل الآن. '
          'التظليل يتبع التلاوة آيةً بآية.');
    case 'unverified':
      return Tr.t('خريطة وقت الآيات مثبّتة، ولم يُتحقَّق منها بعد مقابل طول الملف. '
          'يُتحقَّق منها تلقائيًا بعد أن يقرأ المشغّل طول التلاوة.');
    case 'partial':
      // The map stops before the surah does. Saying "verified" here would
      // promise a highlight on ayahs that have no timing at all.
      return Tr.t('خريطة الوقت تغطي أول السورة فقط، فلا تظليل بعد آخر آية فيها. '
          'الصوت يعمل إلى نهاية السورة.');
    case 'failed':
      return Tr.t('لم تُثبَّت خريطة وقت لهذه التلاوة، فلا تظليل. الصوت يعمل، والتظليل متوقف.');
    default:
      return Tr.t('خرائط وقت الآيات تأتي مع التطبيق لكل قارئ معروض. '
          'شغّل تلاوة ثم عُد إلى هنا لترى حالتها.');
  }
}

/// The line at the foot of المزيد: what this is, which build it is, and whose
/// rights the line speaks for.
///
/// The version comes from the package, not from this file, because he asks
/// which build he is on more than he asks anything else. The rights sentence
/// is about the app; the Qur'an text belongs to others and is credited in
/// المصادر والتراخيص, so this line must not be read as a claim on it.
class _VersionFooter extends StatefulWidget {
  const _VersionFooter();

  @override
  State<_VersionFooter> createState() => _VersionFooterState();
}

class _VersionFooterState extends State<_VersionFooter> {
  @override
  void initState() {
    super.initState();
    AppVersion.footerMounted();
    AppVersion.ensure().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    // The retry exists to fill this label; with the label gone there is
    // nothing to wait for, and a pending timer outliving the tree is a
    // failure in a harness and a dead callback on a phone.
    AppVersion.footerDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;

    return Text(
      // The notice alone. The build number is not this footer's business: the
      // owner's decision on 30 December is that «عن iqra» carries the version
      // on its own line, and a second copy here only made one bidi line out of
      // two facts.
      kCopyright,
      style: t.bodySmall?.copyWith(color: p.inkTertiary),
      textAlign: TextAlign.center,
      // Latin, left to right, in both languages.
      textDirection: TextDirection.ltr,
      maxLines: 2,
    );
  }
}

/// One font's licence: what it is, why it is what it is, and the whole text of
/// the licence it ships under. The text is an asset of the app, so the claim
/// that it is included is true rather than intended.
class _LicenseRow extends StatelessWidget {
  const _LicenseRow({
    required this.title,
    required this.note,
    required this.asset,
  });
  final String title;
  final String note;
  final String asset;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: t.bodyLarge),
        const SizedBox(height: 2),
        Text(
          note,
          style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LicenseTextPage(title: title, asset: asset),
              ),
            ),
            child: Text(Tr.t('نص الرخصة كاملًا')),
          ),
        ),
      ],
    );
  }
}

/// The full licence, as it ships, scrollable and selectable so it can be read
/// or copied. No summary: the OFL asks for the text, and a summary is not it.
class LicenseTextPage extends StatefulWidget {
  const LicenseTextPage({super.key, required this.title, required this.asset});
  final String title;
  final String asset;

  @override
  State<LicenseTextPage> createState() => _LicenseTextPageState();
}

class _LicenseTextPageState extends State<LicenseTextPage> {
  String? _text;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final String t = await rootBundle.loadString(widget.asset);
      if (mounted) setState(() => _text = t);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _failed
          // A licence that cannot be read is said, not shown blank.
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(IqraSpace.s5),
                child: Text(
                  Tr.t('تعذّر فتح نص الرخصة داخل التطبيق.'),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            )
          : _text == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(IqraSpace.s5),
              children: <Widget>[
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    _text!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(height: 1.6, color: p.ink),
                  ),
                ),
              ],
            ),
    );
  }
}
