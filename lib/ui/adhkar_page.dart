// Adhkar: the section cards, the dhikr cards, the tasbih.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/haptics.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/content.dart';
import 'widgets.dart';
import 'direction.dart';
import 'dart:async';
import 'dart:math' as math;

/// The book prints its own number at the head of each entry, in one of four
/// shapes the source mixes freely: `75-(1)`, `22- (1)`, `21-(()`, and an entry
/// with only a sub-number. The prefix is part of the stored string - there is
/// no separate field - so it is parsed for display, never stripped from the
/// database, and only at the very start: entry 21's takhrij contains a hadith
/// reference in parentheses that must not be read as an entry number.
final RegExp _entryPrefix = RegExp(
  r'^(?:([0-9]+)\s*-\s*)?(?:\(([0-9]+)\)\s*)?',
);

class AdhkarEntryNumber {
  const AdhkarEntryNumber(this.book, this.sub);
  final String? book;
  final String? sub;
  bool get isEmpty => book == null && sub == null;
}

AdhkarEntryNumber entryNumberOf(String text) {
  final RegExpMatch? m = _entryPrefix.firstMatch(text);
  if (m == null) return const AdhkarEntryNumber(null, null);
  return AdhkarEntryNumber(m.group(1), m.group(2));
}

/// The dhikr without its number prefix, digits rendered as the print sets them.
String dhikrBody(String text) =>
    arabicDigits(text.replaceFirst(_entryPrefix, ''));

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  /// One icon per category, and one colour rule: the two daily anchors
  /// (morning, evening) take the rubric colour; the acts that belong to the
  /// prayer take the brand ink; sleep and duas take the two support colours.
  static const _look = <String, (IconData, int)>{
    // The book's one morning/evening chapter, drawn as two cards since
    // 1 January 2027: the sun for the morning and the twilight for the
    // evening, the same two marks the one card used to share.
    'morning': (Icons.wb_sunny_outlined, 0),
    'evening': (Icons.wb_twilight, 0),
    'prayer': (Icons.mosque_outlined, 1), // drawn as MihrabIcon below
    'daily': (Icons.event_note_outlined, 2),
    'sleep': (Icons.bedtime_outlined, 3),
    'duas': (Icons.volunteer_activism_outlined, 4),
    // The four sections promoted on 1 January 2027. A slug missing here still
    // draws (the fallback below is a circle), so these are the card's face, not
    // a requirement of the data: the categories table is what decides whether a
    // section exists.
    'hardship': (Icons.favorite_border, 3),
    'travel': (Icons.flight_takeoff, 2),
    'food': (Icons.restaurant, 4),
    'home_mosque': (Icons.home_outlined, 1),
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<AdhkarCategory>>(
        future: Content.instance.adhkarCategories(),
        builder: (context, snap) {
          final cats = snap.data ?? const <AdhkarCategory>[];
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            children: <Widget>[
              // The tab's header is the same header every other tab carries:
              // the page's name in the display face, on the page's own ground,
              // with no card around it and no second line under it (owner, 31
              // December). It was a lavender band with a shadow and the single
              // word «اذكر» beneath it, which read as a mistake and matched no
              // other tab.
              Row(
                children: <Widget>[
                  Text(Tr.t('الأذكار'), style: t.displaySmall),
                ],
              ),
              const SizedBox(height: IqraSpace.s4),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(IqraSpace.s8),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (cats.isEmpty)
                EmptyState(
                  icon: Icons.blur_on_outlined,
                  title: Tr.t('بيانات الأذكار غير متاحة'),
                  message: Tr.t('لم تُثبَّت قاعدة الأذكار على هذا الجهاز.'),
                )
              else
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _CategoryCard(category: c),
                  ),
              SectionHeader(Tr.t('المسبحة')),
              IqraCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TasbihPage()),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(IqraRadius.rCard),
                      ),
                      child: MisbahaIcon(
                        size: 22,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: IqraSpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(Tr.t('المسبحة'), style: IqraPair.title(context)),
                          Text(
                            // The count and the target are one left-to-right
                            // run: without it the neutral slash flips them in
                            // an RTL paragraph and «٠ / ٣٣» reads as 33 of 0.
                            s.tasbihTarget == 0
                                ? Tr.t('{c} | بدون هدف | {d}', <String, String>{
                                    'c': s.n(s.tasbihCount),
                                    // The dhikr goes through the same
                                    // translation as the name over the counter:
                                    // in English the line used to carry the
                                    // Arabic dhikr, which read as a stray line
                                    // of Arabic under an English screen
                                    // (owner, 30 December).
                                    'd': Tr.t(s.tasbihDhikr),
                                  })
                                : '${ltrRun('${s.n(s.tasbihCount)} / ${s.n(s.tasbihTarget)}')} | ${Tr.t(s.tasbihDhikr)}',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    chevronForward(context, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: IqraSpace.s7),
            ],
          );
        },
      ),
    );
  }
}

