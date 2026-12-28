// The one way a frame test waits before it takes its shot.
//
// A golden captures whatever is on screen at that moment. `pump` alone runs on
// the fake clock, so no real asynchronous work finishes - a database read, an
// asset load, the verse of the day, the version string - and the shot catches a
// screen that is still filling in. Three frames in this suite were captured
// that way, and two of them blessed the same empty banner block: a plausible
// picture that was simply of the wrong moment, which is worse than a broken one
// because nobody questions it.
//
// Call this immediately before every `matchesGoldenFile`. If a frame genuinely
// has no asynchronous content, the call costs 700 ms and proves it.
import 'package:flutter_test/flutter_test.dart';

Future<void> settleForFrame(WidgetTester tester) async {
  await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)));
  await tester.pump(const Duration(milliseconds: 150));
  await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 150));
}
