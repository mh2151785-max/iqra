// Shared widgets from the design system. Every screen builds from these.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/prayer.dart';
import 'direction.dart';

class IqraCard extends StatelessWidget {
  const IqraCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? color;

  /// An explicit edge. Left null the card keeps the hairline the palette gives
  /// it; the help, guide and FAQ cards pass one because the owner asked for a
  /// border you can see against the page, not a hairline you have to look for.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final radius = BorderRadius.circular(IqraRadius.rLg);
    return Material(
      color: color ?? p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        // A card that carries its own paper - the mushaf page tones - can come
        // close enough to the ground behind it to lose its shape, which is what
        // the owner saw in the dark theme on 29 December.
        side: BorderSide(
          color: borderColor ??
              IqraPageColors.edgeOn(
                color ?? p.surface,
                Theme.of(context).scaffoldBackgroundColor,
                p.hairline,
              ),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: p.surfaceSunken.withAlpha(90),
        child: Padding(
          padding: padding ?? const EdgeInsets.all(IqraSpace.s5),
          child: child,
        ),
      ),
    );
  }
}

/// One text block, one step.
///
/// The owner's rule, given on 27 December after reading a screen where a card's
/// title was 17 and the line under it was 12: «عايز: كل النصوص اللي جنب بعض في
/// نفس المكان بنفس الحجم ونفس الوزن، والقاعدة تتطبق على كل الشاشات مش شاشة
/// واحدة». So a block of text - a card's title and the line under it, a section
/// header and the title of the card it heads - is set at one size and one
/// weight, and only the ink tells its lines apart.
///
/// It lives here, once, so that a screen added later cannot pick its own pair.
abstract final class IqraPair {
  /// The block's step, and its weight: the card-title step.
  static TextStyle? title(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge;

  /// The line under a title: the same size, a lighter weight, another ink.
  ///
  /// The owner settled the weight on 27 December, after seeing both lines at
  /// w600: «أخف. نفس الحجم بالظبط، ووزن أخف للسطر التاني. سطرين تقيلين تحت بعض
  /// بيموّتوا التسلسل». So the size stays equal - that was the complaint - and
  /// the rank is carried by weight and ink, never by shrinking the line.
  static TextStyle? line(BuildContext context, Color color) =>
      title(context)?.copyWith(color: color, fontWeight: FontWeight.w400);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: IqraSpace.s6, bottom: IqraSpace.s3),
      child: Row(
        children: <Widget>[
          // Flexible, because a section can carry a longer title once it has
          // something to say: «متابعة القراءة» beside «المصحف» overflowed a
          // 390 dp screen by 26 px the moment a reading position existed. The
          // weight is 100 to 1 so the title takes only what it needs and the
          // action stays exactly where it always was.
          Flexible(
            flex: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: t.headlineMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Container(
                  width: 18,
                  height: 2,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(flex: 1),
          if (action != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                children: <Widget>[
                  Text(action!),
                  chevronForward(context, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(this.value, {super.key, this.color});
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: 4,
        backgroundColor: p.surfaceSunken,
        valueColor: AlwaysStoppedAnimation<Color>(color ?? p.prayerNext),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(IqraSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 40, color: p.inkTertiary),
            const SizedBox(height: IqraSpace.s4),
            Text(title, style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: IqraSpace.s2),
            Text(
              message,
              style: t.bodyMedium?.copyWith(color: p.inkTertiary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: IqraSpace.s5),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'إعادة المحاولة',
  });
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(IqraSpace.s7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.error_outline, size: 36, color: p.error),
            const SizedBox(height: IqraSpace.s4),
            Text(title, style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: IqraSpace.s2),
            Text(
              message,
              style: t.bodyMedium?.copyWith(color: p.inkTertiary),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: IqraSpace.s5),
              OutlinedButton(onPressed: onRetry, child: Text(Tr.t(retryLabel))),
            ],
          ],
        ),
      ),
    );
  }
}

/// The one full-colour surface in the app.
/// The countdown ring's own measures, in dp and sp.
///
/// They live together because they move together: the owner compared two frames
/// at the same scale on 27 December and said 84 -> 100 was not felt - «٨٤ ← ١٠٠
/// يعني ١٨٪، وده مش محسوس» - so the circle and its two lines are one set of
/// numbers, and a frame can hold the old set beside the new one at one size.
class RingMetrics {
  const RingMetrics({
    this.diameter = 144,
    this.count = 32,
    this.unit = 14,
  });

  /// The circle's diameter.
  final double diameter;

  /// The count inside it, and «متبقية» under it.
  final double count;
  final double unit;

  /// What ships.
  static const RingMetrics current = RingMetrics();

  /// The set before 27 December's enlargement: 100 / 20 / 11. Kept so a frame
  /// can put the two side by side at the same width instead of describing the
  /// difference in words.
  static const RingMetrics previous =
      RingMetrics(diameter: 100, count: 20, unit: 11);

}

class PrayerHero extends StatelessWidget {
  const PrayerHero({
    super.key,
    required this.label,
    required this.name,
    required this.timeText,
    required this.progress,
    this.ringText,
    this.onTap,
    this.emptyMessage,
    this.emptyAction,
    this.onEmptyAction,
    this.errorMessage,
    this.onErrorAction,
    this.metrics = RingMetrics.current,
    this.flush = false,
    this.footer,
  });

  /// The frame draws this card edge to edge under the status bar on the prayer
  /// tab: no side margin, no top corners. On the home tab it keeps its card.
  final bool flush;

  /// The five prayers, inside the same card under a hairline (owner's pick,
  /// 30 December: the strip moves into the card instead of sitting below it).
  final Widget? footer;
  final String label;
  /// The ring's own measures: diameter, count size, unit size.
  final RingMetrics metrics;
  final String name;
  final String timeText;
  final double progress;
  final String? ringText;
  final VoidCallback? onTap;
  final String? emptyMessage;
  final String? emptyAction;
  final VoidCallback? onEmptyAction;
  final String? errorMessage;
  final VoidCallback? onErrorAction;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final bool isEmpty = emptyMessage != null;
    final bool hasError = errorMessage != null;