class AdhkarCategoryPage extends StatelessWidget {
  const AdhkarCategoryPage({super.key, required this.category});
  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    if (category.slug == 'morning' || category.slug == 'evening') {
      return _HalfOfDayPage(category: category);
    }
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    return Scaffold(
      appBar: AppBar(title: Text(category.shownTitle)),
      body: FutureBuilder<List<AdhkarChapter>>(
        future: Content.instance.adhkarChapters(category.slug),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data ?? const <AdhkarChapter>[];
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.blur_on_outlined,
              title: Tr.t('لا أذكار في هذا القسم'),
              message: Tr.t('لم تُثبَّت بيانات هذا القسم.'),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => ListTile(
              title: Text(list[i].title, style: t.bodyLarge),
              subtitle: Text(
                Tr.t('{n} ذكر', <String, String>{'n': s.n(list[i].itemCount)}),
                style: t.bodySmall,
              ),
              trailing: chevronForward(context, size: 20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdhkarChapterPage(chapter: list[i]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One half of the book's morning/evening chapter, drawn as its own card.
///
/// The book prints one chapter for both times of day: 24 adhkar, three with a
/// morning wording only, one with an evening wording only, fourteen that print
/// both, and six the publisher leaves without a time word. The corpus records
/// that per entry, so each card is a filter over the same chapter rather than a
/// rewrite of it: no row is copied, no text is reworded, and an entry that is
/// shared is shown on both cards because it is shared in the book.
///
/// The owner asked on 1 January 2027 whether the two were separate; they were
/// one card with a two-way switch, and he asked for them apart. The corpus is
/// unchanged - one chapter, 24 rows - and `chapter_categories` joins chapter 27
/// to both slugs.
class _HalfOfDayPage extends StatefulWidget {
  const _HalfOfDayPage({required this.category});
  final AdhkarCategory category;
  @override
  State<_HalfOfDayPage> createState() => _HalfOfDayPageState();
}

class _HalfOfDayPageState extends State<_HalfOfDayPage> {
  AdhkarChapter? _chapter;
  bool _loading = true;

  DhikrOccasion get _half => adhkarHalfOf(widget.category.slug) ??
      DhikrOccasion.morning;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Content.instance.adhkarChapters(widget.category.slug);
    if (mounted) {
      setState(() {
        _chapter = list.isEmpty ? null : list.first;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.shownTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _chapter == null
          ? EmptyState(
              icon: Icons.blur_on_outlined,
              title: Tr.t('بيانات الأذكار غير متاحة'),
              message: Tr.t('لم يُعثر على فصل الصباح والمساء في البيانات المثبّتة.'),
            )
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s5,
                    IqraSpace.s3,
                    IqraSpace.s5,
                    IqraSpace.s2,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _half == DhikrOccasion.morning
                          ? Tr.t('ما يُقرأ في الصباح. والذكر المشترك بين الصباح والمساء يظهر فيهما.')
                          : Tr.t('ما يُقرأ في المساء. والذكر المشترك بين الصباح والمساء يظهر فيهما.'),
                      style: t.bodySmall?.copyWith(color: p.inkTertiary),
                    ),
                  ),
                ),
                const SizedBox(height: IqraSpace.s2),
                Expanded(
                  child: _DhikrList(
                    key: ValueKey<String>(widget.category.slug),
                    chapter: _chapter!,
                    occasion: _half,
                    halfLabel:
                        Tr.t(_half == DhikrOccasion.morning ? 'الصباح' : 'المساء'),
                    evening: _half == DhikrOccasion.evening,
                    totalInChapter: widget.category.itemCount,
                  ),
                ),
              ],
            ),
    );
  }
}

/// The half of the day a category stands for, or null for every other section.
///
/// The two halves are not separate chapters in the book, so the slug is what
/// carries the difference: both categories point at chapter 27 and the occasion
/// is what tells the list, the card's count and the progress which entries they
/// are.
DhikrOccasion? adhkarHalfOf(String slug) => switch (slug) {
      'morning' => DhikrOccasion.morning,
      'evening' => DhikrOccasion.evening,
      _ => null,
    };

class AdhkarChapterPage extends StatelessWidget {
  const AdhkarChapterPage({super.key, required this.chapter});
  final AdhkarChapter chapter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title)),
      body: _DhikrList(chapter: chapter, totalInChapter: chapter.itemCount),
    );
  }
}

/// The dhikr cards of one chapter, optionally one half of the day.
class _DhikrList extends StatefulWidget {
  const _DhikrList({
    super.key,
    required this.chapter,
    required this.totalInChapter,
    this.occasion,
    this.halfLabel,
    this.evening = false,
  });

  /// True for the evening half: its counts are its own.
  final bool evening;
  final AdhkarChapter chapter;
  final int totalInChapter;

  /// The half on screen, or null for the whole chapter.
  final DhikrOccasion? occasion;

  /// الصباح or المساء, for the line that states how many are shown.
  final String? halfLabel;
  @override
  State<_DhikrList> createState() => _DhikrListState();
}

