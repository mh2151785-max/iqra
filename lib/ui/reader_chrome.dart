// The reading screen's chrome: two bars that come and go together.
//
// The page keeps the whole screen. Both bars start hidden, one tap toggles both,
// and because they are overlays in a Stack the page underneath keeps exactly the
// bounds it had - nothing is pushed, shrunk or reflowed when the bars appear.
// A swipe and a long press belong to the page and must never toggle the bars, so
// the toggle listens for a tap only: a drag or a long press wins the gesture
// arena and this never fires.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

/// Ink for anything drawn on the reader's paper.
///
/// The reading bars ride over the page, so they belong to the page, not to the
/// app: they take the page tone's own ink. Taking the app theme's ink put light
/// text on a paper page whenever the phone was in dark mode and the reader had
/// chosen paper - the bar was there and unreadable.
Color readerInk(BuildContext context, [double alpha = 1]) {
  final Color ink = context.pageTone.ink;
  return alpha >= 1 ? ink : ink.withValues(alpha: alpha);
}

class ReaderChrome extends StatefulWidget {
  const ReaderChrome({
    super.key,
    required this.child,
    required this.top,
    required this.bottom,
    this.initiallyVisible = false,
    this.barColor,
    this.foreground,
    this.scrimTop,
    this.scrimBottom,
    this.topBackingExtra = 0,
    this.bottomBackingExtra = 0,
    this.onVisibilityChanged,
  });

  /// Told whenever the bars come up or go away. The page needs it: while the
  /// top bar is on screen the page must start under it, or the surah's own head
  /// is drawn behind the bar and cut in half (owner, 29 December: «رأس السورة
  /// مقصوص»); with the bars away the page takes the whole screen.
  final ValueChanged<bool>? onVisibilityChanged;

  /// The strip between the top bar and the page: the bar's colour fading out,
  /// so the bar has no hard edge over the text it covers.
  final Gradient? scrimTop;

  /// The same strip under the bottom bar.
  final Gradient? scrimBottom;

  /// The page itself. Its bounds never change.
  final Widget child;

  /// The two bars, drawn over the page.
  final Widget top;
  final Widget bottom;

  /// A control that floats over the page and must receive its own taps.
  ///
  /// It is placed above the tap layer on purpose. The layer that toggles the
  /// bars covers the whole screen, so a button underneath it never got the tap:
  /// the gesture arena gives the tap to the first recogniser on the hit path,
  /// and the full-screen layer is painted over the page. That is why the
  /// recitation pill only ever raised and lowered the bars - the owner's words
  /// on 27 December: «مبتوجهنيش للصفحه الي التلاوه شغاله فيها وبتفتح البانريني
  /// الي فوق والي تحت». A control that must do one thing lives here.
  final Widget? foreground;


  final bool initiallyVisible;

  /// The colour the bar itself is painted on: the page's own paper, so the bar
  /// reads as a band of the page rather than a card over the words. Solid, not
  /// a gradient - a fade under the bar's own text put the page's words behind
  /// the bar's words.
  final Color? barColor;

  /// How far the opaque backing of each bar reaches past the bar's own edge.
  ///
  /// The page tells the chrome this number so the bar's edge always falls in
  /// the gap between two lines: a bar height that happens to cut a line leaves
  /// a row of glyph tops under it, and no fixed height can avoid that because
  /// the line height follows the text-size setting. The bar is opaque to that
  /// edge, and the page shows again on the other side of the gap - never
  /// through a fade across a line.
  /// How far the opaque backing reaches past the bar's own edge, computed by
  /// the page from where its lines end. The bar's edge then falls in a gap
  /// between two lines instead of across one.
  final double topBackingExtra;
  final double bottomBackingExtra;

  @override
  State<ReaderChrome> createState() => ReaderChromeState();
}

class ReaderChromeState extends State<ReaderChrome> {
  bool _visible = false;

