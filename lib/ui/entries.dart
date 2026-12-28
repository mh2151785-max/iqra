// What counts as entering the Quran list.
//
// The hub card's rule replays every time he enters the list - his words on 27
// December: «مش كل ما ادخل علي قائمة القرآن». "Entered" is two things, and only
// these two: the Quran tab was selected, or a screen pushed over the list was
// popped back to it. A rebuild, a scroll, a settings change or a tab switch
// inside the page is neither, so the rule never restarts while he is looking at
// it. Because the two events are known in two different places - the shell owns
// the tabs, the list's own route owns the returns - they both report here
// instead of each screen guessing from its own build count.
import 'package:flutter/widgets.dart';

abstract final class QuranEntry {
  /// The Quran tab's position in the shell.
  static const int tabIndex = 2;

  /// Bumped once per entry to the list. The card listens; nothing else does.
  static final ValueNotifier<int> count = ValueNotifier<int>(0);

  /// The tab navigators' observer, so a pop back to the list is seen as an
  /// entry rather than as nothing at all. It lives here so the shell and the
  /// list can share it without importing each other.
  static final RouteObserver<ModalRoute<dynamic>> routes =
      RouteObserver<ModalRoute<dynamic>>();

  static void entered() => count.value++;
}