class _DhikrListState extends State<_DhikrList> {
  List<Dhikr> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _DhikrList old) {
    super.didUpdateWidget(old);
    if (old.occasion != widget.occasion) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await Content.instance.adhkarOfChapter(
      widget.chapter.id,
      occasion: widget.occasion,
    );
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) {
      return EmptyState(
        icon: Icons.blur_on_outlined,
        title: Tr.t('لا أذكار هنا'),
        message: Tr.t('هذا الفصل فارغ في البيانات المثبّتة.'),
      );
    }
    final p = context.midad;
    final bool hasPreamble = widget.chapter.preamble.trim().isNotEmpty;
    final int lead = (hasPreamble ? 1 : 0) + (widget.occasion == null ? 0 : 1);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        IqraSpace.s5,
        IqraSpace.s5,
        IqraSpace.s5,
        IqraSpace.s5 + IqraSpace.s11,
      ),
      itemCount: _items.length + lead,
      itemBuilder: (context, i) {
        // The chapter's own opening line, printed before its first dhikr and
        // not counted as one by the corpus.
        if (hasPreamble && i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: IqraSpace.s4),
            child: Text(
              arabicDigits(widget.chapter.preamble),
              style: TextStyle(
                fontFamily: IqraFonts.mushaf,
                fontSize: IqraType.h3.size,
                height: 1.9,
                color: p.inkSecondary,
              ),
            ),
          );
        }
        if (widget.occasion != null && i == (hasPreamble ? 1 : 0)) {
          return Padding(
            padding: const EdgeInsets.only(bottom: IqraSpace.s3),
            child: _HalfSummary(
              items: _items,
              halfLabel: widget.halfLabel ?? '',
              evening: widget.evening,
            ),
          );
        }
        final d = _items[i - lead];
        return Padding(
          padding: const EdgeInsets.only(bottom: IqraSpace.s3),
          child: _DhikrCard(dhikr: d, half: widget.occasion),
        );
      },
    );
  }
}

