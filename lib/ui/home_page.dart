// Home: the dashboard. Six blocks, and every one of them opens the real screen.
import 'package:flutter/foundation.dart';
import '../core/surah_names_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../data/hijri_date.dart';
import '../core/haptics.dart';
import '../core/settings.dart';
import '../data/content.dart';
import '../data/khatma.dart';
import '../data/daily_message.dart';
import '../data/prayer.dart';
import '../data/daily_message.dart' show slotFor, slotTitle;
import '../data/update_check.dart';
import '../core/links.dart';
import 'adhkar_page.dart';
import 'khatma_page.dart';
import 'entries.dart';
import 'shell.dart';
import 'home_ayah_card.dart';
import 'quran_page.dart' show openReader;
import 'widgets.dart';
import 'direction.dart';
import '../core/strings.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RouteAware {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Settings.instance.positionSettled.addListener(_onReaderClosed);
    _load();
  }

  @override
  void dispose() {
    Settings.instance.positionSettled.removeListener(_onReaderClosed);
    super.dispose();
  }

  /// Back from the reader, the card is out of date unless it is rebuilt.
  ///
  /// Where he stopped is written by the reader on every arrival and turn, and
  /// that write deliberately notifies nobody: a page turn must not rebuild the
  /// app. The cost of that landed here - the card was built before he opened the
  /// reader and kept the place he was at then. He read on into At-Tawbah and the
  /// card still said «لقمان | صفحة ٤١٣» (his report, 1 January). The reader says
  /// when it closes; that is when this rebuilds - once, not per turn.
  void _onReaderClosed() {
    if (!mounted) return;
    // The reader says this from its own dispose, which runs while the tree is
    // locked for the route's finalisation; a setState there asserts. The next
    // frame is soon enough for a card he is about to look at.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _load() async {
    // Awaited here and nowhere else, and the caller is checked before any
    // state changes: nothing of this survives the screen.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        PrayerService.instance,
        Settings.instance,
      ]),
      builder: (context, _) {
        // Read inside the builder, not above it: the service ticks every second
        // and this screen listens to it, but a clock read once outside the
        // builder froze the page at the instant it was first built. He caught
        // it in the installed build - the status bar said 4:17 while the card
        // still called Maghrib, which had passed at 4:04, «the next prayer»
        // with 47 minutes left.
        final DateTime now = PrayerService.clock();
        final pr = PrayerService.instance;
        final next = pr.today.isEmpty ? null : pr.next();
        final current = pr.current();
        final remaining = pr.remaining();
        final latin = s.latinDigits;

        return SafeArea(
          bottom: false,
          child: ScrollConfiguration(
            // The web harness photographs this screen; the browser's own
            // scrollbar is not part of the app and was showing along the left
            // edge of every capture.
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: !kIsWeb),
            child: ListView(
            // The last row of cards used to end under the navigation bar: the
            // list had no foot, so «المسبحة» and «أذكار المساء» were cut by the
            // bar (owner, 29 December). The strip is 80 dp and the bar sits on
            // the screen's own bottom inset, so the foot clears both.
            padding: const EdgeInsets.only(
              // The date sat right under the status bar (owner, 29 December:
              // «التاريخ فوق أوي، محتاج ينزل شوية لتحت»). SafeArea already
              // clears the notch, so this is the one deliberate gap on top of
              // it - not a second safe area.
              top: IqraSpace.s5,
              left: IqraSpace.s6,
              right: IqraSpace.s6,
              bottom: 96 + IqraSpace.s4,
            ),
            children: <Widget>[
              const _UpdateLine(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // No greeting here. Muslims greet with السلام عليكم
                        // ورحمة الله وبركاته, which does not fit this header,
                        // and a shortened one is worse than none: the header
                        // starts with the date and the next prayer.
                        Builder(
                          builder: (BuildContext context) {
                            final HijriDate hd = HijriService.instance.dateOf(
                              now,
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                // No «محسوب»: the word is the app talking about
                                // its own arithmetic, and he read it as noise in
                                // a header that is only meant to say the day
                                // («يجب إزالة كلمة محسوب أيضًا، ليس لها معنى
                                // للمستخدم», 29 December). The distinction still
                                // lives on the date screen, where it can be read
                                // in full.
                                Padding(
                                  // The date line sits a little lower than it
                                  // did: three dp put it on the header's own
                                  // top edge, and the owner asked for it moved
                                  // down slightly (30 December).
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        key: titleKey,
                                        '${fmtHijriDate(hd, now, latin: latin)} | ${fmtGregorian(now, latin: latin)}',
                                        // One step up from the caption size,
                                        // not a jump: the owner asked for the
                                        // Hijri/Gregorian line a little larger
                                        // (30 December). Same family, same
                                        // weight, same order and separator.
                                        style: (t.bodySmall ?? const TextStyle()).copyWith(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  // The moon was decoration with no behaviour. It now does
                  // what it looks like: switches the app between light and
                  // dark, and remembers the choice.
                  Semantics(
                    button: true,
                    label: Theme.of(context).brightness == Brightness.dark
                        ? Tr.t('التبديل إلى المظهر الفاتح')
                        : Tr.t('التبديل إلى المظهر الداكن'),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        final Settings s = Settings.instance;
                        s.themeMode =
                            Theme.of(context).brightness == Brightness.dark
                            ? ThemeMode.light
                            : ThemeMode.dark;
                        hapticTick();
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Theme.of(context).brightness == Brightness.dark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          size: 22,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: IqraSpace.s4),
              if (_loading)
                const SizedBox(height: 150)
              else
                PrayerHero(
                  // «فجر الغد» stays: the card walks on its own - which
                  // prayer, and when - and the strip below carries the marks.
                  // The owner kept it as it is (29 December).
                  label: Tr.t(next?.tomorrow == true ? 'فجر الغد' : 'الصلاة القادمة'),
                  name: next == null ? '' : Tr.t(next.slot.ar),
                  timeText: next == null
                      ? ''
                      : fmtTimeZoned(next.at, latin: latin),
                  ringText: fmtRemaining(remaining, latin: latin),
                  progress: pr.progress(),
                  onTap: () => RootShellJump.toPrayer(context),
                  emptyMessage: next == null
                      ? (pr.error != null
                            ? Tr.t('تعذّر حساب المواقيت')
                            : Tr.t('لم يُحدَّد الموقع'))
                      : null,
                  onEmptyAction: () => RootShellJump.toPrayer(context),
                  // The five prayers live inside the card, under a hairline,
                  // instead of a separate strip below it (owner's pick of
                  // design 1, 30 December). The ring is untouched.
                  footer: pr.today.isEmpty
                      ? null
                      : PrayerTimesRow(
                          times: {
                            for (final e in pr.today.entries) e.key.key: e.value,
                          },
                          next: next?.slot.key ?? '',
                          nextAt: next?.at,
                          now: now,
                          latin: latin,
                        ),
                ),
              const SizedBox(height: IqraSpace.s3),
              const SizedBox(height: IqraSpace.s1),
              // The verse of the day sits under the times and above the
              // reading card: it is on the first screen without scrolling,
              // and it is the one part of the header that is content rather
              // than state.
              //
              // It is a section heading, not a caption: it was a faint label
              // and he could not read it. It now wears the same heading as
              // «متابعة القراءة» below it - the same size, the same ink and the
              // same short gold rule - so the two cards read as two sections of
              // one screen instead of a title and a note.
              // The header names the prayer the verse came with, the same
              // way its notification does: «آية صلاة المغرب». A fixed
              // «آية الصلاة» over a verse that changes five times a day was
              // the one thing on this screen that never moved.
              // The old app's own line over the verse: «آية اليوم — تتبدل مع
              // وقتك». Ours named the prayer the verse came with, which is a
              // fact about our implementation, not the app's own heading
              // (owner's frame of the shipped home, 29 December).
              SectionHeader(
                // The heading names the prayer the verse came with, ten
                // minutes after its adhan - «آية صلاة الفجر» (owner,
                // 30 December). It used to be the old app's own line.
                Tr.t('آية صلاة {slot}', <String, String>{
                  'slot': Tr.t(slotTitle(slotFor(now, pr.today))),
                }),
              ),
              HomeAyahSection(now: now),
              const SizedBox(height: IqraSpace.s3),
              // The header obeys the same rule as the button: it names
              // continuing only when there is something to continue.
              // One title, always the same word: the shipped screen names the
              // section «متابعة القراءة» whether or not there is a page to
              // continue, and it carries no second link beside it. The card
              // itself is the way in.
              SectionHeader(Tr.t('متابعة القراءة')),
              // Not a tap target: the card carries its own button, and a card
              // with a visible button is not itself pressable. Two ways to
              // leave one card, one of them invisible, is how a tap on the
              // title ended up somewhere the person did not ask for.
              IqraCard(
                child: Row(
                  children: <Widget>[
                    // Only when there is a page to go back to. The badge is
                    // the page he would resume at, so before he has read
                    // anything it says «١» and means nothing - noise on a card
                    // that already says «لم تبدأ بعد». The treatment below is
                    // for when it does appear.
                    if (s.lastSurah != null)
                      Container(
                      width: 44,
                      height: 58,
                      alignment: Alignment.center,
                      // A badge, not a blob. The accent tint made the square
                      // read as a smudge at a glance, with the numeral faint
                      // inside it; it now sits on the card's own surface with
                      // a hairline accent border and the digit in full ink,
                      // which is the treatment the Quran tab's page plate
                      // already used. Two page badges in one app must not
                      // disagree about what a page number looks like.
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: p.accent.withValues(alpha: 0.55),
                          width: 1,
                        ),
                      ),
                      // The interface face, not the mushaf face: in the Hafs
                      // face a digit draws as a rosette, so ٤٩٩ came out as
                      // three ornaments and the badge read as a mark instead
                      // of a page number. Same defect as the Quran tab card.
                      child: Text(
                        s.n(s.lastPage),
                        style: TextStyle(
                          fontSize: IqraType.h3.size,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: IqraSpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.lastSurah == null
                                ? Tr.t('ابدأ القراءة')
                                : _surahName(s.lastSurah!),
                            style: t.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          // The line states where things stand; the button
                          // names the action. They read as one sentence split
                          // in two, so they must agree: nothing begun reads
                          // «لم تبدأ بعد» beside «ابدأ», and only a saved
                          // position earns «متابعة».
                          Text(
                            s.lastSurah == null
                                ? Tr.t('لم تبدأ بعد')
                                : Tr.t('توقفت عند الآية {a} | صفحة {p}', {'a': s.n(s.lastAyah ?? 1), 'p': s.n(s.lastPage)}),
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    // The button names an action, so it does that action: it
                    // used to switch to the Quran tab, which meant a second tap
                    // to reach the page he stopped on.
                    FilledButton(
                      onPressed: () => openReader(
                          context,
                          page: s.lastSurah == null ? 1 : s.lastPage,
                          surah: s.lastSurah,
                          ayah: s.lastAyah,
                        ),
                      child: Text(Tr.t(s.lastSurah == null ? 'ابدأ' : 'متابعة')),
                    ),
                  ],
                ),
              ),
              // The recording leaves 12 dp between the reading card and the
              // two tiles under it; 8 read as the card sitting on them.
              const SizedBox(height: IqraSpace.s4),
              // Two cards side by side are one row, so they are one height:
              // the dhikr card carries a subtitle the tasbih card does not, and
              // the shorter one used to sit centred with its edges at different
              // heights. IntrinsicHeight measures the taller, stretch gives
              // both that height.
              IntrinsicHeight(
                child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: IqraCard(
                      onTap: () => RootShellJump.toAdhkar(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // The adhkar card wears the same mark as the tab it
                          // opens: the prayer beads. It was two quotation
                          // marks, and he circled them - «الاذكار اللوجو بتاعها
                          // غلط مفروض السبحه». The tab has drawn the beads since
                          // the day the dotted disc was rejected; the card was
                          // the only place still saying "quotation".
                          MisbahaIcon(size: 24, color: p.onAccentContainer),
                          const SizedBox(height: IqraSpace.s3),
                          Text(
                            now.hour >= 4 && now.hour < 16
                                ? Tr.t('أذكار الصباح')
                                : Tr.t('أذكار المساء'),
                            style: t.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(Tr.t('متابعة أذكار اليوم'), style: t.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: IqraCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TasbihPage(),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              MisbahaIcon(size: 24, color: p.prayerNext),
                              // Count first, target second, isolated LTR: in an
                              // RTL paragraph «٣٣ / ٠» printed backwards.
                              Text(
                                ltrRun(
                                  '${s.n(s.tasbihCount)} / ${s.n(s.tasbihTarget)}',
                                ),
                                style: tabular(t.titleLarge!),
                              ),
                            ],
                          ),
                          const SizedBox(height: IqraSpace.s3),
                          // The shipped card is a name and a count. The dhikr
                          // under it made a two-line card of a one-line idea,
                          // and the count already says «٠/٠» when there is no
                          // goal to reach.
                          Text(Tr.t('المسبحة'), style: t.titleLarge),
                        ],
                      ),
                    ),
                  ),
                ],
                ),
              ),
              SectionHeader(Tr.t('الختمة')),
              ListenableBuilder(
                listenable: Khatma.instance,
                builder: (context, _) {
                  final k = Khatma.instance;
                  final bool done = k.hasPlan && k.todayDone;
                  return IqraCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const KhatmaPage(),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(Icons.auto_stories_outlined, color: p.accent),
                            const SizedBox(width: IqraSpace.s4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  // The section header above owns the word
                                  // «الختمة». Printing it again inside the
                                  // card said the same thing twice two lines
                                  // apart; the card keeps the state and the
                                  // chevron.
                                  Text(
                                    !k.hasPlan
                                        ? Tr.t('لم تبدأ خطة بعد. ابدأ خطة')
                                        : Tr.t('{a} من {b} صفحة | بقي {d}', {'a': s.n(k.pagesRead), 'b': s.n(k.plan!.totalPages), 'd': dayCountPhrase(k.daysLeft, latin: s.latinDigits)}),
                                    style: IqraPair.line(context, p.inkSecondary),
                                  ),
                                ],
                              ),
                            ),
                            chevronForward(context, size: 20),
                          ],
                        ),
                        if (k.hasPlan) ...<Widget>[
                          const SizedBox(height: IqraSpace.s3),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      Tr.t(done ? 'تمّ ورد اليوم' : 'عليك اليوم'),
                                      style: t.bodySmall,
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: <Widget>[
                                        Text(
                                          s.n(k.todayRemaining),
                                          style: t.headlineMedium?.copyWith(
                                            color: done ? p.prayerNext : p.ink,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text('صفحة', style: t.bodySmall),
                                        const SizedBox(width: 8),
                                        Text(
                                          k.planDelta == 0
                                              ? Tr.t('على الخطة')
                                              : (k.planDelta > 0
                                                    ? Tr.t('متقدّم {n} على الخطة', {'n': s.n(k.planDelta)})
                                                    : Tr.t('متأخر {n} عن الخطة', {'n': s.n(-k.planDelta)})),
                                          style: t.bodySmall?.copyWith(
                                            color: p.inkTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              // Record the portion without opening the reader.
                              if (!done)
                                FilledButton.tonal(
                                  onPressed: () => Khatma.instance.markToday(),
                                  child: Text(Tr.t('تمّ')),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: k.progress,
                              minHeight: 5,
                              backgroundColor: p.surfaceSunken,
                              color: p.prayerNext,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: IqraSpace.s7),
            ],
            ),
          ),
        );
      },
    );
  }

  String _surahName(int n) {
    // A name in the interface follows the interface: the mushaf's own page is
    // the only place it stays Arabic (owner, 30 December).
    if (Tr.isEnglish) {
      final String en = surahNameEn(n);
      if (en.isNotEmpty) return en;
    }
    final names = _surahCache;
    // Empty, not a dash. The map is filled by loadSurahNames() before the app
    // runs, so a miss means the name has not arrived rather than that there is
    // no name - and a lone '—' printed above the status line reads as a stray
    // mark attached to nothing, which is how he described it.
    return names[n] ?? '';
  }
}

final Map<int, String> _surahCache = <int, String>{};

Future<void> loadSurahNames() async {
  final list = await Content.instance.surahs();
  for (final s in list) {
    _surahCache[s.number] = s.name;
  }
}

/// Small helper so cards can jump tabs without importing the shell in a cycle.
class RootShellJump {
  static void toPrayer(BuildContext context) => RootShell.tab.value = 1;
  static void toQuran(BuildContext context) => RootShell.tab.value = 2;
  static void toAdhkar(BuildContext context) => RootShell.tab.value = 3;
  static void toMore(BuildContext context) => RootShell.tab.value = 4;
}

/// A quiet line, not a dialog. The app works exactly as it did with this on
/// screen or off it: the only thing it adds is a way to get the newer file.
/// Nothing here blocks, retries or reports an error - the check itself is
/// silent about every failure it can have.
class _UpdateLine extends StatelessWidget {
  const _UpdateLine();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: UpdateCheck.instance,
      builder: (BuildContext context, _) {
        final UpdateCheck u = UpdateCheck.instance;
        if (!u.showing) return const SizedBox.shrink();
        // The notice wears the app's gold, not the accent (owner, 30 December
        // through the lead: the pink of the accent read as a warning, and the
        // notice has to look like the app carrying on, not a banner shouting).
        // Red stays for the one row that means something went wrong.
        final bool dark = Theme.of(context).brightness == Brightness.dark;
        final Color gold = IqraPageColors.gold(dark);
        final Color wash = dark
            ? IqraPageColors.goldContainerDark
            : IqraPageColors.goldContainerLight;
        return Padding(
          padding: const EdgeInsets.only(bottom: IqraSpace.s3),
          child: IqraCard(
            // The card the frame test measures: it is the notice, and the test
            // finds it by this key rather than by its words.
            key: const ValueKey<String>('updateCard'),
            // A notice, not another card: the accent tint and edge are what
            // make it read as news instead of as one more row of the page. He
            // could not see the old one - a 12 sp sentence in the same white
            // card as everything else, squeezed between two buttons (owner,
            // 30 December).
            color: wash,
            borderColor: gold.withValues(alpha: 0.45),
            padding: const EdgeInsets.all(IqraSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.system_update_alt,
                          size: 20, color: gold),
                    ),
                    const SizedBox(width: IqraSpace.s3),
                    Expanded(
                      child: Text(
                        Tr.t('صدرت نسخة جديدة من التطبيق'),
                        style: t.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: IqraSpace.s2),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        Tr.t('إصدار جديد متاح: {v}',
                            <String, String>{'v': u.available ?? ''}),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary),
                      ),
                    ),
                    const SizedBox(width: IqraSpace.s2),
                    // One action, and one word for "not now". «لاحقًا» takes
                    // the line off for this session, and it returns the next
                    // time the app is opened (owner, 30 December).
                    FilledButton(
                      onPressed: () => openLink(UpdateCheck.downloadUrl),
                      child: Text(Tr.t('تحميل')),
                    ),
                    TextButton(
                      onPressed: u.dismiss,
                      child: Text(Tr.t('لاحقًا')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
