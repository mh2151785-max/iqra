// Three previews of one idea: the countdown card and the five prayers as a
// single block. Nothing here is in the app yet - the owner picks one first
// (29 December). Each variant is reachable in the web build through
// `?design=N` (4, 5, 6).
//
// The card is the shipped one, untouched: the countdown ring on the visual
// left with its arc and glowing head, and the prayer block on the visual
// right, right-aligned, in Arabic. Only the five prayers underneath are new -
// they used to be a separate strip below the card, and these three variants
// put them inside the same card in three ways (owner, 30 December).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../data/prayer.dart';

/// The shipped card's own navy, in both themes: the countdown card is a deep
/// plate with white type on it.
const Color _deep = Color(0xFF2E3A69);
const Color _band = Color(0xFF3B4A82);
const Color _accent = Color(0xFFE9A98A);

/// One of the three previews.
class PrayerBlockPreview extends StatefulWidget {
  const PrayerBlockPreview({
    super.key,
    required this.variant,
    required this.times,
    required this.nextKey,
    required this.nextAt,
    required this.nextName,
    required this.nextLabel,
    required this.progress,
    required this.ringText,
    required this.motion,
  });

  /// 4: hairline divider, then the five prayers in a row, the next one in a
  /// soft filled pill.
  /// 5: no divider - the bottom band is one shade lighter and the next one's
  /// pill sits across its edge.
  /// 6: five rounded chips, evenly spaced, the next one filled with the accent
  /// and the rest outlined.
  final int variant;
  final Map<String, DateTime> times;
  final String nextKey;
  final DateTime? nextAt;
  final String nextName;
  final String nextLabel;
  final double progress;
  final String ringText;

  /// Which motion treatment the clip is showing: 'A' the shipped sweep, 'B' a
  /// travelling sheen with a breathing head, 'C' a drifting card gradient.
  final String motion;

  @override
  State<PrayerBlockPreview> createState() => _PrayerBlockPreviewState();
}

class _PrayerBlockPreviewState extends State<PrayerBlockPreview>
    with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  // Slow and even: six seconds a lap, no flashing.
  late final AnimationController _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    _enter.dispose();
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final bool latin = Settings.instance.latinDigits;
    final List<PrayerSlot> order =
        PrayerSlot.values.where((PrayerSlot s) => s.isPrayer).toList();

    final Widget ring = AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        final double k = 1 + 0.025 * _pulse.value;
        return Transform.scale(scale: k, child: child);
      },
      child: AnimatedBuilder(
        animation: _flow,
        builder: (BuildContext context, Widget? child) => _Ring(
          progress: widget.progress,
          text: widget.ringText,
          motion: widget.motion,
          flow: _flow.value,
        ),
      ),
    );

    final DateTime? nextAt = widget.nextAt;
    // The prayer block: right-aligned on the visual right, the ring on the
    // visual left. In a right-to-left row the first child sits on the right.
    final Widget head = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                widget.nextLabel,
                style: t.labelMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.nextName,
                style: t.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                nextAt == null ? '' : fmtTimeZoned(nextAt, latin: latin),
                style: t.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: IqraSpace.s4),
        ring,
      ],
    );

    Widget column(PrayerSlot slot, _Mark mark) {
      final bool isNext = widget.nextKey == slot.key;
      final DateTime? at =
          isNext && nextAt != null ? nextAt : widget.times[slot.key];
      return _Column(
        slot: slot,
        at: at,
        latin: latin,
        mark: isNext ? mark : _Mark.plain,
        isNext: isNext,
        enter: _enter,
        index: order.indexOf(slot),
      );
    }

    final Widget card;
    switch (widget.variant) {
      case 4:
        card = Container(
          decoration: _decoration(_deep),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s4, IqraSpace.s4h, IqraSpace.s4, IqraSpace.s3h),
                child: head,
              ),
              Container(
                height: 1,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(IqraSpace.s2, IqraSpace.s3h,
                    IqraSpace.s2, IqraSpace.s3h),
                child: Row(
                  children: <Widget>[
                    for (final PrayerSlot s in order)
                      Expanded(child: column(s, _Mark.pill)),
                  ],
                ),
              ),
            ],
          ),
        );
        break;
      case 5:
        card = ClipRRect(
          borderRadius: BorderRadius.circular(IqraRadius.rLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                color: _deep,
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s4, IqraSpace.s4h, IqraSpace.s4, IqraSpace.s4),
                child: head,
              ),
              // One shade lighter, and the next one's pill crosses the edge
              // between the two tones.
              Container(
                color: _band,
                padding: const EdgeInsets.fromLTRB(IqraSpace.s2, IqraSpace.s3h,
                    IqraSpace.s2, IqraSpace.s3h),
                child: Row(
                  children: <Widget>[
                    for (final PrayerSlot s in order)
                      Expanded(child: column(s, _Mark.overlap)),
                  ],
                ),
              ),
            ],
          ),
        );
        break;
      default:
        card = Container(
          decoration: _decoration(_deep),
          padding: const EdgeInsets.fromLTRB(
              IqraSpace.s3, IqraSpace.s4h, IqraSpace.s3, IqraSpace.s3h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              head,
              const SizedBox(height: IqraSpace.s3h),
              Row(
                children: <Widget>[
                  for (final PrayerSlot s in order)
                    Expanded(child: column(s, _Mark.chip)),
                ],
              ),
            ],
          ),
        );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
      child: card,
    );
  }

  BoxDecoration _decoration(Color color) {
    if (widget.motion == 'C') {
      // The whole plate drifts: one very slow gradient, no movement on the arc.
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.2 + 1.6 * _flow.value, -1),
          end: Alignment(1, 1.2 - 1.6 * _flow.value),
          colors: const <Color>[Color(0xFF232C52), Color(0xFF46599F)],
        ),
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      );
    }
    return _plain(color);
  }

  BoxDecoration _plain(Color color) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      );
}