    return Container(
      decoration: BoxDecoration(
        // Two steps derived from the palette's own hero fill, not two
        // hand-picked hexes: the card is on every tab, and a colour that lives
        // in one file and nowhere else is the kind of thing that drifts the
        // moment the palette moves.
        //
        // The owner's pick, 30 December: both steps sit one further step
        // darker than the palette's own gradient (+18%), which is the depth he
        // chose after seeing 0 / +6 / +12 / +18 / +25 side by side. Light:
        // #33386B -> #1F2351, dark: #2B2F53 -> #181B3B. One gradient, no switch.
        gradient: LinearGradient(
          begin: const Alignment(0.6, -1),
          end: const Alignment(-0.4, 1),
          colors: <Color>[
            _darken(Color.lerp(p.heroFill, Colors.white, 0.08)!),
            _darken(Color.lerp(p.heroFill, Colors.black, 0.18)!),
          ],
        ),
        borderRadius: flush
            ? const BorderRadius.vertical(
                bottom: Radius.circular(IqraRadius.rLg))
            : BorderRadius.circular(IqraRadius.rLg),
      ),
      // The drifting light is painted by a CustomPaint that draws bands far
      // wider and taller than the card (they have to overhang, or the band's
      // own gradient would run out at the edges). A Container does not clip its
      // children, so those bands painted straight across the page: the owner
      // saw the gradient spilling over the whole screen on 30 December. The
      // clip is the card's own rounded rectangle, so the light stays inside the
      // shape it belongs to and still travels.
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEmpty ? onEmptyAction : (hasError ? onErrorAction : onTap),
          borderRadius: flush
              ? const BorderRadius.vertical(
                  bottom: Radius.circular(IqraRadius.rLg))
              : BorderRadius.circular(IqraRadius.rLg),
          splashColor: Colors.transparent,
          highlightColor: Colors.white.withAlpha(18),
          child: Stack(
            children: <Widget>[
              if (harnessHas('C2'))
                const Positioned.fill(
                    child: IgnorePointer(child: CardDrift(seconds: 12))),
              if (harnessHas('C'))
                const Positioned.fill(child: IgnorePointer(child: CardDrift())),
              if (harnessHas('D'))
                Positioned.fill(
                    child: IgnorePointer(child: CardDust(ink: p.heroInk))),
              Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: IqraSpace.s5,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        isEmpty ? Tr.t('المواقيت') : label,
                        style: t.bodySmall?.copyWith(color: p.heroMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isEmpty ? 'لم يُحدَّد الموقع' : name,
                        style: t.displayMedium?.copyWith(color: p.heroInk),
                      ),
                      const SizedBox(height: 2),
                      if (!isEmpty)
                        Text(
                          timeText,
                          style: tabular(
                            t.headlineMedium!.copyWith(color: p.heroInk),
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (hasError)
                        // The alert sits on its own ground rather than as
                        // coloured text on navy: the pair is what makes it
                        // readable in both themes.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: IqraSpace.s3h,
                            vertical: IqraSpace.s2h,
                          ),
                          decoration: BoxDecoration(
                            color: p.heroAlertContainer,
                            borderRadius: BorderRadius.circular(IqraRadius.rSm),
                          ),
                          child: Text(
                            errorMessage!,
                            style: t.bodySmall?.copyWith(color: p.onHeroAlert),
                          ),
                        )
                      // The remaining time is drawn once, inside the ring. The
                      // sentence that repeated it in words and the bar along
                      // the card's edge were the same quantity a second and a
                      // third time, so they are gone: the ring is the picture
                      // and the number, and it earns the space.
                      else if (isEmpty)
                        Text(
                          emptyMessage!,
                          style: t.bodySmall?.copyWith(color: p.heroMuted),
                        ),
                    ],
                  ),
                ),
                if (!isEmpty && !hasError) ...<Widget>[
                  const SizedBox(width: 12),
                  Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      _Ring(
                        text: ringText ?? '',
                        progress: progress,
                        p: p,
                        metrics: metrics,
                      ),
                      if (harnessHas('B3'))
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RingSheen3(
                              diameter: metrics.diameter,
                              ink: p.heroInk,
                            ),
                          ),
                        ),
                      if (harnessHas('B2'))
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RingSheen2(
                              diameter: metrics.diameter,
                              ink: p.heroInk,
                            ),
                          ),
                        ),
                      if (harnessHas('B'))
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RingSheen(
                              diameter: metrics.diameter,
                              ink: p.heroInk,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
              if (footer != null) ...<Widget>[
                Container(
                  height: 1,
                  color: p.heroInk.withValues(alpha: 0.14),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: footer,
                ),
              ],
            ],
          ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The five prayers as one row inside the hero card: name over time, the next
/// one in a soft filled pill. Same marks as the strip it replaces - the next
/// prayer is the one the card names above it.
class PrayerTimesRow extends StatefulWidget {
  const PrayerTimesRow({
    super.key,
    required this.times,
    required this.next,
    required this.nextAt,
    required this.now,
    this.latin = false,
  });

  final Map<String, DateTime> times;
  final String next;
  final DateTime? nextAt;
  final DateTime now;
  final bool latin;

  @override
  State<PrayerTimesRow> createState() => _PrayerTimesRowState();
}

