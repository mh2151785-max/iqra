// The ayah banner on home: one verse, read from the mushaf by reference.
//
// The card has a fixed height, set once here and held for every verse in the
// set by test/home_ayah_fit_test.dart. A verse that cannot fit at the default
// size is not in the set - the type is never shrunk for one verse, because a
// smaller verse beside a larger one tells a reader the words differ in weight.
import 'package:flutter/material.dart';
import '../core/surah_names_en.dart';
import '../core/strings.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../data/content.dart';
import '../data/daily_message.dart';
import '../data/home_ayah.dart';
import '../data/prayer.dart';
import 'quran_page.dart' show openReader;
import 'widgets.dart';

/// The banner's height, in logical pixels, in every state: loading, ready, and
/// for every verse in the set. Held by test/home_ayah_fit_test.dart.
///
/// It is a floor, not a cap: the set is chosen so every verse in it fits at this
/// height, so the screen does not move as the day's verse changes, and a verse
/// longer than that still shows whole rather than being cut off mid-line.
const double kHomeAyahHeight = 160;

class HomeAyahCard extends StatelessWidget {
  const HomeAyahCard({
    super.key,
    required this.text,
    required this.surahName,
    required this.ayahNumber,
    this.onTap,
    this.caption,
  });

  final String text;
  final String surahName;
  final int ayahNumber;
  final VoidCallback? onTap;