/// How a column is marked.
enum _Mark { plain, pill, overlap, chip }

/// One prayer: its name over its time. The next prayer is marked, and the mark
/// is the only difference between it and its neighbours.
class _Column extends StatelessWidget {
  const _Column({
    required this.slot,
    required this.at,
    required this.latin,
    required this.mark,
    required this.isNext,
    required this.enter,
    required this.index,
  });

  final PrayerSlot slot;
  final DateTime? at;
  final bool latin;
  final _Mark mark;
  final bool isNext;
  final Animation<double> enter;
  final int index;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final bool filled = mark == _Mark.chip;
    final Color nameColor = filled
        ? const Color(0xFF1E2748)
        : isNext
            ? Colors.white
            : Colors.white.withValues(alpha: 0.62);
    final Color timeColor = filled
        ? const Color(0xFF1E2748)
        : isNext
            ? Colors.white
            : Colors.white.withValues(alpha: 0.78);

    final Widget body = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          slot.ar,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: t.labelSmall?.copyWith(
            color: nameColor,
            fontSize: 11.5,
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          at == null ? '—' : fmtTimeZoned(at!, latin: latin),
          maxLines: 1,
          style: t.titleSmall?.copyWith(
            color: timeColor,
            fontSize: 13.5,
            fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );

    Widget marked;
    switch (mark) {
      case _Mark.plain:
        marked = Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: body,
        );
        break;
      case _Mark.pill:
      case _Mark.overlap:
        marked = Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: isNext
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: body,
        );
        break;
      case _Mark.chip:
        marked = Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            color: isNext ? _accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isNext
                  ? _accent
                  : Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: body,
        );
        break;
    }

    // The next one's pill sits a little above the band's own edge, so the two
    // tones read as one block rather than two strips.
    if (mark == _Mark.overlap && isNext) {
      marked = Transform.translate(offset: const Offset(0, -5), child: marked);
    }

    return FadeTransition(
      opacity: CurvedAnimation(
        parent: enter,
        curve: Interval(
          (index * 0.08).clamp(0.0, 0.5),
          ((index * 0.08) + 0.5).clamp(0.0, 1.0),
          curve: Curves.easeOut,
        ),
      ),
      child: marked,
    );
  }
}