  /// A press held past the long-press deadline is a hold, not a tap.
  ///
  /// The page's own long-press handler normally wins the gesture arena and
  /// this tap never fires - but a page with no handler of its own (a harness,
  /// a page still loading) leaves the tap as the only recogniser, and a hold
  /// then toggled the bars on release. The deadline is a timer, not a clock
  /// reading, so it follows the frame clock the app is drawn on.
  Timer? _holdTimer;
  bool _held = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }


  /// Whether the bars are on screen. Read by tests and by the page.
  bool get visible => _visible;

  void toggle() {
    if (!mounted) return;
    setState(() => _visible = !_visible);
    widget.onVisibilityChanged?.call(_visible);
  }

  /// Brings the bars back without toggling: the recitation flow ends on the
  /// page, and the compact player lives in the bottom bar, so the bars come up
  /// with the jump instead of leaving him on a bare page with no controls.
  void show() {
    if (!mounted || _visible) return;
    setState(() => _visible = true);
    widget.onVisibilityChanged?.call(_visible);
  }

  @override
  void initState() {
    super.initState();
    _visible = widget.initiallyVisible;
    if (_visible) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => widget.onVisibilityChanged?.call(_visible));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        // The page, untouched and in the same slot in both states.
        Positioned.fill(child: widget.child),
        // One tap, anywhere over the page, toggles both bars. Translucent so
        // the page's own hit targets still receive the events they handle.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: (_) {
              _held = false;
              _holdTimer?.cancel();
              _holdTimer = Timer(kLongPressTimeout, () => _held = true);
            },
            onTapCancel: () {
              _holdTimer?.cancel();
              _held = false;
            },
            onTap: () {
              _holdTimer?.cancel();
              if (_held) {
                _held = false;
                return;
              }
              toggle();
            },
            // No long-press recogniser here on purpose. The page's own
            // long-press handler is deeper in the tree, and a long press
            // accepts at its deadline while a tap only fires on release - so
            // holding on a verse opens that verse and never toggles the bars.
            // Registering an empty long press here would win the arena first
            // and swallow it.
            child: const SizedBox.expand(),
          ),
        ),
        if (widget.foreground != null) widget.foreground!,
        _bar(
          visible: _visible,
          alignment: Alignment.topCenter,
          extra: widget.topBackingExtra,
          child: widget.top,
        ),
        _bar(
          visible: _visible,
          alignment: Alignment.bottomCenter,
          extra: widget.bottomBackingExtra,
          child: widget.bottom,
        ),
      ],
    );
  }

  /// The strip between the bar and the page: the bar's colour fading out, so
  /// the bar has no hard edge over the text it covers.
  Widget _fade(Gradient? gradient) => gradient == null
      ? const SizedBox.shrink()
      : SizedBox(
          height: 10,
          child: DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
        );

  /// A bar that slides and fades, and never blocks input: it is IgnorePointer
  /// when hidden, and the animation is short enough to feel like a response
  /// rather than a wait.
  Widget _bar({
    required bool visible,
    required Alignment alignment,
    required Widget child,
    required double extra,
  }) {
    final bool atTop = alignment == Alignment.topCenter;
    return Positioned(
      top: atTop ? 0 : null,
      bottom: atTop ? null : 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          offset: visible
              ? Offset.zero
              : Offset(0, atTop ? -1 : 1),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: visible ? 1 : 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: atTop
                  ? <Widget>[
                      // The bar is the page's own paper, and only its shadow
                      // says where it ends: a colour of its own would be a
                      // band laid over the words («مع تظليله فقط ليرى بالعين»).
                      Container(
                        decoration: BoxDecoration(
                          color: widget.barColor,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withOpacity(0.10),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: child,
                      ),
                      if (extra > 0)
                        Container(
                          key: const ValueKey<String>('chrome-top-opaque'),
                          height: extra,
                          color: widget.barColor,
                        ),
                    ]
                  : <Widget>[
                      if (extra > 0)
                        Container(
                          key: const ValueKey<String>('chrome-bottom-opaque'),
                          height: extra,
                          color: widget.barColor,
                        ),
                      Container(
                        decoration: BoxDecoration(
                          color: widget.barColor,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withOpacity(0.10),
                              blurRadius: 12,
                              offset: const Offset(0, -3),
                            ),
                          ],
                        ),
                        child: child,
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