class _PrayerTimesRowState extends State<PrayerTimesRow>
    with SingleTickerProviderStateMixin {
  // The next prayer's pill breathes: 1.4 s each way, no flash.
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, DateTime> times = widget.times;
    final String next = widget.next;
    final DateTime? nextAt = widget.nextAt;
    final bool latin = widget.latin;
    final IqraPalette p = context.midad;
    final TextTheme t = Theme.of(context).textTheme;
    final List<PrayerSlot> order =
        PrayerSlot.values.where((PrayerSlot s) => s.isPrayer).toList();
    return Row(
      children: <Widget>[
        for (final PrayerSlot slot in order)
          Expanded(
            child: Builder(
              builder: (BuildContext context) {
                final bool isNext = next == slot.key;
                final DateTime? at =
                    isNext && nextAt != null ? nextAt : times[slot.key];
                final Color ink = isNext
                    ? p.heroInk
                    : p.heroInk.withValues(alpha: 0.66);
                final Widget pill = Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 1),
                  decoration: BoxDecoration(
                    color: isNext
                        ? p.heroInk.withValues(alpha: 0.13)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        Tr.t(slot.ar),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: t.labelSmall?.copyWith(
                          fontSize: 11.5,
                          color: ink,
                          fontWeight:
                              isNext ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        at == null ? '—' : fmtTimeZoned(at, latin: latin),
                        maxLines: 1,
                        style: tabular(
                          t.titleSmall!.copyWith(
                            fontSize: 13.5,
                            color: ink,
                            fontWeight:
                                isNext ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
                if (!isNext) return pill;
                return AnimatedBuilder(
                  animation: _breath,
                  builder: (BuildContext context, Widget? child) => Transform.scale(
                    scale: 1 + 0.035 * _breath.value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.heroInk.withValues(
                          alpha: 0.10 + 0.16 * _breath.value,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: child,
                    ),
                  ),
                  child: pill,
                );
              },
            ),
          ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.text,
    required this.progress,
    required this.p,
    required this.metrics,
  });
  final String text;
  final double progress;
  final IqraPalette p;
  final RingMetrics metrics;

  /// The floor for the ring's count, in sp.
  ///
  /// The count is a number read at arm's length, and the Arabic-Indic pairs
  /// that carry it are one stroke apart: in a 1080-wide capture the count
  /// «٢:٣٩» was read as «٣:٣٩» - twice, by two people, in one evening - and the
  /// digits were right both times. This is a floor, not a design: the ring text
  /// is the theme's titleSmall (13 sp) and no layout change may take it below
  /// this, whatever the ring's diameter becomes.
  static const double minTextSize = 13;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    assert((t.titleSmall?.fontSize ?? 0) >= minTextSize,
        'the ring count must stay at or above $minTextSize sp: below it the '
        'Arabic-Indic digits stop being distinguishable at a glance');
    // 84, not 68: he asked for the ring and its number to read from further
    // away, and the count inside it is the one number on the card that is read
    // at a glance. The card's left column is the flexible one, so the ring
    // grows into the space it does not use.
    // The ring is drawn at the diameter it declares. It used to be a fixed 84
    // box whatever the metrics said, so the card could end up shorter than the
    // circle it was supposed to hold - the ring then read as a badge that had
    // outgrown its card, and a test caught the card at 123 dp holding a 130 dp
    // circle.
    return SizedBox(
      width: metrics.diameter,
      height: metrics.diameter,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _TaperRing(
                progress: progress.clamp(0, 1),
                track: Color.alphaBlend(p.heroInk.withOpacity(0.12), p.heroFill),
                arc: p.heroProgress,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                text,
                style: tabular(
                  t.titleSmall!.copyWith(
                    color: p.heroInk,
                    fontSize: metrics.count,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                Tr.t('متبقية'),
                style: t.labelSmall?.copyWith(
                  color: p.heroMuted,
                  fontSize: metrics.unit,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The ring's form: one arc that swells from a hair at its tail to a head
/// carrying the light at the progress end, over a thin track for the window
/// that is left. The direction of time is read from the shape itself, so no
/// twelve-marker is needed - the thin tail is the start.
///
/// Nothing about the card around it moves: the box stays 68 dp, the arc sits on
/// the same 27.5 dp radius the 68 dp indicator's stroke centre had, and the
/// count and «متبقية» keep their type sizes and positions inside it.
class _TaperRing extends CustomPainter {
  const _TaperRing({
    required this.progress,
    required this.track,
    required this.arc,
  });
  final double progress;
  final Color track;
  final Color arc;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centre = Offset(size.width / 2, size.height / 2);
    final double elapsed = progress.clamp(0.0, 1.0);
    // The arc was drawn in an 84 dp box, and every number below is that
    // drawing's own. Scaling the box scales the drawing with it, so a larger
    // ring is the same ring and not a thicker or thinner one.
    final double k = size.width / 84.0;
    // The circle fills the box it is given. It used to be drawn on the 84 dp
    // design's own 27.5 dp radius and merely scaled, so a 144 dp box carried a
    // 94 dp circle and the count sat in a ring that read as a thin badge: «ما
    // زال المؤشر الذي ينوّر صغيرًا برغم أني قلت لك يكبر ويبقى أوضح» (29
    // December). The radius now takes the box, and the stroke's own half width
    // plus a hair of margin keeps the drawing inside it.
    const double kTail = 1.6;
    const double kHead = 3.4;
    final double strokeMax = (kTail + kHead) * k;
    final double r = size.width / 2 - strokeMax / 2 - 1.0 * k;
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * k
        ..color = track,
    );
    if (elapsed <= 0) return;
    const int slices = 40;
    final double sweep = math.pi * 2 * elapsed;
    for (int i = 0; i < slices; i++) {
      final double t0 = -math.pi / 2 + sweep * (i / slices);
      final double t1 = -math.pi / 2 + sweep * ((i + 1.4) / slices);
      final double f = (i + 0.5) / slices;
      // The frame's ring is a hair that carries the light: pale along the
      // elapsed span, the accent only at the head. A single saturated stroke
      // the whole way round read as a heavy orange band next to it.
      final double w =
          (kTail + kHead * math.pow(f, 0.85).toDouble()) * k;
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: r),
        t0,
        t1 - t0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(track, arc, math.pow(f, 1.6).toDouble())!,
      );
    }
    // The light sits on the arc's own leading tip, not on the angle the sweep
    // nominally ends at. The stroke is drawn as overlapping slices that reach
    // 1.4 slices past the last one, and each slice carries a round cap that
    // reaches half a stroke width further along the path, so the painted end
    // is about six degrees past the sweep's angle at this radius. Placing the
    // dot at the sweep's angle left it sitting behind the line's end, and at a
    // radius larger than the stroke's half width it stood proud of the ring.
    // Now its centre is the painted tip and its edge is the stroke's edge.
    final double headW = (kTail + kHead) * k; // the last slice's width
    final double overshoot = sweep * 0.4 / slices; // the 1.4-slice window
    final double capAngle = (headW / 2) / r; // the round cap, as an angle
    final double tipA = -math.pi / 2 + sweep + overshoot + capAngle;
    final Offset head =
        centre + Offset(math.cos(tipA) * r, math.sin(tipA) * r);
    final double dotR = headW * 0.85;
    canvas.drawCircle(
      head,
      dotR * 2.4,
      Paint()
        ..color = arc.withOpacity(0.40)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dotR * 1.15),
    );
    canvas.drawCircle(head, dotR, Paint()..color = const Color(0xFFFFF1E4));
  }

  @override
  bool shouldRepaint(covariant _TaperRing old) =>
      old.progress != progress || old.arc != arc || old.track != track;
}

/// Five columns: past, current, next.
class PrayerStrip extends StatelessWidget {
  const PrayerStrip({
    super.key,
    required this.times,
    required this.next,
    this.nextAt,
    required this.now,
    this.current,
  });
  final Map<String, DateTime> times;
  final String? current;
  final String next;

  /// The next prayer's own instant, which may be tomorrow's: today's row for
  /// that name is already behind the reader.
  final DateTime? nextAt;

  /// The moment the strip is drawn for, so a row's state is a function of it
  /// rather than of the clock at build time.
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    // A decision, not an accident: the strip is the five prayers. The prayer
    // tab's table is the day and carries six rows, because الشروق ends the
    // dawn window and a man needs to see where fajr stops. Two counts, two
    // questions - "when do I pray" here, "what shape is the day" there - and
    // `prayer_counts_test` holds each to its own number.
    //
    // The list is derived from the enum rather than typed out again, so the
    // names cannot drift from the labels the table uses and sunrise cannot
    // reappear here by a copy-paste.
    final List<PrayerSlot> order =
        PrayerSlot.values.where((PrayerSlot s) => s.isPrayer).toList();
    return IqraCard(
      padding: const EdgeInsets.symmetric(
        vertical: IqraSpace.s3h,
        horizontal: IqraSpace.s2h,
      ),
      child: Row(
        children: order.map((PrayerSlot e) {
          final key = e.key;
          final isNext = next == key;
          // The next prayer is measured from its own instant, which may be
          // tomorrow's: today's row for that name is already behind him.
          final at = isNext && nextAt != null ? nextAt : times[key];
          // A prayer's window runs an hour either side of its adhan: it opens
          // an hour before and closes an hour after. Inside it the column is
          // red whether the prayer is behind him or still coming, because that
          // hour is the one that matters; outside it, the prayer he waits for
          // is the mark, and one whose adhan is behind him is grey.
          final bool inWindow = at != null &&
              !now.isBefore(at.subtract(const Duration(hours: 1))) &&
              now.isBefore(at.add(const Duration(hours: 1)));
          final bool ended = at != null && !inWindow && !now.isBefore(at);
          final bool isCurrent = inWindow || current == key;
          // The same two marks the prayer table uses, from the same two
          // tokens: the current window in currentMark, the next prayer in
          // nextMark. This strip used to paint the next prayer with the brand
          // accent and leave the current window as plain ink, so at this size
          // all five columns read as one navy and the current prayer could not
          // be found at all.
          //
          // Colour is not the only cue, because at 11 sp a colour difference is
          // the first thing to go: the current column carries a dot beside its
          // name, the same mark the table puts on the row it calls «الآن».
          // One column is marked, and it is the one the hero card names: the
          // next prayer. The strip used to paint the open window in a second
          // colour as well, so at 7:18 with «القادمة الظهر» on the card the
          // strip lit «الفجر» and the two disagreed on one screen (owner,
          // 29 December). The window that is open is still said - by the dot
          // beside its name - but not by a colour of its own.
          final Color color = isNext
              ? p.nextMark
              : ended
                  ? p.prayerPast
                  : p.ink;
          final Color nameColor = isNext
              ? p.nextMark
              : ended
                  ? p.prayerPast
                  : p.inkTertiary;
          return Expanded(
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        Tr.t(e.ar),
                        overflow: TextOverflow.clip,
                        maxLines: 1,
                        style: t.labelSmall?.copyWith(
                          color: nameColor,
                          fontWeight:
                              isCurrent || isNext ? FontWeight.w600 : null,
                        ),
                      ),
                    ),
                  ],
                ),
                // The current window used to be marked by a 3 dp dot set in
                // front of the prayer's name. At 11 sp it read as a stray
                // glyph inside the time beside it - he saw «٠ ١١:٥٧ ص» and
                // asked what it was. A short rule under the name says the same
                // thing without ever looking like a character.
                if (isCurrent)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 1),
                    child: Container(
                      width: 14,
                      height: 2,
                      decoration: BoxDecoration(
                        color: p.currentMark,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  at == null
                      ? '—'
                      : fmtTimeZoned(at,
                          latin: Settings.instance.latinDigits),
                  style: tabular(
                    t.titleSmall!.copyWith(
                      color: color,
                      fontSize: 14,
                      fontWeight:
                          isCurrent || isNext ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Set once at app start from Settings, so widgets stay const-friendly.


/// The app's one selectable pill: the shape used for a choice between a few
/// options - morning/evening, the tasbih dhikr, its target, the khatma length.
/// It was a private copy in the adhkar page while three other screens used
/// Material's ChoiceChip, which paints its own check mark and ignores the
/// Midad palette. One control, one look, one tap target.
class IqraPill extends StatelessWidget {
  const IqraPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.stretch = false,
    this.labelKey,
  });

  final String label;

  /// A key on the label itself, for a frame test that measures this pill's
  /// own text among the row's other numbers.
  final Key? labelKey;
  final bool selected;
  final VoidCallback onTap;

  /// True when the pill is placed in a Row inside an Expanded and should fill
  /// the width it is given; false when it sits in a Wrap and sizes to its text.
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
        onTap: onTap,
        // One control in two states, not two widgets that look related. The
        // same height, the same padding, the same corner radius, the same text
        // size and the same weight on both; only the fill and the ink change.
        // He saw the old pair on the phone - «نفس مشكلة الزرارين شكلهم وحش» -
        // and named every difference: the selected one taller, a stadium that
        // read as an egg, a heavier label, a 1.4 dp border against a 1 dp one.
        // The radius is a quarter of the control's own height rather than half
        // of it, which is what turned the filled state into a lozenge.
        child: AnimatedContainer(
          duration: IqraDuration.fast,
          padding: EdgeInsets.symmetric(
            vertical: IqraSpace.s3h,
            horizontal: stretch ? 0 : IqraSpace.s4,
          ),
          // Alignment only when the pill is asked to fill its slot. A Container
          // with an alignment expands to the widest constraint it is given, so
          // a pill in a Wrap took the whole row and every pair of pills stacked
          // as two full-width bars instead of sitting side by side.
          alignment: stretch ? Alignment.center : null,
          decoration: BoxDecoration(
            color: selected ? p.prayerNext : Colors.transparent,
            borderRadius: BorderRadius.circular(IqraRadius.rSm),
            border: Border.all(
              color: selected ? p.prayerNext : p.borderControl,
              width: 1,
            ),
          ),
          child: Text(
            label,
            key: labelKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelLarge?.copyWith(
              color: selected
                  ? Theme.of(context).colorScheme.onPrimary
                  : p.inkSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// The card's motion, and the harness that can swap it.
//
// The shipped card runs B3 (a soft comet tail travelling the arc) with C (the
// card's own light drifting behind everything, six seconds a pass) - the
// owner's pick on 30 December, after seeing B, C, BC, BC2 and BC3 side by side.
// `?motion=` stays for experiments only: `BC`, `BC2`, `D`, or any letter
// combination, and it is read on the web alone.
// ---------------------------------------------------------------------------

String? harnessMotion() =>
    kIsWeb ? Uri.base.queryParameters['motion'] : null;

/// True when the `motion` query names this treatment, so `?motion=BC` asks for
/// B and C together on the same card.
///
/// A trailing `2` asks for the revised treatment: `BC2` is B2 (the smaller,
/// crisper head on the arc) with C on its longer loop, and it stays beside
/// `BC` so the two can be compared frame for frame.
bool harnessHas(String k) {
  final String? m = harnessMotion();
  // No query: this is the shipped card, so B3 and C are on.
  if (m == null) return k == 'B3' || k == 'C';
  final bool v2 = m.endsWith('2');
  final bool v3 = m.endsWith('3');
  switch (k) {
    case 'B':
      return m.contains('B') && !v2 && !v3;
    case 'B2':
      return m.contains('B') && v2;
    case 'B3':
      return m.contains('B') && v3;
    case 'C2':
      return m.contains('C') && v2;
  }
  return m.contains(k);
}

/// The misbaha: eight beads on a loop, a larger imam bead on the side, and its
/// tassel. The owner's pick on 30 December, drawn to his own plate and kept
/// bead for bead - eight beads at radius 1.55, the imam at 2.2, on a 24 grid
/// with the set's 1.6 stroke.
///
/// It replaced the Material glyphs that stood in for it (the quotation marks on
/// the adhkar tab, the dotted disc on the cards): a real bead loop says
/// «مسبحة» where a quotation mark says «words».
class MisbahaIcon extends StatelessWidget {
  const MisbahaIcon({
    super.key,
    required this.size,
    required this.color,
    this.medallion = false,
  });
  final double size;
  final Color color;

  /// The walkthrough's medallion, where the icon is drawn at 60 and not at 23.
  ///
  /// The loop is untouched - the same eight beads and the same imam bead - and
  /// only the tassel changes: a hairline instead of the set's 1.6, longer, and
  /// starting below the imam bead with a gap instead of growing out of it. At
  /// 23 the two touch and read as a bead with a tail, which is right; at 60 the
  /// same drawing reads as one lump, which is not.
  final bool medallion;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MisbahaPainter(color, medallion)),
      );
}

class _MisbahaPainter extends CustomPainter {
  const _MisbahaPainter(this.color, this.medallion);
  final Color color;
  final bool medallion;

  // The plate's own centres, on its 24 grid.
  static const List<List<double>> _beads = <List<double>>[
    <double>[11.00, 3.80], <double>[15.38, 5.62], <double>[17.20, 10.00],
    <double>[15.38, 14.38], <double>[11.00, 16.20], <double>[6.62, 14.38],
    <double>[4.80, 10.00], <double>[6.62, 5.62],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width / 24.0;
    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final Paint line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (medallion ? 1.05 : 1.6) * k
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (final List<double> b in _beads) {
      canvas.drawCircle(Offset(b[0] * k, b[1] * k), 1.55 * k, fill);
    }
    canvas.drawCircle(Offset(18.6 * k, 12.4 * k), 2.2 * k, fill);
    if (medallion) {
      // Clear of the imam bead (its edge sits at 14.6) and longer, so the
      // tassel reads as a cord and not as part of the bead.
      final Path tassel = Path()
        ..moveTo(18.6 * k, 15.4 * k)
        ..cubicTo(18.6 * k, 17.0 * k, 17.3 * k, 17.5 * k, 17.3 * k, 19.0 * k);
      canvas.drawPath(tassel, line);
      canvas.drawLine(
          Offset(17.35 * k, 20.4 * k), Offset(19.3 * k, 20.4 * k), line);
    } else {
      final Path tassel = Path()
        ..moveTo(18.6 * k, 14.6 * k)
        ..cubicTo(18.6 * k, 16.2 * k, 17.2 * k, 16.6 * k, 17.2 * k, 18.0 * k);
      canvas.drawPath(tassel, line);
      canvas.drawLine(
          Offset(17.2 * k, 19.4 * k), Offset(19.1 * k, 19.4 * k), line);
    }
  }

  @override
  bool shouldRepaint(_MisbahaPainter old) =>
      old.color != color || old.medallion != medallion;
}

/// The prayer mark: a mihrab, two nested arches on a floor line. The owner's
/// pick on 30 December from four candidates, and drawn to his own plate.
class MihrabIcon extends StatelessWidget {
  const MihrabIcon({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MihrabPainter(color)),
      );
}

class _MihrabPainter extends CustomPainter {
  const _MihrabPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width / 24.0;
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final Path outer = Path()
      ..moveTo(6 * k, 20 * k)
      ..lineTo(6 * k, 12.8 * k)
      ..arcToPoint(Offset(18 * k, 12.8 * k),
          radius: Radius.circular(6 * k), clockwise: true)
      ..lineTo(18 * k, 20 * k);
    canvas.drawPath(outer, p);
    final Path inner = Path()
      ..moveTo(9.2 * k, 20 * k)
      ..lineTo(9.2 * k, 14 * k)
      ..arcToPoint(Offset(14.8 * k, 14 * k),
          radius: Radius.circular(2.8 * k), clockwise: true)
      ..lineTo(14.8 * k, 20 * k);
    canvas.drawPath(inner, p);
    canvas.drawLine(Offset(4 * k, 20 * k), Offset(20 * k, 20 * k), p);
  }

  @override
  bool shouldRepaint(_MihrabPainter old) => old.color != color;
}

/// The card's own step, applied to both stops of its gradient.
///
/// 0.18 is the owner's pick of 30 December, made from a real-size comparison
/// of the card at 0 / +18 / +25: it is the depth he chose, and it is the only
/// depth the app has. There is no query parameter and no second value.
Color _darken(Color c) => Color.lerp(c, Colors.black, 0.18)!;

class _Loop extends StatefulWidget {
  const _Loop({required this.child, this.seconds = 6});
  final Widget Function(double flow) child;

  /// How long one pass takes. B and C started on the same six seconds, which
  /// made them land together every time and read as one pulse instead of two
  /// independent movements; C now runs long enough to drift out of step.
  final int seconds;
  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (BuildContext context, Widget? _) => widget.child(_c.value),
      );
}

/// A soft sheen walking the ring and a breathing glow at its head.
class RingSheen extends StatelessWidget {
  const RingSheen({super.key, required this.diameter, required this.ink});
  final double diameter;
  final Color ink;

  @override
  Widget build(BuildContext context) => _Loop(
        child: (double flow) => CustomPaint(
          painter: _SheenPainter(flow: flow, ink: ink),
          size: Size(diameter, diameter),
        ),
      );
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter({required this.flow, required this.ink});
  final double flow;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double k = size.width / 84.0;
    final double r = size.width / 2 - (1.6 + 3.4) * k / 2 - 1.0 * k;
    final Rect box = Rect.fromCircle(center: c, radius: r);
    final double start = -math.pi / 2 + flow * 2 * math.pi;
    const double sweep = 0.8;
    canvas.drawArc(
      box,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0 * k
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sweep,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(box),
    );
    final double breath = (math.sin(flow * 2 * math.pi) + 1) / 2;
    final Offset head = Offset(
      c.dx + r * math.cos(start),
      c.dy + r * math.sin(start),
    );
    canvas.drawCircle(
      head,
      (7 + 7 * breath) * k,
      Paint()
        ..color = const Color(0xFFFFF3E6).withValues(alpha: 0.18 + 0.30 * breath)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * k),
    );
  }

  @override
  bool shouldRepaint(_SheenPainter old) => old.flow != flow;
}

/// B2: the same travelling light, sized to the arc instead of to the card.
///
/// The first version drew a glow up to 14k across (k = the ring's own scale,
/// stroke 4k) with an 11k blur, so it read as a spot of light sitting on the
/// screen rather than a highlight riding the ring. The head is now 1.5x the
/// arc's thickness across, sits exactly on the ring's own radius, and keeps a
/// short soft edge instead of a cloud.
class RingSheen2 extends StatelessWidget {
  const RingSheen2({super.key, required this.diameter, required this.ink});
  final double diameter;
  final Color ink;

  @override
  Widget build(BuildContext context) => _Loop(
        child: (double flow) => CustomPaint(
          painter: _SheenPainter2(flow: flow, ink: ink),
          size: Size(diameter, diameter),
        ),
      );
}

class _SheenPainter2 extends CustomPainter {
  const _SheenPainter2({required this.flow, required this.ink});
  final double flow;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double k = size.width / 84.0;
    // The ring's own radius, from _TaperRing: the head cannot sit off the path
    // while it is the same expression.
    final double stroke = 4.0 * k;
    final double r = size.width / 2 - (1.6 + 3.4) * k / 2 - 1.0 * k;
    final Rect box = Rect.fromCircle(center: c, radius: r);
    final double start = -math.pi / 2 + flow * 2 * math.pi;
    const double sweep = 0.42;
    canvas.drawArc(
      box,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sweep,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(box),
    );
    final double breath = (math.sin(flow * 2 * math.pi) + 1) / 2;
    final Offset head = Offset(
      c.dx + r * math.cos(start),
      c.dy + r * math.sin(start),
    );
    // 1.5x the stroke across, so the head is a bead of light on the arc and
    // not a bloom around it.
    final double headR = stroke * 0.75;
    canvas.drawCircle(
      head,
      headR,
      Paint()
        ..color = const Color(0xFFFFF3E6).withValues(alpha: 0.16 + 0.12 * breath)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.9 * k),
    );
  }

  @override
  bool shouldRepaint(_SheenPainter2 old) => old.flow != flow;
}

/// B3: the highlight as a comet tail on the arc, not a bead.
///
/// B2 shrank the glow to a bead, and at that size it read as a second dot
/// beside the ring's own head dot ("البقعة بقت كأنها بقعتين"). This version has
/// no dot of its own at all: a soft streak a sixth of the circle long runs the
/// path, brightest near its leading edge, and one lap takes sixteen seconds so
/// it drifts rather than spins.
class RingSheen3 extends StatelessWidget {
  const RingSheen3({super.key, required this.diameter, required this.ink});
  final double diameter;
  final Color ink;

  @override
  Widget build(BuildContext context) => _Loop(
        seconds: 16,
        child: (double flow) => CustomPaint(
          painter: _SheenPainter3(flow: flow, ink: ink),
          size: Size(diameter, diameter),
        ),
      );
}

class _SheenPainter3 extends CustomPainter {
  const _SheenPainter3({required this.flow, required this.ink});
  final double flow;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double k = size.width / 84.0;
    final double stroke = 4.0 * k;
    final double r = size.width / 2 - (1.6 + 3.4) * k / 2 - 1.0 * k;
    final Rect box = Rect.fromCircle(center: c, radius: r);
    // The owner, 30 December: «اللي بتلف دي بتلفش كامل وبتقف في حتة وبعدها
    // تكمل، المفترض تفضل تلف مالهاش بداية أو نهاية».
    //
    // What was here was one 1.05 rad arc with a gradient that faded to
    // nothing at both of its ends, lapping every 16 s. Two things made it read
    // as a thing that stops: the ends were visible, so the eye saw a head and
    // a tail rather than a turning light; and where the arc crossed the pale
    // elapsed span of the ring the white streak had almost no contrast left
    // against the cream, so it vanished for a while each lap and came back
    // somewhere else.
    //
    // It is now one whole circle of light, three even pulses deep in a
    // gradient that meets itself at the seam, so there is no start and no end
    // to find, and the lap is shorter than a breath.
    final double start = -math.pi / 2 + flow * 2 * math.pi;
    const int pulses = 3;
    final List<Color> colors = <Color>[];
    final List<double> stops = <double>[];
    // The owner, 30 December, after seeing it move: the turning is right but
    // it is too quick and too bright. A lap now takes 16 s and the light is
    // about two thirds of what it was.
    const List<double> shape = <double>[0.0, 0.09, 0.22, 0.40, 0.09];
    for (int i = 0; i <= pulses * shape.length; i++) {
      final double a = shape[i % shape.length];
      colors.add(Colors.white.withValues(alpha: a));
      stops.add(i / (pulses * shape.length));
    }
    // The seam is closed on itself: the last stop is the first one's colour.
    colors[colors.length - 1] = colors[0];
    canvas.drawArc(
      box,
      start,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.1 * k)
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: colors,
          stops: stops,
          transform: GradientRotation(start),
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_SheenPainter3 old) => old.flow != flow;
}

/// The card's own light drifting slowly behind everything.
class CardDrift extends StatelessWidget {
  // The owner, 30 December, after the band was made visible again: the movement
  // is right and it is too quick. One pass takes twenty-two seconds now, about
  // four times the six it had, so the light drifts instead of sweeping.
  const CardDrift({super.key, this.seconds = 22});
  final int seconds;
  @override
  Widget build(BuildContext context) => _Loop(
        seconds: seconds,
        child: (double flow) => CustomPaint(
          painter: _DriftPainter(flow: flow),
          size: Size.infinite,
        ),
      );
}

/// The light that drifts across the card, as a pattern that repeats.
///
/// What was here was one band whose gradient was translated by a whole axis
/// per lap: at the end of the six seconds it was past the bottom-right corner
/// and the next frame put it back above the top-left, so the card's light
/// jumped home (measured on the shipped build: the card's mean brightness fell
/// from 84 to 75 over a lap and jumped straight back to 84).
///
/// The first attempt at a fix spread three bands evenly and lost the movement
/// altogether - the card was evenly lit and nothing appeared to move, which the
/// owner rejected in his own words: «هنا مش باين أي حاجة خالص، ولا باين إن في
/// أي حاجة متحركة أصلاً».
///
/// What it is now is the pattern the fix should have been: two bands, each a
/// narrow soft stripe, spaced half a period apart, and the pair travels exactly
/// one period per lap. The card at the end of a lap is the card at its start,
/// to the pixel, so there is no seam to jump; and because the stripes are
/// narrow and apart there are always one or two of them crossing the card, so
/// the eye sees light moving.
class _DriftPainter extends CustomPainter {
  const _DriftPainter({required this.flow});
  final double flow;

  /// Bands in the pattern. Two: one crossing while the other is on its way in,
  /// with dark card between them, so the movement is visible as movement.
  static const int _bands = 2;


  @override
  void paint(Canvas canvas, Size size) {
    // A band is a stripe with its own soft gradient, and the stripe is what
    // moves. The shader is built on the stripe's own rectangle, so there is no
    // part of the card where the gradient has run out and clamped: that is what
    // drew a hard edge on the first two attempts at this.
    for (int i = 0; i < _bands; i++) {
      final double t = (flow + i / _bands) % 1.0;
      // One period of travel per lap: from fully off the left edge to fully off
      // the right, so the pair is identical at the start and the end of a lap.
      final double cx = (-1.3 + 2.6 * t) * size.width;
      canvas.save();
      canvas.translate(cx, size.height / 2);
      canvas.rotate(-0.5);
      final Rect band = Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.55,
        height: size.height * 3.2,
      );
      canvas.drawRect(
        band,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              Color(0x00FFFFFF),
              Color(0x3DFFFFFF),
              Color(0x00FFFFFF),
            ],
          ).createShader(band),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DriftPainter old) => old.flow != flow;
}

/// Faint dust: a dozen tiny dots drifting up and fading in and out.
class CardDust extends StatelessWidget {
  const CardDust({super.key, required this.ink});
  final Color ink;
  @override
  Widget build(BuildContext context) => _Loop(
        child: (double flow) => CustomPaint(
          painter: _DustPainter(flow: flow, ink: ink),
          size: Size.infinite,
        ),
      );
}

class _DustPainter extends CustomPainter {
  const _DustPainter({required this.flow, required this.ink});
  final double flow;
  final Color ink;

  // Fixed seeds, so the dust is the same dust on every frame and in every
  // capture: no randomness at paint time.
  static const List<double> _x = <double>[
    0.08, 0.17, 0.26, 0.35, 0.44, 0.53, 0.62, 0.71, 0.80, 0.89, 0.13, 0.68,
  ];
  static const List<double> _y = <double>[
    0.15, 0.62, 0.34, 0.78, 0.22, 0.55, 0.86, 0.28, 0.66, 0.44, 0.90, 0.08,
  ];
  static const List<double> _r = <double>[
    2.2, 1.6, 2.6, 1.9, 2.3, 1.5, 2.1, 1.8, 2.4, 1.6, 2.0, 2.5,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _x.length; i++) {
      // Each dot rises a little and breathes; nothing pops.
      final double t = (flow + i * 0.13) % 1.0;
      final double dy = -size.height * 0.10 * t;
      final double fade = math.sin(math.pi * t);
      final Offset p = Offset(
        _x[i] * size.width,
        _y[i] * size.height + dy,
      );
      canvas.drawCircle(
        p,
        _r[i],
        Paint()..color = Colors.white.withValues(alpha: 0.12 + 0.26 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) => old.flow != flow;
}

/// A lavender card with a visible edge: the shape the owner asked for on the
/// guide, the help page and the FAQ (30 December).
///
/// «كروت الدليل تبقى بلون لافندر فاتح، وفيه حدود واضحة حوالين كل كارت عشان
/// متبقاش سايبة على الخلفية. نفس الستايل ينطبق على الوضع الغامق كمان (لافندر
/// غامق مع حدود أوضح).»
///
/// Both tones come from the palette's own primary rather than two hand-picked
/// hexes: the light card is the primary container, the dark one is the dark
/// primary washed onto the surface, and each border is the primary mixed into
/// the card so it reads as a line and not as a shadow.
class HelpCard extends StatelessWidget {
  const HelpCard({
    super.key,
    required this.title,
    required this.preview,
    required this.body,
  });

  final String title;
  final String preview;

  /// The whole explanation, shown in the sheet when the card is tapped.
  final List<String> body;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool night = Theme.of(context).brightness == Brightness.dark;
    final Color bg = night
        ? Color.alphaBlend(cs.primary.withValues(alpha: 0.16), p.surface)
        : cs.primaryContainer;
    final Color edge = night
        ? Color.alphaBlend(cs.primary.withValues(alpha: 0.45), bg)
        : Color.alphaBlend(cs.primary.withValues(alpha: 0.34), bg);
    return Padding(
      padding: const EdgeInsets.only(bottom: IqraSpace.s3),
      child: IqraCard(
        color: bg,
        borderColor: edge,
        onTap: () => showHelpSheet(context, title: title, body: body),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(Tr.t(title), style: t.titleSmall),
            const SizedBox(height: IqraSpace.s1),
            Text(
              Tr.t(preview),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// The explanation behind a [HelpCard], in a sheet rather than in the list:
/// the owner's ruling is that the page stays a list of titles and the words
/// arrive when they are asked for.
Future<void> showHelpSheet(
  BuildContext context, {
  required String title,
  required List<String> body,
}) {
  final TextTheme t = Theme.of(context).textTheme;
  final IqraPalette p = context.midad;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: p.surface,
    builder: (BuildContext ctx) {
      final double maxH = MediaQuery.of(ctx).size.height * 0.8;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            IqraSpace.s6,
            IqraSpace.s1,
            IqraSpace.s6,
            IqraSpace.s7,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(Tr.t(title), style: t.titleMedium),
              const SizedBox(height: IqraSpace.s3),
              for (final String line in body)
                Padding(
                  padding: const EdgeInsets.only(bottom: IqraSpace.s3),
                  child: Text(
                    Tr.t(line),
                    style: t.bodyMedium?.copyWith(height: 1.8),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// A choice of two or more, as one control: a sunken container split into equal
/// segments with the chosen one raised.
///
/// One shape for every such choice in the app, so a person learns it once: the
/// khatma form's method, the language sheet, and anything else that is a pick
/// between a few named things rather than a list of options.
class SegmentChoice<T> extends StatelessWidget {
  const SegmentChoice({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.height = 40,
  });

  /// The value and the word shown for it, in order.
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(IqraRadius.rCard),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < options.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                    end: i == options.length - 1 ? 0 : 4),
                child: Semantics(
                  selected: value == options[i].$1,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    onTap: () => onChanged(options[i].$1),
                    child: Container(
                      height: height,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == options[i].$1
                            ? p.surfaceRaised
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(IqraRadius.rSm),
                        boxShadow: value == options[i].$1
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: p.ink.withValues(alpha: 0.10),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        options[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelLarge?.copyWith(
                          color: value == options[i].$1
                              ? p.ink
                              : p.inkSecondary,
                          fontWeight: value == options[i].$1
                              ? FontWeight.w600
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