/// The countdown ring: the day's arc, the glowing head that walks it, and the
/// time left in the middle.
class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.text,
    required this.motion,
    required this.flow,
  });
  final double progress;
  final String text;
  final String motion;
  final double flow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 92,
      child: CustomPaint(
        painter: _ArcPainter(progress: progress, motion: motion, flow: flow),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
              ),
              Text(
                'متبقية',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 9.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.motion,
    required this.flow,
  });
  final double progress;
  final String motion;
  final double flow;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = size.width / 2 - 6;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white.withValues(alpha: 0.20),
    );
    // A minimum sweep, so the head and its glow are always visible: at the
    // start of a window the arc is nearly zero and the card looked like a
    // plain grey circle with no arc at all (owner, 30 December).
    final double sweep =
        math.max(0.10, 2 * math.pi * progress.clamp(0.0, 1.0));
    final Rect box = Rect.fromCircle(center: c, radius: r);
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    if (motion == 'A') {
      // The shipped behaviour: a gradient that runs along the arc as the
      // countdown moves, so the arc reads as a stretch of time, not a bar.
      stroke.shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + sweep,
        colors: const <Color>[
          Color(0x00E9A98A),
          Color(0xFFE9A98A),
          Color(0xFFFFD9C0),
        ],
        stops: <double>[0.0, 0.55, 1.0],
        transform: GradientRotation(-math.pi / 2 + flow * 2 * math.pi * 0.35),
      ).createShader(box);
    } else {
      stroke.color = _accent;
    }
    canvas.drawArc(box, -math.pi / 2, sweep, false, stroke);
    if (motion == 'B') {
      // A short sheen walking the open arc, slow enough to read as light on a
      // surface rather than a progress chase.
      final double sheenSweep = 0.7;
      final double start = -math.pi / 2 + flow * 2 * math.pi;
      final Paint sheen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sheenSweep,
          colors: const <Color>[
            Color(0x00FFFFFF),
            Color(0x99FFF3E6),
            Color(0x00FFFFFF),
          ],
          transform: GradientRotation(0),
        ).createShader(box);
      canvas.drawArc(box, start, sheenSweep, false, sheen);
    }
    final Offset head = Offset(
      c.dx + r * math.cos(-math.pi / 2 + sweep),
      c.dy + r * math.sin(-math.pi / 2 + sweep),
    );
    final double breath =
        motion == 'B' ? (math.sin(flow * 2 * math.pi) + 1) / 2 : 0.5;
    canvas.drawCircle(
      head,
      9 + 8 * breath,
      Paint()
        ..color = const Color(0xFFFFF1E4).withValues(alpha: 0.22 + 0.38 * breath)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(head, 5.5, Paint()..color = const Color(0xFFFFF1E4));
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

/// The preview screen: the block on the app's own background, with a caption
/// that says which design it is. Web only, reached by `?design=N`.
class DesignPreviewPage extends StatelessWidget {
  const DesignPreviewPage({super.key, required this.variant});
  final int variant;

  @override
  Widget build(BuildContext context) {
    final PrayerService pr = PrayerService.instance;
    final ({PrayerSlot slot, DateTime at, bool tomorrow})? next =
        pr.today.isEmpty ? null : pr.next();
    final Map<String, DateTime> times = <String, DateTime>{
      for (final MapEntry<PrayerSlot, DateTime> e in pr.today.entries)
        e.key.key: e.value,
    };
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IqraSpace.s5),
              child: Text(
                'تصميم ${variant - 3}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            PrayerBlockPreview(
              variant: variant,
              times: times,
              nextKey: next?.slot.key ?? '',
              nextAt: next?.at,
              nextName: next == null ? '' : next.slot.ar,
              nextLabel: next?.tomorrow == true ? 'فجر الغد' : 'الصلاة القادمة',
              progress: pr.progress(),
              ringText: fmtRemaining(
                pr.remaining(),
                latin: Settings.instance.latinDigits,
              ),
              motion: Uri.base.queryParameters['motion'] ?? 'A',
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
