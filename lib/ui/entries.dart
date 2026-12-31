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

/// The observer the qibla screen subscribes to, so it knows when another screen
/// is pushed over it and when it is back on top.
///
/// It is attached to the root navigator and to each tab's navigator, because a
/// screen can be covered from either side: the mushaf reader is pushed on the
/// root navigator, above the whole shell, while the qibla itself lives in the
/// prayer tab's own stack.
abstract final class PlaceRoutes {
  /// The root navigator's observer. The mushaf reader is pushed there, above the
  /// whole shell.
  static final RouteObserver<ModalRoute<dynamic>> root =
      RouteObserver<ModalRoute<dynamic>>();

  /// One observer per tab navigator. A NavigatorObserver may be attached to a
  /// single navigator - Flutter asserts `observer.navigator == null` otherwise -
  /// so the five tabs cannot share one instance.
  static final List<RouteObserver<ModalRoute<dynamic>>> tabs =
      List<RouteObserver<ModalRoute<dynamic>>>.generate(
          5, (_) => RouteObserver<ModalRoute<dynamic>>());

  /// Every observer a screen may need to hear from. A route only ever belongs to
  /// one navigator, so subscribing to all of them costs a map entry each and
  /// fires from the one that owns it.
  static List<RouteObserver<ModalRoute<dynamic>>> get all =>
      <RouteObserver<ModalRoute<dynamic>>>[root, ...tabs];
}
