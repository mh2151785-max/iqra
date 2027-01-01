// The player: streaming recitation with an ayah highlight driven by the
// timings, and a mini player that sits above the tab bar.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'direction.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/surah_names_en.dart';
import '../data/audio.dart';
import '../data/content.dart';
import 'widgets.dart';
import '../core/strings.dart';

/// The reader's bar when nothing is playing.
///
/// It used to be absent in that state - the strip rendered nothing at all until
/// audio existed - so the bottom of the reading screen read as an empty gap and
/// the reciter he had chosen disappeared with it. The bar is the reciter, not
/// the playback: it shows the stored choice, and offers the list when there is
/// none, whether or not anything is playing.
class ReciterBar extends StatelessWidget {
  const ReciterBar({
    super.key,
    required this.name,
    required this.onPick,
    this.onPlay,
  });

  /// The stored reciter's name, or empty when he has not chosen one.
  final String name;

  /// Opens the reciters list, from the page he is on.
  final VoidCallback onPick;

  /// Starts the stored reciter from the page on screen. Null when there is
  /// nothing to start, and the row is then a way to the list only.
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final bool chosen = name.isNotEmpty;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: IqraLayout.miniPlayerMaxScale,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(IqraRadius.rMd),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: IqraSpace.s3h,
              vertical: IqraSpace.s2h,
            ),
            decoration: BoxDecoration(
              color: p.surfaceRaised,
              borderRadius: BorderRadius.circular(IqraRadius.rMd),
              border: Border.all(color: p.hairline),
              // The bar floats over the page, so it carries a shadow: without
              // one the bar and the paper read as a single surface.
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 14,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                if (onPlay == null)
                  Icon(Icons.headphones_rounded,
                      size: 20, color: p.inkSecondary)
                else
                  IconButton(
                    onPressed: onPlay,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: IqraSpace.s9,
                      minHeight: IqraSpace.s9,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    color: p.accent,
                    tooltip: Tr.t('تشغيل'),
                  ),
                const SizedBox(width: IqraSpace.s2),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        chosen ? name : Tr.t('اختر قارئًا'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium,
                      ),
                      Text(
                        chosen ? Tr.t('تلاوة') : Tr.t('لم تختر قارئًا بعد'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left, color: p.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The verse slot's width, in logical pixels, at the bar's own text scale.
///
/// Wide enough for « | الآية ١٢٣» in the bar's face, and fixed: the slot is
/// what keeps the line still when the number changes. The bar clamps its text
/// scaling, so this number holds at every setting the bar draws at.
/// The verse slot's width, in logical pixels, at the bar's own text scale.
///
/// Wide enough for « | الآية ١٢٣» in the bar's face, and fixed: the slot is
/// what keeps the line still when the number changes. The bar clamps its text
/// scaling, so this number holds at every setting the bar draws at.
const double kAyahSlot = 62;


/// Where the recitation is: the surah it is in and the verse it is on.
///
/// Two fixed slots, so nothing on the line moves when the verse number grows
/// from one digit to three, or the surah's name from short to long: the verse
/// sits in a slot of its own at the line's end, and the name takes what is left
/// and shrinks a step rather than being cut. The order is the reading order -
/// the name first, then the verse, right to left (owner, 30 December).
///
/// [ayah] null means the timing map has not said which verse is playing. The
/// line then names the surah and shows no number: a guessed verse is worse than
/// the name alone.
class RecitationPositionLine extends StatelessWidget {
  const RecitationPositionLine({
    super.key,
    required this.surahName,
    required this.ayah,
    required this.style,
  });

  final String surahName;
  final int? ayah;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    // The row fills the width it is given and the verse slot is pinned to its
    // far end: the name's Flexible share is what moves, never the slot. With a
    // loose fit the whole row shrank to the name's length and the slot slid
    // with it - measured at 147.2 dp for «آل عمران» and 178.4 dp for «ق».
    return Row(
      children: <Widget>[
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              surahName,
              key: const ValueKey<String>('recitationPositionName'),
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
        ),
        // Ayah 0 is the basmala the timing maps carry before ayah 1, and it is
        // named, not numbered.
        if (ayah != null)
          SizedBox(
            key: const ValueKey<String>('recitationPositionAyah'),
            width: kAyahSlot,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                ayah == 0
                    ? Tr.t(' | البسملة')
                    : Tr.t(' | الآية {n}',
                        <String, String>{'n': Settings.instance.n(ayah!)}),
                maxLines: 1,
                softWrap: false,
                style: style,
              ),
            ),
          ),
      ],
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onTap, this.onPickReciter});
  final VoidCallback onTap;

  /// Opens the reciter list. The shipped bar carries a chevron at its far end
  /// for exactly this: the reader is already showing the voice he chose, and
  /// the way to change it sits beside it rather than behind a menu.
  final VoidCallback? onPickReciter;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final a = AudioService.instance;
    // The bar is chrome, not content: its text scaling stops at 1.3 so the
    // card keeps one compact height at every setting instead of growing until
    // its own lines clip, and so the reciter's name is not shrunk below the
    // time readout beside it. The mushaf text, which is content, is untouched.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: IqraLayout.miniPlayerMaxScale,
      child: Builder(builder: (BuildContext context) {
    // The scale the bar actually draws at, after its own clamp: the arrangement
    // below is decided on it, not on the setting, because past the clamp the
    // bar no longer grows.
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    // Past this size the name and the time cannot share a row without one of
    // them clipping, so the time takes a row of its own underneath.
    // Width says it too, and the scale alone never could: at a 1.0 text scale
    // on a 320 dp screen the controls left the name 13.5 dp, and «مشاري راشد
    // العفاسي» painted «مش» and stopped.
    final bool stack = scale >= IqraLayout.miniPlayerStackScale ||
        MediaQuery.sizeOf(context).width < IqraLayout.miniPlayerStackWidth;
    return AnimatedBuilder(
      animation: a,
      builder: (context, _) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(IqraRadius.rMd),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: IqraSpace.s3h,
              vertical: IqraSpace.s2h,
            ),
            decoration: BoxDecoration(
              color: p.surfaceRaised,
              borderRadius: BorderRadius.circular(IqraRadius.rMd),
              border: Border.all(color: p.hairline),
            ),
            // One compact row, as the reference keeps it: the bar sits over the
            // page and must not eat it. Above the stack threshold the time
            // leaves the row for one of its own, so the name keeps its width
            // instead of being squeezed.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The progress line, and only while the recitation is running:
                // it is the one thing on this bar that says «playing» without
                // reading the time. Stopped, the bar stays the quiet row.
                if (a.isPlaying && a.ayahProgress != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        key: const ValueKey<String>('miniPlayerProgress'),
                        value: _ratio(a),
                        minHeight: 3,
                        backgroundColor: p.hairline,
                        valueColor: AlwaysStoppedAnimation<Color>(p.prayerNext),
                      ),
                    ),
                  ),
                Row(
              children: <Widget>[
                // A rounded square, not a circle: the app has one shape
                // language and a round transport button was the loudest
                // exception in it. 34 dp across at the small radius.
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: p.prayerNext,
                    borderRadius: BorderRadius.circular(IqraRadius.rXs),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                    color: Theme.of(context).colorScheme.onPrimary,
                    onPressed: a.toggle,
                    icon: Icon(a.isPlaying ? Icons.pause : Icons.play_arrow),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  onPressed: a.hasHighlight ? a.prevAyah : null,
                  icon: skipBackward(context, size: 20),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  onPressed: a.hasHighlight ? a.nextAyah : null,
                  icon: skipForward(context, size: 20),
                ),
                if (!stack) Expanded(child: _nameBlock(a, t)),
                // Repeat and speed are secondary: both live on the player
                // page, and both were costing the reciter's name its width in
                // the strip.
                // The speed pill lived here and squeezed the reciter's name to
                // «أبو ...» at 360dp. It is on the player page, where the whole
                // row belongs to the controls, so the name takes the width.
                // The free space on this side says the one thing the bar did
                // not: how far through the ayah the recitation is. Two numbers
                // in Latin digits - a playback position is a control value, not
                // content, the same rule that makes the speed 1x - and a thin
                // line under them. No button: the bar keeps three controls.
                if (!stack) _time(a, t, p.inkSecondary),
                if (a.loading)
                  const Padding(
                    padding: EdgeInsets.only(left: IqraSpace.s2h),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (onPickReciter != null)
                  IconButton(
                    tooltip: Tr.t('اختر القارئ'),
                    visualDensity: VisualDensity.compact,
                    iconSize: 22,
                    onPressed: onPickReciter,
                    icon: Icon(Icons.chevron_left, color: p.inkTertiary),
                  ),
              ],
                ),
                if (stack)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: IqraSpace.s2h),
                    // Full width, on its own line: this is the case the row
                    // could not hold whole, and half a name is the defect the
                    // harness exists for.
                    child: _nameBlock(a, t),
                  ),
                if (stack)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: IqraSpace.s1,
                      top: IqraSpace.s1,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _time(a, t, p.inkSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      );
      }),
    );
  }


  /// The reciter's name and the position line under it, as one block: it
  /// sits in the row while the row can hold it whole, and takes a line of its
  /// own when it cannot.
  Widget _nameBlock(AudioService a, TextTheme t) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      // Neither line is clipped. At an accessibility text
      // scale the bar wraps and the card grows: an ellipsized
      // reciter reads as broken, and dropping the name loses
      // information to a setting. Measured at 2.0 in
      // test/mini_player_scale_test.dart, which asserts the
      // card stays within a stated height.
      Text(
        a.recitation?.name ?? '',
        // Two lines is the whole budget: the longest name in
        // the catalogue fits in two at every scale the bar
        // draws at, and a third would make the card a wall.
        maxLines: 2,
        style: t.bodyMedium,
      ),
      RecitationPositionLine(
        // A surah's name is chrome, and chrome follows the
        // language: «Al-Baqarah» beside an English «verse 2»,
        // never «البقرة». The name the audio service holds is
        // the mushaf's own Arabic, so the English name is
        // looked up by number and the Arabic kept only as the
        // fallback when the number is outside the list.
        surahName: Tr.isEnglish
            ? (surahNameEn(a.surah ?? 0).isEmpty
                ? a.surahName
                : surahNameEn(a.surah ?? 0))
            : a.surahName,
        ayah: a.hasHighlight ? a.currentAyah : null,
        style: t.bodySmall,
      ),
    ],
  );

  /// The elapsed/total pair: one left-to-right run, because two clock values
  /// either side of a neutral slash reorder inside an RTL paragraph and
  /// «0:00 / 0:49» printed as «0:49 / 0:00» on the first frame. Nothing when
  /// there is no timing map: no zero, no dash, no placeholder.
  /// How far through the ayah the recitation is, 0..1.
  double? _ratio(AudioService a) {
    final ({Duration elapsed, Duration total})? pr = a.ayahProgress;
    if (pr == null || pr.total.inMilliseconds <= 0) return null;
    return (pr.elapsed.inMilliseconds / pr.total.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  Widget _time(AudioService a, TextTheme t, Color ink) {
    final ({Duration elapsed, Duration total})? pr = a.ayahProgress;
    if (pr == null) {
      // No ayah window: the surah's own clock is still a real number, so the
      // strip shows where the recitation is in the file rather than going
      // blank - a bar with no time at all reads as broken.
      final Duration? whole = a.duration;
      if (whole == null || whole <= Duration.zero) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: IqraSpace.s2h),
        child: Text(
          ltrRun('${fmtPosition(a.position, latin: true)} / '
              '${fmtPosition(whole, latin: true)}'),
          style: t.bodySmall?.copyWith(color: ink),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: IqraSpace.s2h),
      // The digits follow the app's own setting: the bar is read in an Arabic
      // screen, and a Latin 0:27 beside Arabic everywhere else is the mixed
      // line he reported.
      child: Text(
        // Latin digits whatever the interface's setting: a playback position
        // is a control value, the same rule that keeps «1x» Latin, and the
        // shipped bar reads «0:02 / 0:06» in every language.
        ltrRun('${fmtPosition(pr.elapsed, latin: true)} / '
            '${fmtPosition(pr.total, latin: true)}'),
        key: const ValueKey<String>('miniPlayerTime'),
        maxLines: 1,
        style: tabular(t.bodySmall!.copyWith(color: ink)),
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  double _speed = Settings.instance.playbackSpeed;

  /// Everything this page is made of changes with one of these values. The
  /// position, which the player reports four times a second, is not one of
  /// them.
  ///
  /// The page used to rebuild wholesale on every notification, and its ayah
  /// list asked the database for the whole surah from inside `build`: five
  /// queries and five rebuilds of up to 286 mushaf tiles a second, on the
  /// screen he is looking at while the recitation runs. That is the «المشغل
  /// شبه معلق» he reported on 29 December - the transport answered the tap and
  /// the screen did not move. The shape is what the page is made of; the tick
  /// is not.
  final ValueNotifier<String> _shape = ValueNotifier<String>('');

  /// The surah's ayahs, asked for once per surah rather than once per rebuild.
  Future<List<Ayah>>? _ayahs;
  int? _ayahsSurah;

  @override
  void initState() {
    super.initState();
    AudioService.instance.addListener(_onAudio);
    _onAudio();
  }

  @override
  void dispose() {
    AudioService.instance.removeListener(_onAudio);
    _shape.dispose();
    super.dispose();
  }

  void _onAudio() {
    final AudioService a = AudioService.instance;
    final String now = <String>[
      '${a.surah}',
      '${a.currentAyah}',
      '${a.isPlaying}',
      '${a.hasHighlight}',
      '${a.loading}',
      '${a.error}',
      '${a.repeatAyah}',
      '${a.timingsFailed}',
      '${a.duration?.inMilliseconds}',
      '${a.recitation?.code}',
    ].join('|');
    if (now == _shape.value) return;
    _shape.value = now;
  }

  Future<List<Ayah>> _ayahsOf(int surah) {
    if (_ayahs == null || _ayahsSurah != surah) {
      _ayahsSurah = surah;
      _ayahs = Content.instance.ayahsOfSurah(surah);
    }
    return _ayahs!;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final AudioService a = AudioService.instance;
    final Settings s = Settings.instance;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('التلاوة'))),
      body: AnimatedBuilder(
        animation: _shape,
        builder: (BuildContext context, Widget? _) {
          // The name over the player is a label, and a label follows the
          // language: an English reader gets «Al-Baqarah», set in the app's own
          // face because the mushaf face draws Arabic only. The mushaf's own
          // header is the one place the Arabic stays.
          final String englishName = Tr.isEnglish ? surahNameEn(a.surah ?? 0) : '';
          return ListView(
            padding: const EdgeInsets.all(IqraSpace.s5),
            children: <Widget>[
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: context.midad.surfaceSunken,
                  borderRadius: BorderRadius.circular(IqraRadius.rLg),
                  border: Border.all(color: context.midad.hairline),
                ),
                alignment: Alignment.center,
                child: Text(
                  a.surahName.isEmpty
                      ? Tr.t('اختر سورة')
                      : (englishName.isNotEmpty ? englishName : a.surahName),
                  style: TextStyle(
                    fontFamily: englishName.isNotEmpty ? null : IqraFonts.mushaf,
                    fontSize: IqraType.display.size,
                    color: context.midad.ink,
                  ),
                ),
              ),
              const SizedBox(height: IqraSpace.s4),
              Text(a.recitation?.name ?? '', style: t.titleLarge),
              Text(
                a.hasHighlight
                    ? (a.currentAyah == null
                          ? Tr.t('التوقيت متاح. سيُظلَّل الآية الجارية')
                          : a.currentAyah == 0
                          ? Tr.t('البسملة')
                          : Tr.t('الآية {n}', <String, String>{
                              'n': s.n(a.currentAyah!),
                            }))
                    // Two different facts, two different sentences: a
                    // recitation that carries no timings at all is not the same
                    // as this surah's timings failing to arrive.
                    : (a.recitation != null && !a.recitation!.highlightAvailable
                          ? Tr.t('هذا القارئ بلا توقيت آيات. التلاوة تعمل بدون تظليل')
                          : a.timingsFailed
                          ? Tr.t('توقيت هذه السورة غير متاح. التلاوة تعمل بدون تظليل')
                          : Tr.t('جارٍ تحميل التوقيت…')),
                style: t.bodySmall,
              ),
              const SizedBox(height: IqraSpace.s4),
              // The only part of the page that follows the tick: the seek bar
              // and the two clock values.
              AnimatedBuilder(
                animation: a,
                builder: (BuildContext context, Widget? _) {
                  final Duration dur = a.duration ?? Duration.zero;
                  final Duration pos = a.position;
                  final double max = dur.inMilliseconds
                      .toDouble()
                      .clamp(1.0, double.infinity)
                      .toDouble();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Slider(
                        value:
                            pos.inMilliseconds.toDouble().clamp(0.0, max).toDouble(),
                        max: max,
                        onChanged: (double v) =>
                            a.player.seek(Duration(milliseconds: v.round())),
                      ),
                      // The times appear only once the player has reported a
                      // length. An unknown length printed as a dash read as
                      // «-٠:٠» on the phone and looked broken; a missing number
                      // is honest, a wrong looking one is not.
                      if (a.duration != null && a.duration! > Duration.zero)
                        Row(
                          children: <Widget>[
                            Text(
                              fmtPosition(pos, latin: s.latinDigits),
                              style: t.bodySmall,
                            ),
                            const Spacer(),
                            Text(
                              fmtPosition(a.duration!, latin: s.latinDigits),
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: IqraSpace.s3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  IconButton(
                    onPressed: a.hasHighlight ? a.prevAyah : null,
                    iconSize: 28,
                    icon: skipBackward(context, size: 28),
                  ),
                  const SizedBox(width: 8),
                  // The most prominent control in the reader, in the app's
                  // own corner: 64 dp across at rSm, same fill, same icon.
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: p.prayerNext,
                      borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    ),
                    child: IconButton(
                      onPressed: a.loading ? null : a.toggle,
                      iconSize: 30,
                      color: Theme.of(context).colorScheme.onPrimary,
                      icon: Icon(a.isPlaying ? Icons.pause : Icons.play_arrow),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: a.hasHighlight ? a.nextAyah : null,
                    iconSize: 28,
                    icon: skipForward(context, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: IqraSpace.s3),
              Row(
                children: <Widget>[
                  Text(Tr.t('السرعة'), style: t.labelLarge),
                  Expanded(
                    child: Slider(
                      value: _speed,
                      min: 0.75,
                      max: 1.5,
                      divisions: 3,
                      label: ltrRun(
                        // A speed multiplier is a control value, not content:
                        // «١x» mixed an Arabic-Indic digit with a Latin
                        // multiplication sign on one control.
                        '${fmtDecimal(_speed, decimals: 2, latin: true)}×',
                      ),
                      onChanged: (double v) {
                        setState(() => _speed = v);
                        a.setSpeed(v);
                        Settings.instance.playbackSpeed = v;
                      },
                    ),
                  ),
                  Text(
                    ltrRun(
                      '${fmtDecimal(_speed, decimals: 2, latin: true)}×',
                    ),
                    style: t.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: IqraSpace.s2),
              SwitchListTile(
                value: a.repeatAyah,
                onChanged: a.hasHighlight ? a.setRepeatAyah : null,
                title: Text(Tr.t('تكرار الآية'), style: t.bodyLarge),
                subtitle: Text(
                  a.hasHighlight
                      ? Tr.t('يعيد الآية الجارية')
                      : Tr.t('يحتاج بيانات توقيت'),
                  style: t.bodySmall,
                ),
              ),
              if (a.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: IqraSpace.s3),
                  child: Text(
                    Tr.t('تعذّر التشغيل: {e}', <String, String>{'e': '${a.error}'}),
                    style: t.bodySmall?.copyWith(color: p.error),
                  ),
                ),
              const SizedBox(height: IqraSpace.s5),
              if (a.hasHighlight)
                IqraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(Tr.t('الآيات'), style: t.titleLarge),
                      const SizedBox(height: 8),
                      // One row per ayah, built as it is scrolled to: the
                      // surah's whole list laid out on every rebuild was the
                      // other half of the frozen screen, and al-Baqarah alone
                      // is 286 tiles of mushaf text.
                      SizedBox(
                        height: 360,
                        child: FutureBuilder<List<Ayah>>(
                          future: _ayahsOf(a.surah ?? 1),
                          builder: (BuildContext context,
                              AsyncSnapshot<List<Ayah>> snap) {
                            final List<Ayah> list = snap.data ?? const <Ayah>[];
                            return ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: list.length,
                              itemBuilder: (BuildContext context, int i) {
                                final Ayah ay = list[i];
                                return ListTile(
                                  dense: true,
                                  selected: ay.ayah == a.currentAyah,
                                  selectedTileColor: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  title: Text(
                                    '${s.n(ay.ayah)}. ${ay.text}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: IqraMushafText.at(0),
                                  ),
                                  onTap: () => a.seekToAyah(ay.ayah),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}


/// The measures the player keeps to when the reader has raised the system
/// text size: past this the mini player's own line is clipped by its bar.
abstract final class IqraLayout {
  static const double miniPlayerMaxScale = 1.3;

  /// Where the compact bar stops trying to keep the time beside the name: past
  /// this text scale the name gets two lines of its own and the time moves to
  /// a row underneath, because at this size the two cannot share a row without
  /// one of them clipping.
  static const double miniPlayerStackScale = 1.16;

  /// Below this screen width the bar gives the reciter's name a line of its
  /// own whatever the text scale is: the controls alone leave it too little to
  /// paint a word of it (measured at 320 dp: 13.5 dp for the whole name).
  static const double miniPlayerStackWidth = 380;
}
