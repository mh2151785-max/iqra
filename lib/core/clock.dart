// The app's one clock. Everything that asks "what time is it?" asks here, so a
// harness can pin the moment and every screen - the home card, the strip, the
// prayer table, the daily verse - answers for that same minute instead of
// reading the device clock behind each other's backs (owner, 29 December: the
// card said 5:18 and the strip said 5:17 for the same Fajr).
//
// The seam is a plain function so nothing in `core` has to import the prayer
// service to read the time, and the prayer service reads the same function.
DateTime Function() appClock = DateTime.now;

DateTime appNow() => appClock();

/// Test hook: pins the clock at [at] until the process ends.
void pinAppClock(DateTime at) {
  appClock = () => at;
}