  /// What this window of the day is for - «رسالة الفجر», «وقفة النهار» - so the
  /// card reads as today's message rather than a verse that happens to be
  /// there.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    // Scripture is set in the mushaf face and is the one thing on this screen
    // that does not shrink for a smaller phone: the set is chosen so every
    // verse fits at 1.0, and the card holds that scale so the fixed height it
    // was measured at is the height a reader gets.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kHomeAyahHeight),
        // The card is as tall as the verse needs and never shorter than the
        // banner, and inside it the verse stays where it always was: centred in
        // the room above the caption, with the reference on the card's own
        // bottom edge. IntrinsicHeight is what lets the column flex to that
        // height without the unbounded height a bare Expanded would need.
        child: IntrinsicHeight(
          child: IqraCard(
          onTap: onTap,
          padding: const EdgeInsets.fromLTRB(
              IqraSpace.s5, IqraSpace.s4, IqraSpace.s5, IqraSpace.s3),
          child: Column(
            children: <Widget>[
              Expanded(
                child: Center(
                  child: Text(
                    plainForCard(text),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    // The frame's verse is set about a twelfth larger than the
                    // m step: measured on the home frame, a letter's body is
                    // 32 px of 590 where ours drew 28. The card's own height
                    // follows the verse, so this is the one number that moves.
                    // The mushaf's own face draws its small waqf marks as
                    // filled discs; at 24 sp on a card they sit on the words
                    // and read as damage (owner, 29 December). The card sets
                    // the verse in the soft Naskh the shipped card used, with
                    // those marks taken out - the reader keeps the mushaf face
                    // and every mark on it.
                    style: IqraMushafText.m.copyWith(
                        fontFamily: 'IqraNaskh',
                        fontSize: (IqraMushafText.m.fontSize ?? 22) * 1.12,
                        color: p.ink),
                  ),
                ),
              ),
              const SizedBox(height: IqraSpace.s1),
              if (caption != null)
                Text(
                  caption!,
                  style: t.labelSmall?.copyWith(
                    color: p.inkTertiary,
                    letterSpacing: 0.2,
                  ),
                ),
              const SizedBox(height: IqraSpace.s1),
              // The reference line is the card's widest row and the only one
              // whose width the day changes: the surah name and the ayah number
              // both move. Measured on this tree it already fits - down to a
              // 240 dp phone with «البقرة | الآية ٢٨٦» it stays inside the card -
              // so this guard never draws smaller today. It is here so that a
              // longer name, a bigger number or a wider face cannot clip the
              // line instead of shrinking it.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(width: 18, height: 1, color: p.hairline),
                    const SizedBox(width: IqraSpace.s2),
                    Text(
                      // The reference line belongs to the page, not to the
                      // chrome: the ayah number keeps the digits the mushaf
                      // draws, in English too.
                      Tr.t('{s} | الآية {n}', <String, String>{
          's': surahName,
          'n': ar('$ayahNumber', latin: false),
        }),
                      style: t.labelSmall?.copyWith(color: p.inkTertiary),
                    ),
                    const SizedBox(width: IqraSpace.s2),
                    Container(width: 18, height: 1, color: p.hairline),
                  ],
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

/// Loads today's verse and shows the banner. Resolves once per mount; the
/// reference is derived from the date, so there is nothing to store and
/// nothing to go stale.
class HomeAyahSection extends StatefulWidget {
  const HomeAyahSection({super.key, required this.now});
  final DateTime now;

  @override
  State<HomeAyahSection> createState() => _HomeAyahSectionState();
}

class _HomeAyahSectionState extends State<HomeAyahSection> {
  AyahRef? _ref;
  Ayah? _ayah;
  String _surahName = '';
  String _caption = '';

  /// The window of the day the card is showing, and the verse it carries.
  ///
  /// The card follows the prayers, not the calendar: a new verse opens ten
  /// minutes after each adhan, five a day, and the line above the reference
  /// names the window it belongs to - «الفجر», «الظهر» - the way the recording
  /// does. One verse per day was the earlier shape and it left the card still
  /// while everything around it moved.
  DailyMessage _message() => messageFor(
        now: widget.now,
        today: PrayerService.instance.today,
        ayahCount: homeAyahRefs.length,
      );

  @override
  void initState() {
    super.initState();
    // A warm cache means the banner paints on this frame, not a frame later.
    final ({DailyMessage message, Ayah? ayah, String surahName})? held =
        HomeAyahCache.instance.forDay(widget.now);
    if (held != null) {
      _ayah = held.ayah;
      // The Arabic name only. Which name the card draws is decided in build,
      // from the language at that moment: a name latched here kept the old
      // language on screen after the switch (owner's screen, 30 December).
      _surahName = held.surahName;
      _caption = slotTitle(held.message.slot);
      return;
    }
    _load();
  }

  @override
  void didUpdateWidget(HomeAyahSection old) {
    super.didUpdateWidget(old);
    final AyahRef next = _message().ayah;
    if (_ref == null || next.surah != _ref!.surah || next.ayah != _ref!.ayah) {
      _load();
    }
  }

  Future<void> _load() async {
    final DailyMessage message = _message();
    final AyahRef ref = message.ayah;
    _ref = ref;
    _caption = slotTitle(message.slot);
    final Ayah? a = await Content.instance.ayahAt(ref.surah, ref.ayah);
    if (!mounted) return;
    // From the cache the content fills when it opens, not a second query: the
    // card already knows which surah it is showing.
    final String name = a == null ? '' : Content.instance.surahNameOf(a.surah);
    if (!mounted) return;
    setState(() {
      _ayah = a;
      _surahName = name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Ayah? a = _ayah;
    // Before the verse resolves, the space is already the banner's height, so
    // the screen does not jump when it arrives.
    if (a == null) return const SizedBox(height: kHomeAyahHeight);
    return HomeAyahCard(
      text: a.text,
      // Read in build, not held in state: switching the interface language
      // redraws this card, and the name has to change with it instead of
      // waiting for the app to be reopened.
      surahName: Tr.isEnglish ? surahNameEn(a.surah) : _surahName,
      ayahNumber: a.ayah,
      // The prayer is named in the section heading above the card, so the
      // small label under the verse would say the same thing twice.
      caption: null,
      onTap: () => openReader(context, page: a.page, surah: a.surah, ayah: a.ayah),
    );
  }
}


/// The verse as a card sets it: the mushaf's small annotation marks - the waqf
/// signs and the small high letters between U+0610 and U+06ED, and the
/// open-type marks at U+08D3..U+08FF - taken out. They are guidance for a
/// reciter reading a page at mushaf size; on a card they collide with the
/// words. Nothing else changes: not a letter, not a vowel, not a pause.
String plainForCard(String verse) {
  final StringBuffer out = StringBuffer();
  for (final int rune in verse.runes) {
    final bool smallSign = (rune >= 0x0610 && rune <= 0x061A) ||
        (rune >= 0x06D6 && rune <= 0x06ED) ||
        (rune >= 0x08D3 && rune <= 0x08FF);
    if (!smallSign) out.writeCharCode(rune);
  }
  return out.toString();
}
