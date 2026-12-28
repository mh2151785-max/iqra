// Directional chevrons for a right-to-left app.
//
// Flutter mirrors Icons.chevron_left and Icons.chevron_right when the ambient
// text direction is RTL, so the glyph a reader sees is not the one the code
// names: `Icons.chevron_left` draws as ">" in Arabic. That is how a trailing
// disclosure chevron ended up pointing away from the content, and how the
// reader's two page controls ended up pointing at each other.
//
// Every chevron in the app goes through these two helpers. The glyph is picked
// from the ambient direction and pinned inside an LTR scope so nothing mirrors
// it a second time.
//
// chevronForward points the way reading moves on - leftwards in Arabic. It is
// the disclosure chevron at the trailing edge of a row, and the "next page"
// control. chevronBackward points the other way: "previous page".
import 'package:flutter/material.dart';

Widget _pinned(IconData icon, double size, Color? color) => Directionality(
      textDirection: TextDirection.ltr,
      child: Icon(icon, size: size, color: color),
    );

Widget chevronForward(BuildContext context, {double size = 20, Color? color}) {
  final bool rtl = Directionality.of(context) == TextDirection.rtl;
  return _pinned(rtl ? Icons.chevron_left : Icons.chevron_right, size, color);
}

Widget chevronBackward(BuildContext context, {double size = 20, Color? color}) {
  final bool rtl = Directionality.of(context) == TextDirection.rtl;
  return _pinned(rtl ? Icons.chevron_right : Icons.chevron_left, size, color);
}

/// The recitation's skip controls. The glyph has to follow the position, not
/// the widget's name: forward through the text moves leftwards in Arabic, so
/// the control that sits on the left draws a left-pointing glyph. Flutter does
/// not mirror skip_previous/skip_next, so the choice is made here and pinned.
Widget skipForward(BuildContext context, {double size = 24, Color? color}) {
  final bool rtl = Directionality.of(context) == TextDirection.rtl;
  return _pinned(rtl ? Icons.skip_previous : Icons.skip_next, size, color);
}

Widget skipBackward(BuildContext context, {double size = 24, Color? color}) {
  final bool rtl = Directionality.of(context) == TextDirection.rtl;
  return _pinned(rtl ? Icons.skip_next : Icons.skip_previous, size, color);
}
