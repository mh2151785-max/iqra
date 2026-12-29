// Three previews of one idea: the countdown card and the five times as a
// single block. Nothing here is in the app yet - the owner picks one first
// (29 December: «اعمل ٣ تصاميم مختلفة ... متـنفّذش أي واحد منهم قبل ما محمد
// يختار»). Each variant is reachable in the web build through `?design=N`.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../data/prayer.dart';

/// One of the three previews.
class PrayerBlockPreview extends StatefulWidget {
  const PrayerBlockPreview({
    super.key,
    required this.variant,
    required this.now,
    required this.times,
    required this.nextKey,
    required this.nextAt,
    required this.nextName,
    required this.progress,
    required this.ringText,
  });

  /// 1: the ring and the next prayer stacked, a hairline, the times.
  /// 2: the ring beside the next prayer in one row, the times under them.
  /// 3: the same arrangement on two tones of one card, no hairline.
  final int variant;
  final DateTime now;
  final Map<String, DateTime> times;
  final String nextKey;
  final DateTime? nextAt;
  final String nextName;
  final double progress;
  final String ringText;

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

  @override
  void dispose() {
    _pulse.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    // The shipped card's own navy, in both themes: the countdown card is a
    // deep plate with white type on it, and taking the theme's primary made it
    // a pale lavender with white letters on top (29 December).
    const Color deep = Color(0xFF2E3A69);
    const Color shallow = Color(0xFF5A6CA6);
    final List<PrayerSlot> order =
        PrayerSlot.values.where((PrayerSlot s) => s.isPrayer).toList();

    final Widget ring = _AnimatedRing(
      progress: widget.progress,
      text: widget.ringText,
    );

    final Widget next = Column(
      crossAxisAlignment: widget.variant == 1
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'الصلاة القادمة',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          widget.nextName,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 26,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          widget.nextAt == null
              ? ''
              : fmtTimeZoned(widget.nextAt!,
                  latin: Settings.instance.latinDigits),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
        ),
      ],
    );

    final Widget times = Row(
      children: <Widget>[
        for (int i = 0; i < order.length; i++)
          Expanded(
            child: _Column(
              slot: order[i],
              at: order[i].key == widget.nextKey && widget.nextAt != null
                  ? widget.nextAt
                  : widget.times[order[i].key],
              isNext: order[i].key == widget.nextKey,
              index: i,
              enter: _enter,
              pulse: _pulse,
            ),
          ),
      ],
    );

    final Widget card;
    if (widget.variant == 1) {
      card = _Card(
        color: deep,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IqraSpace.s5),
              child: Column(
                children: <Widget>[ring, const SizedBox(height: 12), next],
              ),
            ),
            Container(
              height: 1,
              color: Colors.white.withValues(alpha: 0.14),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IqraSpace.s4h),
              child: times,
            ),
          ],
        ),
      );
    } else if (widget.variant == 2) {
      card = _Card(
        color: deep,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  IqraSpace.s4, IqraSpace.s5, IqraSpace.s4, IqraSpace.s4h),
              child: Row(
                children: <Widget>[
                  ring,
                  const SizedBox(width: IqraSpace.s4),
                  Expanded(child: next),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  IqraSpace.s2h, 0, IqraSpace.s2h, IqraSpace.s4h),
              child: times,
            ),
          ],
        ),
      );
    } else {
      card = ClipRRect(
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
        child: Column(
          children: <Widget>[
            Container(
              color: deep,
              padding: const EdgeInsets.fromLTRB(
                  IqraSpace.s4, IqraSpace.s5, IqraSpace.s4, IqraSpace.s4h),
              child: Row(
                children: <Widget>[
                  ring,
                  const SizedBox(width: IqraSpace.s4),
                  Expanded(child: next),
                ],
              ),
            ),
            Container(
              color: shallow,
              padding: const EdgeInsets.symmetric(
                  vertical: IqraSpace.s4h, horizontal: IqraSpace.s2h),
              child: times,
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
}

class _Card extends StatelessWidget {
  const _Card({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// One prayer: its name over its time, the next one in a capsule that breathes.
class _Column extends StatelessWidget {
  const _Column({
    required this.slot,
    required this.at,
    required this.isNext,
    required this.index,
    required this.enter,
    required this.pulse,
  });

  final PrayerSlot slot;
  final DateTime? at;
  final bool isNext;
  final int index;
  final AnimationController enter;
  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final double start = (index * 0.10).clamp(0.0, 0.6);
    final Animation<double> fade = CurvedAnimation(
      parent: enter,
      curve: Interval(start, math.min(1.0, start + 0.4),
          curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(fade),
        child: ScaleTransition(
          scale: isNext
              ? Tween<double>(begin: 1.0, end: 1.03).animate(
                  CurvedAnimation(parent: pulse, curve: Curves.easeInOut))
              : const AlwaysStoppedAnimation<double>(1),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: isNext
                ? BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55), width: 1),
                  )
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  slot.ar,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: t.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: isNext ? 1 : 0.78),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  at == null
                      ? '—'
                      : fmtTimeZoned(at!,
                          latin: Settings.instance.latinDigits),
                  maxLines: 1,
                  style: t.titleSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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

/// The arc, drawn from nothing to the prayer's own progress on open.
class _AnimatedRing extends StatelessWidget {
  const _AnimatedRing({required this.progress, required this.text});
  final double progress;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double v, Widget? _) {
          return CustomPaint(
            painter: _ArcPainter(v),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    text,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                  ),
                  Text(
                    'متبقية',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = size.width / 2 - 5;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    final double sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE9A98A),
    );
    final Offset head = Offset(
      c.dx + r * math.cos(-math.pi / 2 + sweep),
      c.dy + r * math.sin(-math.pi / 2 + sweep),
    );
    canvas.drawCircle(
      head,
      6,
      Paint()..color = const Color(0xFFFFF1E4),
    );
    canvas.drawCircle(
      head,
      11,
      Paint()
        ..color = const Color(0xFFFFF1E4).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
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
    final DateTime now = PrayerService.clock();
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
                'تصميم ${variant}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            PrayerBlockPreview(
              variant: variant,
              now: now,
              times: times,
              nextKey: next?.slot.key ?? '',
              nextAt: next?.at,
              nextName: next == null ? '' : next.slot.ar,
              progress: pr.progress(),
              ringText: fmtRemaining(pr.remaining(),
                  latin: Settings.instance.latinDigits),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