class _EntryNumberLabel extends StatelessWidget {
  const _EntryNumberLabel({required this.number});
  final AdhkarEntryNumber number;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final Color color = context.midad.inkTertiary;
    final TextStyle base = (t.labelSmall ?? const TextStyle()).copyWith(
      color: color,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final String? book = number.book;
    final String? sub = number.sub;
    return Text.rich(
      TextSpan(
        style: base,
        children: <InlineSpan>[
          if (book != null) TextSpan(text: '${arabicDigits(book)}-'),
          if (sub != null)
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              // Raised about 0.08 em and set at half opacity; the tint carries
              // it more than the raise, and the size is not reduced.
              child: Transform.translate(
                offset: const Offset(0, -1.4),
                child: Opacity(
                  opacity: 0.5,
                  child: Text('(${arabicDigits(sub)})', style: base),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// What the half on screen holds: how many adhkar it shows, and how many of
/// them are complete. Both counts are taken from the filtered list, so they
/// follow the selector instead of the chapter's own total.
class _HalfSummary extends StatelessWidget {
  const _HalfSummary({
    required this.items,
    required this.halfLabel,
    this.evening = false,
  });
  final List<Dhikr> items;
  final String halfLabel;

  /// True on the evening side, whose counts are its own.
  final bool evening;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        var done = 0;
        for (final Dhikr d in items) {
          // Every entry counts, the same rule the card and the category bar
          // use: an entry whose count the source does not print has a target
          // of one (dhikrTarget), so one tap completes it. Leaving those out
          // of the track made the half's bar measure a smaller collection
          // than the card's bar on the screen behind it.
          if (dhikrComplete(
              d, s.adhkarProgressFor(evening: evening)[d.id] ?? 0)) {
            done++;
          }
        }
        final double progress = items.isEmpty
            ? 0
            : (done / items.length).clamp(0.0, 1.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              // "٢٣ من ٢٤" reads as completion; this is only the size of the
              // half on screen. The chapter's own total stays on the card.
              Tr.t('{n} ذكرًا في {half}', <String, String>{
                    'n': s.n(items.length),
                    'half': halfLabel,
                  }) +
                  (done == 0
                      ? ''
                      : Tr.t(' | اكتمل {n}', <String, String>{'n': s.n(done)})),
              style: t.bodySmall?.copyWith(color: p.inkTertiary),
            ),
            if (done > 0) ...<Widget>[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 3,
                  backgroundColor: p.surfaceSunken,
                  valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The time label on a card: one half, or both when the entry is read twice.
String occasionLabel(Set<DhikrOccasion> occasions) {
  final bool morning = occasions.contains(DhikrOccasion.morning);
  final bool evening = occasions.contains(DhikrOccasion.evening);
  if (morning && evening) return Tr.t('الصباح والمساء');
  return Tr.t(morning ? 'الصباح' : 'المساء');
}

/// The author's own wording for the other half of the day, set apart from the
/// dhikr body because it is his note and not the dhikr. The words are his; the
/// app only puts them where the reader is reading.
class _AuthorVariant extends StatelessWidget {
  const _AuthorVariant({required this.lines});
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    // The rule runs the height of the wording beside it, which needs an
    // intrinsic height because the card is a column in a scrolling list.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            width: 2,
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < lines.length; i++)
                  Padding(
                    padding: EdgeInsets.only(top: i == IqraSpace.s0 ? IqraSpace.s0 : IqraSpace.s2h),
                    child: Text(
                      lines[i],
                      style: TextStyle(
                        fontFamily: IqraFonts.mushaf,
                        fontSize: IqraType.subtitle.size,
                        height: 1.9,
                        color: p.inkSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DhikrCard extends StatefulWidget {
  const _DhikrCard({required this.dhikr, this.half});
  final Dhikr dhikr;

  /// The half on screen, when the chapter is shown one half at a time.
  final DhikrOccasion? half;
  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final d = widget.dhikr;
    // On the evening side, an entry whose evening wording the author printed
    // inside his note gets that wording above the body, in his words and
    // introduced by his own phrase. The note itself is untouched below.
    final List<String> evening = widget.half == DhikrOccasion.evening
        ? eveningVariantsOf(d.reference)
        : const <String>[];
    final bool eveningSide = widget.half == DhikrOccasion.evening;
    final count = s.adhkarProgressFor(evening: eveningSide)[d.id] ?? 0;
    final repeat = d.repeatCount;
    final done = dhikrComplete(d, count);
    return IqraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (widget.dhikr.occasionStated)
            Padding(
              padding: const EdgeInsets.only(bottom: IqraSpace.s3),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  occasionLabel(widget.dhikr.occasions),
                  style: t.labelSmall?.copyWith(color: p.inkTertiary),
                ),
              ),
            ),
          if (!entryNumberOf(d.text).isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: IqraSpace.s2h),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                // The book's own number, lifted out of the line so it cannot be
                // read as part of the ayah, and set the way the print sets it:
                // the sub-number raised and lighter, at the same size.
                child: _EntryNumberLabel(number: entryNumberOf(d.text)),
              ),
            ),
          if (evening.isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: IqraSpace.s4),
              child: _AuthorVariant(lines: evening),
            ),
          ],
          Text(
            dhikrBody(d.text),
            style: TextStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: 21,
              height: 2.0,
              color: p.ink,
            ),
          ),
          if (d.reference != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(arabicDigits(d.reference!), style: t.bodySmall),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              if (repeat != null && repeat > 1)
                Container(
                  margin: const EdgeInsetsDirectional.only(end: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: IqraSpace.s3,
                    vertical: IqraSpace.s1,
                  ),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(IqraRadius.rXs),
                  ),
                  child: Text(
                    '×${s.n(repeat)}',
                    style: t.labelMedium?.copyWith(
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: () async {
                  // The vibrator, not the view's haptic: the framework route
                  // follows the system's touch-vibration setting and a phone
                  // with it off feels nothing at all, which is what other
                  // phones reported on 1 January while this one worked.
                  await hapticTick();
                  await s.setDhikrCount(d.id, count + 1,
                      evening: eveningSide);
                  if (mounted) setState(() {});
                },
                style: FilledButton.styleFrom(
                  backgroundColor: done ? p.success : null,
                ),
                // A lone ٠ reads as a dot, not a count: before the first tap
                // the button says what to do instead of showing a zero.
                child: Text(
                  count == 0
                      ? Tr.t('اذكر')
                      : repeat == null
                      ? s.n(count)
                      // Latin run: a bare "٣ / ٥" in an RTL paragraph puts
                      // the two numbers in the wrong order, which is the
                      // "٣٣ / ٠" he reported.
                      : ltrRun('${s.n(count)} / ${s.n(repeat)}'),
                ),
              ),
              const Spacer(),
              if (count > 0)
                TextButton(
                  onPressed: () async {
                    await s.setDhikrCount(d.id, 0, evening: eveningSide);
                    if (mounted) setState(() {});
                  },
                  child: Text(Tr.t('إعادة')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The dhikr, set so every character in it can be drawn properly.
///
/// The Hafs face is the right face for the words, but it draws the Arabic comma
/// as its own ornate mark - at display size that reads as a dark disc in a
/// dashed ring in the middle of the line, which he saw at once on the tasbih.
/// The font does carry the codepoint, so a fallback family never gets a chance
/// to help: the punctuation has to be set in the interface face explicitly.
/// Runs of scripture are one span, runs of punctuation another.
InlineSpan dhikrSpan(String text, TextStyle base, {required TextStyle punctuationStyle}) {
  const String punctuation = '،؛؟,.!?';
  final List<InlineSpan> out = <InlineSpan>[];
  final StringBuffer run = StringBuffer();
  bool inPunctuation = false;
  void flush() {
    if (run.isEmpty) return;
    out.add(TextSpan(text: run.toString(), style: inPunctuation ? punctuationStyle : base));
    run.clear();
  }
  for (final String ch in text.split('')) {
    final bool p = punctuation.contains(ch);
    if (p != inPunctuation) {
      flush();
      inPunctuation = p;
    }
    run.write(ch);
  }
  flush();
  return TextSpan(children: out, style: base);
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});
  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  @override
  void initState() {
    super.initState();
    _readHaptics();
  }

  /// The presets: the name on the chip, and the words the counter counts.
  ///
  /// For most of them the two are the same. The salawat is named in the list and
  /// counted in full: a man tapping for the Prophet does not type the prayer
  /// with his own hand every time he opens the counter.
  static const List<List<String>> _presets = <List<String>>[
    <String>['سبحان الله', 'سبحان الله'],
    <String>['الحمد لله', 'الحمد لله'],
    <String>['الله أكبر', 'الله أكبر'],
    <String>['لا إله إلا الله', 'لا إله إلا الله'],
    <String>['أستغفر الله', 'أستغفر الله'],
    <String>['الصلاة على النبي', 'اللهم صل على محمد وعلى آل محمد'],
  ];

  /// Whether [dhikr] is one of the presets, by the words counted.
  static bool _isPreset(String dhikr) =>
      _presets.any((List<String> p) => p[1] == dhikr);

  /// The goal a dhikr is given when it is chosen and the counter has none.
  ///
  /// The owner, 30 December: «لما بختار ذكر أو ذكر آخر بكتبه بإيدي، مبيتسجلش،
  /// بيديني بدون هدف برضه». Choosing what to count is choosing a tasbih, and a
  /// tasbih is counted to a number: the choice was written to the store, but
  /// the goal was carried over as it was - zero - so the counter went on saying
  /// «بدون هدف» and the choice read as not saved at all. Thirty-three is the
  /// number the counter's own first goal chip carries, so the two agree.
  static const int _defaultTarget = 33;

  /// Records [dhikr] as what the counter counts, and gives it a goal when the
  /// counter has none. A goal that is already set is never overwritten: a man
  /// who chose 99 and then changed his words keeps his 99.
  Future<void> _chooseDhikr(String dhikr) {
    final Settings s = Settings.instance;
    final int target = s.tasbihTarget == 0 ? _defaultTarget : s.tasbihTarget;
    return s.setTasbih(dhikr, s.tasbihCount, target);
  }
  /// The tap pulse. Its own notifier, so a tap animates the counter and
  /// rebuilds nothing else.
  final ValueNotifier<double> _scale = ValueNotifier<double>(1);

  /// Whether the device would feel a tick right now - a silent ringer is the
  /// one thing that silences the vibrator, and the app says so rather than
  /// letting a man conclude the counter is broken.
  bool _hapticsBlocked = false;
  /// False only when the platform says the device has no vibrator at all. A
  /// counter set to «اهتزاز» on such a phone would otherwise do nothing and say
  /// nothing, which is the exact absurdity he named.
  bool _hasVibrator = true;

  Future<void> _readHaptics() async {
    final ({bool has, bool silent}) state = await hapticsState();
    final bool blocked = await hapticsBlocked();
    if (mounted && (blocked != _hapticsBlocked || state.has != _hasVibrator)) {
      setState(() {
        _hapticsBlocked = blocked;
        _hasVibrator = state.has;
      });
    }
  }

  /// His own dhikr, in a free field. Saved through the same store as a preset,
  /// so it survives a restart; the count, the goal and the haptics are carried
  /// across untouched, because only the text changes.
  Future<void> _editDhikr() async {
    final Settings s = Settings.instance;
    final TextEditingController c = TextEditingController(text: s.tasbihDhikr);
    final String? text = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(Tr.t('الذكر')),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 2,
          maxLines: null,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          decoration: InputDecoration(hintText: Tr.t('اكتب ذكرك')),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(Tr.t('إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(c.text.trim()),
            child: Text(Tr.t('حفظ')),
          ),
        ],
      ),
    );
    // The dialog is still animating out when showDialog returns, and it keeps
    // rebuilding with this controller until it is gone: disposing here threw
    // "a TextEditingController was used after being disposed" and tore the
    // overlay down. It is released once the route is off screen.
    Future<void>.delayed(const Duration(milliseconds: 400), c.dispose);
    if (!mounted || text == null || text.isEmpty) return;
    await _chooseDhikr(text);
    // The screen names the dhikr it is counting, and the store is not a
    // listenable this screen rebuilds on: without this the counter kept
    // showing the old dhikr until the page was left and reopened.
    if (mounted) setState(() {});
  }

  Future<void> _tap() async {
    final s = Settings.instance;
    // The count moves before anything is awaited, so a fast second tap cannot
    // read the number from before the first one.
    s.bumpTasbih();
    _scale.value = 1.06;
    if (s.tasbihHaptic) await hapticTick();
    // A short await, not a timer that outlives the screen: it ends here, and
    // the state change is behind a mounted guard.
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (mounted) _scale.value = 1;
  }

  /// The dhikr and the target used to sit under the counter, where they read
  /// as part of the count and made the screen a control panel. They live in a
  /// sheet now: the screen is the counter, and one row says what it is set to.
  Future<void> _showPicker(BuildContext context) async {
    final s = Settings.instance;
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext ctx) => AnimatedBuilder(
        animation: s,
        builder: (BuildContext ctx, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                IqraSpace.s5, IqraSpace.s0, IqraSpace.s5, IqraSpace.s5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(Tr.t('الذكر'), style: t.labelMedium?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 8),
                Wrap(
                  key: const ValueKey<String>('tasbih-dhikr-choices'),
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    // No dhikr at all, mirroring «بدون هدف» in the target row:
                    // a man may want the counter and nothing to count.
                    IqraPill(
                      label: Tr.t('بدون ذكر'),
                      selected: s.tasbihDhikr.isEmpty,
                      onTap: () => s.setTasbih('', s.tasbihCount, s.tasbihTarget),
                    ),
                    // The presets are suggestions, not the list. His dhikr is
                    // his own, the way his dua is his own - «الذكر بقا انت
                    // عامله اجباري علي الاذكار» - so a dhikr that is not one of
                    // these still shows as the selected chip, and the last chip
                    // opens a free field.
                    // A dhikr of his own that is not one of the presets still
                    // shows as the selected chip. Only when there is one: with
                    // nothing set this drew a selected pill with an empty label,
                    // which is the blank blue box he found under «بدون ذكر».
                    if (s.tasbihDhikr.isNotEmpty &&
                        !_isPreset(s.tasbihDhikr))
                      IqraPill(
                        label: s.tasbihDhikr,
                        selected: true,
                        onTap: _editDhikr,
                      ),
                    for (final List<String> preset in _presets)
                      IqraPill(
                        // The chip's name follows the interface language; the
                        // words it counts (preset[1]) stay Arabic, because
                        // that is the dhikr itself.
                        label: Tr.t(preset[0]),
                        selected: s.tasbihDhikr == preset[1],
                        onTap: () => _chooseDhikr(preset[1]),
                      ),
                    IqraPill(
                      label: Tr.t('ذكر آخر…'),
                      selected: false,
                      onTap: _editDhikr,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // The three shapes he asked for on 26 December. They add to
                // the counter, not replace it: the first one is the disc the
                // app already opens with.
                Text(Tr.t('الشكل'), style: t.labelMedium?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    for (final (int i, String name) in <String>[
                      'دائرة',
                      'بارزة',
                      'خرزات',
                    ].indexed) ...<Widget>[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: IqraPill(
                          stretch: true,
                          label: Tr.t(name),
                          selected: s.tasbihShape == i,
                          onTap: () => s.tasbihShape = i,
                        ),
                      ),
                    ],
                  ],
                ),                const SizedBox(height: 18),
                Text(Tr.t('الهدف'), style: t.labelMedium?.copyWith(color: p.inkTertiary)),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: IqraPill(stretch: true,
                        label: Tr.t('بدون هدف'),
                        selected: s.tasbihTarget == 0,
                        onTap: () => s.setTasbih(s.tasbihDhikr, s.tasbihCount, 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: IqraPill(stretch: true,
                        label: s.n(33),
                        selected: s.tasbihTarget == 33,
                        onTap: () => s.setTasbih(s.tasbihDhikr, s.tasbihCount, 33),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: IqraPill(stretch: true,
                        label: s.n(99),
                        selected: s.tasbihTarget == 99,
                        onTap: () => s.setTasbih(s.tasbihDhikr, s.tasbihCount, 99),
                      ),
                    ),
                  ],
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // A count tapped and then left behind is written before the screen goes,
    // not left to a timer that the closing screen would outlive.
    unawaited(Settings.instance.flushTasbih());
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      // Same rule as the reader: the counter stays where it is and the dialog
      // rises over the keyboard. Resizing the body moved the counter up the
      // screen and back for every dhikr he typed (owner, 30 December).
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MisbahaIcon(size: 22, color: p.prayerNext),
            const SizedBox(width: 8),
            Text(Tr.t('المسبحة')),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: Tr.t('إعادة الضبط'),
            // One tap, no question. The count is a tasbih, not a document:
            // asking «إعادة الضبط؟» before zeroing it made the person confirm
            // what they had already decided to do.
            onPressed: () async {
              await s.setTasbih(s.tasbihDhikr, 0, s.tasbihTarget);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AnimatedBuilder(
        // The counter's own tick, not the whole store: a change to any other
        // setting no longer rebuilds this screen, and a tap no longer rebuilds
        // it twice.
        animation: s.tasbihTick,
        builder: (context, _) {
          final progress = s.tasbihTarget == 0
              ? 0.0
              : (s.tasbihCount % s.tasbihTarget) / s.tasbihTarget;
          final reached = s.tasbihTarget > 0 && s.tasbihCount >= s.tasbihTarget;
          // The page scrolls when the card is open. The card carries the dhikr
          // chips and the goal row, and on a 844 dp screen its expanded height
          // put the last chip at 1232 dp - off the screen and unreachable,
          // which the frame harness caught when it tried to tap it. The Column
          // keeps its Spacers (they centre the counter when there is room) and
          // collapses to nothing when the content needs the space instead.
          return SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints cons) =>
                  SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: cons.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                // What is being counted, in the scripture face: the words are
                // the reason the screen exists, the number is the tally.
                //
                // It was described here and not drawn: the line had been taken
                // out of the column and only its comment was left, so a chosen
                // dhikr was saved and never seen. The owner, 30 December, with
                // two screenshots: «اسم الذكر مش موجود خالص» and «كان المفروض إن
                // هو يظهر فوق خالص باسم كبير كده».
                //
                // No dhikr means no line at all: he does not always want one,
                // and an empty box where the words were would read as a value
                // that failed to load. The circle stays where it is.
                if (s.tasbihDhikr.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                        left: IqraSpace.s6, right: IqraSpace.s6,
                        bottom: IqraSpace.s5),
                    child: Text(
                      // The presets have English names and answer in English;
                      // his own words have no entry and are shown exactly as he
                      // wrote them.
                      Tr.t(s.tasbihDhikr),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      // The scripture face draws Arabic only: the English
                      // names came out as nothing at all, a blank line where
                      // the dhikr should be. Arabic keeps the mushaf face, the
                      // English names wear the interface face.
                      style: TextStyle(
                        fontFamily: RegExp(r'[\u0600-\u06FF]')
                                .hasMatch(Tr.t(s.tasbihDhikr))
                            ? IqraFonts.mushaf
                            : IqraFonts.ui,
                        fontSize: 27,
                        height: 1.45,
                        color: p.ink,
                      ),
                    ),
                  ),
                GestureDetector(
                  onTap: _tap,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _scale,
                    builder: (BuildContext context, double pulse, Widget? child) =>
                        AnimatedScale(
                    scale: pulse,
                    duration: const Duration(milliseconds: 90),
                    child: SizedBox(
                      width: 236,
                      height: 236,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox(
                            width: 236,
                            height: 236,
                            child: s.tasbihTarget == 0
                                ? DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: p.hairline, width: 2),
                                    ),
                                  )
                                : CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 7,
                                    backgroundColor:
                                        Theme.of(context).colorScheme.primaryContainer,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      reached ? p.success : p.prayerNext,
                                    ),
                                  ),
                          ),
                          // The beads sit outside the disc, under it in the
                          // stack, so the count stays the loudest thing on the
                          // screen in all three shapes.
                          if (s.tasbihShape == 2)
                            SizedBox(
                              width: 236,
                              height: 236,
                              child: CustomPaint(
                                painter: _BeadRing(
                                  count: s.tasbihCount,
                                  target: s.tasbihTarget,
                                  // Same rule as the disc: the beads are the
                                  // theme's primary, so the night theme's
                                  // lavender shows them.
                                  ink: Theme.of(context).colorScheme.primary,
                                  empty: p.hairline,
                                  reached: reached ? p.success : p.prayerNext,
                                ),
                              ),
                            ),
                          Container(
                            width: 202,
                            height: 202,
                            decoration: BoxDecoration(
                              // The frame's disc is its own navy, a shade
                              // deeper than the hero card's.
                              // The theme's own primary, not a fixed navy:
                              // in the night theme that is the lavender the
                              // buttons wear, and a fixed #2B3276 left the
                              // disc and the beads near-black on a near-black
                              // screen with the count dark on top of them
                              // (owner, 30 December, from two screenshots).
                              color: Theme.of(context).colorScheme.primary,
                              shape: BoxShape.circle,
                              // Shape 1 is the same disc with a light on it:
                              // a gradient down the face and a shadow under
                              // the rim, which is the whole of "3D" here - no
                              // image, no second asset, nothing to go stale.
                              gradient: s.tasbihShape == 1
                                  ? LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        Color.lerp(p.prayerNext, Colors.white, 0.28)!,
                                        p.prayerNext,
                                        Color.lerp(p.prayerNext, Colors.black, 0.18)!,
                                      ],
                                      stops: const <double>[0.0, 0.55, 1.0],
                                    )
                                  : null,
                              boxShadow: s.tasbihShape == 1
                                  ? <BoxShadow>[
                                      BoxShadow(
                                        color: p.prayerNext.withValues(alpha: 0.45),
                                        blurRadius: 28,
                                        offset: const Offset(0, 14),
                                      ),
                                      BoxShadow(
                                        color: Colors.white.withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, -5),
                                        spreadRadius: -4,
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            // A lone ٠ is a dot in Arabic: before the first
                            // tap the circle says what to do instead of showing
                            // a speck that reads as a rendering fault.
                            // The count is shown at zero too: the screen and
                            // the stored number must agree, and a reset that
                            // left the circle saying «اضغط للعد» looked like a
                            // reset that had not happened.
                            child: s.tasbihCount == 0
                                ? Text(
                                    Tr.t('اضغط للعدّ'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: IqraFonts.ui,
                                      fontSize: IqraType.subtitle.size,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimary
                                          .withOpacity(0.85),
                                    ),
                                  )
                                : Text(
                                    s.n(s.tasbihCount),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: IqraFonts.ui,
                                      fontSize: 76,
                                      height: 1.05,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                      color:
                                          Theme.of(context).colorScheme.onPrimary,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                ),
                const SizedBox(height: IqraSpace.s4),
                // No dhikr name over the circle: the shipped screen names it
                // only in the picker, and a line of scripture above the count
                // pushed the counter off centre on a short screen.
                Text(
                  s.tasbihTarget == 0
                      ? Tr.t('بدون هدف. العدّ مستمر')
                      : reached
                          ? Tr.t('بلغت {n}. تابع أو أعد الضبط', <String, String>{'n': s.n(s.tasbihTarget)})
                          : Tr.t('الهدف {n}', <String, String>{'n': s.n(s.tasbihTarget)}),
                  style: t.bodySmall,
                ),
                const Spacer(flex: 3),
                // What is set, in one row, with the way to change it. The
                // selectors themselves are one tap away, not under the counter.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s5),
                  // One card for what the counter counts and how a tap
                  // answers. The «عند العد» caption that used to sit above its
                  // own strip is gone: a heading that names two chips needs no
                  // heading, and the strip cost the counter height it needs.
                  child: IqraCard(
                    onTap: () => _showPicker(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(Icons.tune, size: 20, color: p.inkSecondary),
                            const SizedBox(width: IqraSpace.s3),
                            Expanded(
                              child: Text(Tr.t('الذكر والهدف'), style: t.bodyLarge),
                            ),
                            Text(
                              s.tasbihTarget == 0
                                  ? Tr.t('بدون هدف')
                                  : '${s.n(s.tasbihTarget)}',
                              style: t.bodySmall?.copyWith(color: p.inkSecondary),
                            ),
                            chevronForward(context, size: 18),
                          ],
                        ),
                        const SizedBox(height: IqraSpace.s3),
                        // A segmented control: the pair fills the card's own
                        // width, so it lines up with the header above it and
                        // with the target line, instead of floating mid-row.
                        // Both halves are given equal width by Expanded, which
                        // is also what lets a stretched pill centre its label.
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: IqraPill(stretch: true,
                                // «اهتزاز», the word the prayer rows use: the
                                // same function carried two names in one build,
                                // and «هزاز» was the wrong word for it.
                                label: Tr.t('اهتزاز'),
                                selected: s.tasbihHaptic,
                                onTap: () => s.tasbihHaptic = true,
                              ),
                            ),
                            const SizedBox(width: IqraSpace.s3),
                            Expanded(
                              child: IqraPill(stretch: true,
                                label: Tr.t('صامت'),
                                selected: !s.tasbihHaptic,
                                onTap: () => s.tasbihHaptic = false,
                              ),
                            ),
                          ],
                        ),
                        // Choosing «اهتزاز» and feeling nothing is the absurd
                        // case he named, so the counter says which of the three
                        // reasons it is instead of staying quiet: a phone with
                        // no vibrator at all, a phone whose system is silencing
                        // it, or our own call refused.
                        if (s.tasbihHaptic && !_hasVibrator) ...<Widget>[
                          const SizedBox(height: IqraSpace.s2),
                          Text(
                            Tr.t('هذا الجهاز لا يهتز، فلن تشعر بالعدّ'),
                            textAlign: TextAlign.center,
                            style: t.labelSmall?.copyWith(color: p.warning),
                          ),
                        ] else if (s.tasbihHaptic && _hapticsBlocked) ...<Widget>[
                          const SizedBox(height: IqraSpace.s2),
                          Text(
                            Tr.t('الاهتزاز مغلق من إعدادات النظام'),
                            textAlign: TextAlign.center,
                            style: t.labelSmall?.copyWith(color: p.warning),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: IqraSpace.s6),
              ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});
  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final look = AdhkarPage._look[category.slug] ?? (Icons.circle_outlined, 1);
    late final Color well;
    late final Color ink;
    switch (look.$2) {
      case 0:
        well = p.accentContainer;
        ink = p.onAccentContainer;
      case 2:
        well = p.surfaceSunken;
        ink = p.nile;
      case 3:
        well = p.surfaceSunken;
        ink = p.inkSecondary;
      case 4:
        well = p.successContainer;
        ink = p.success;
      default:
        well = Theme.of(context).colorScheme.primaryContainer;
        ink = Theme.of(context).colorScheme.onPrimaryContainer;
    }
    return FutureBuilder<List<(int, int?)>>(
      future: Content.instance.adhkarForCategory(category.slug,
          occasion: adhkarHalfOf(category.slug)),
      builder: (context, snap) {
        final items = snap.data;
        var done = 0;
        if (items != null) {
          for (final it in items) {
            final count = s.adhkarProgress[it.$1] ?? 0;
            // Same rule as the card and the half summary: an entry with no
            // printed count has a target of one.
            if (count >= (it.$2 ?? 1)) done++;
          }
        }
        final double progress = category.itemCount == 0
            ? 0
            : (done / category.itemCount).clamp(0.0, 1.0);
        return IqraCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AdhkarCategoryPage(category: category),
            ),
          ),
          // The frame's rows are 47dp: a 32dp well and 8dp of air. At the
          // card's default inset they stood 77dp tall and the list read as
          // six separate blocks instead of one list.
          padding: const EdgeInsets.symmetric(
            horizontal: IqraSpace.s4,
            vertical: 21,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 41,
                    height: 41,
                    decoration: BoxDecoration(
                      color: well,
                      borderRadius: BorderRadius.circular(IqraRadius.rCard),
                    ),
                    child: category.slug == 'prayer'
                        ? MihrabIcon(size: 22, color: ink)
                        : Icon(look.$1, size: 22, color: ink),
                  ),
                  const SizedBox(width: IqraSpace.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // The frame's card is a 16 title over an 11 line: the
                        // pair rule that used to make these equal was
                        // withdrawn on 29 December, and the recording is the
                        // reference now.
                        Text(category.shownTitle,
                            style: t.titleMedium?.copyWith(
                                fontSize: 18.75, height: 1.2)),
                        const SizedBox(height: 2),
                        Text(
                          items == null
                              ? '…'
                              : Tr.t('{n} ذكرًا | {state}', <String, String>{
            'n': s.n(category.itemCount),
            'state': done == 0
                ? Tr.t('لم يبدأ')
                : Tr.t('{n} مكتمل', <String, String>{'n': s.n(done)}),
          }),
                          style: t.labelSmall?.copyWith(
                              fontSize: 12,
                              color: context.midad.inkTertiary),
                        ),
                      ],
                    ),
                  ),
                  chevronForward(context, size: 20),
                ],
              ),
              // A track with nothing in it read as a skeleton loader or a
              // divider, so it only appears once there is something to show.
              // Before that the card says "لم يبدأ" in words.
              if (done > 0) ...<Widget>[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: p.surfaceSunken,
                    valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The ring of beads around the counter, for the bead shape. One lap is the
/// goal when there is one, thirty-three otherwise: a lap is a lap, and a bead
/// that never fills is a bead nobody can read.
class _BeadRing extends CustomPainter {
  const _BeadRing({
    required this.count,
    required this.target,
    required this.ink,
    required this.empty,
    required this.reached,
  });
  final int count;
  final int target;
  final Color ink;
  final Color empty;
  final Color reached;

  @override
  void paint(Canvas canvas, Size size) {
    final int lap = target > 0 ? target : 33;
    final int filled = count % lap == 0 && count > 0 ? lap : count % lap;
    const int beads = 33;
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = size.width / 2 - 7;
    final Paint paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < beads; i++) {
      // From the top, clockwise, so the first bead is where a thumb starts.
      final double a = -math.pi / 2 + (2 * math.pi * i / beads);
      final Offset o = c + Offset(math.cos(a) * r, math.sin(a) * r);
      final bool on = i < (filled * beads / lap).round();
      paint.color = on ? (count >= lap && target > 0 ? reached : ink) : empty;
      canvas.drawCircle(o, on ? 6.5 : 5.5, paint);
    }
  }

  @override
  bool shouldRepaint(_BeadRing old) =>
      old.count != count || old.target != target || old.ink != ink;
}
