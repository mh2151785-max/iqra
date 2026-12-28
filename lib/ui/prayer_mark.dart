// What a prayer is, right now, in one place.
//
// The home strip and the prayer table are two drawings of the same five
// prayers, and they were deciding the same three questions twice: is this
// prayer inside its hour, is it the one he is waiting for, has it gone by. Two
// copies of that logic drifted, and on 27 December the owner caught them
// disagreeing - the strip painting a prayer grey while the table painted the
// same prayer red at the same minute - and said a colour that means two things
// on two screens is a defect.
//
// So the decision lives here once, and both surfaces take its answer. The rules
// are his, given that day: red from one hour before the adhan to one hour
// after, blue for the prayer he is waiting for, grey once the hour is behind
// him, and red outranks blue.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

/// The four states a prayer can be in on a clock.
enum PrayerMark {
  /// Inside the hour around its adhan. Red, and it carries the rule.
  window,

  /// The prayer he is waiting for. Blue, and heavy.
  next,

  /// Its hour is behind him. Grey.
  passed,

  /// Later today, and not yet the one he waits for. Ordinary ink.
  ahead,
}

/// How long before and after the adhan a prayer stays red: one hour each side.
const Duration kPrayerWindow = Duration(hours: 1);

/// The state of one prayer at [now].
///
/// [at] is the prayer's own instant, which may be tomorrow's: after Isha the
/// next prayer is tomorrow's Fajr, and today's row for that name is already
/// behind him. The caller passes the real instant, so being next is never read
/// as having passed.
///
/// [prayer] is false for الشروق, which ends the dawn window rather than
/// beginning one: it has no adhan, so it is never red.
PrayerMark prayerMarkOf({
  required DateTime? at,
  required DateTime now,
  required bool isNext,
  bool prayer = true,
}) {
  if (at == null) return PrayerMark.ahead;
  if (prayer && now.difference(at).abs() <= kPrayerWindow) {
    return PrayerMark.window;
  }
  if (isNext) return PrayerMark.next;
  if (at.isBefore(now)) return PrayerMark.passed;
  return PrayerMark.ahead;
}

/// The ink for a prayer in [mark], for its name and its time alike.
///
/// Past prayers use the palette's own `prayerPast` rather than `inkDisabled`:
/// the disabled grey is 2.48:1 on the card, under the 4.5:1 body text needs,
/// and a passed time is still a time a man reads.
Color prayerInk(IqraPalette p, PrayerMark mark) => switch (mark) {
      PrayerMark.window => p.currentMark,
      PrayerMark.next => p.nextMark,
      PrayerMark.passed => p.prayerPast,
      PrayerMark.ahead => p.ink,
    };

/// Whether the column carries the rule that marks an open window.
bool prayerHasRule(PrayerMark mark) => mark == PrayerMark.window;

/// Whether the prayer's name and time are set heavy. The owner's words on
/// 27 December: the prayer whose turn it is is bold *and* blue, both together.
bool prayerIsHeavy(PrayerMark mark) =>
    mark == PrayerMark.window || mark == PrayerMark.next;
