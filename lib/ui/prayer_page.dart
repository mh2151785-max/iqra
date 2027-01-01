// Prayer: times, location, calculation method, alert settings, qibla.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/geomagnetic.dart';
import '../core/haptics.dart';
import '../core/place.dart';
import '../core/time_zone.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/notifications.dart';
import '../data/params_doc.dart';
import '../data/daily_message.dart' show slotFor, slotTitle;
import '../data/prayer.dart';
import 'home_ayah_card.dart';
import 'salawat_design.dart';
import 'widgets.dart';
import 'direction.dart';
import 'entries.dart';
import '../core/clock.dart';

class PrayerPage extends StatelessWidget {
  const PrayerPage({super.key});

  /// The twilight angles actually in force, so a minute that looks wrong can be
  /// traced to the parameters on the device instead of to a guess.
  static String _anglesLabel() {
    final d = ParamsService.instance.current;
    final s = Settings.instance;
    // The one decimal formatter: the hand-written copy here converted the
    // separator to «٫» and left the digits Latin, which is the mixed line he
    // reported.
    String angle(double v) => fmtDecimal(v, latin: s.latinDigits);
    return '${angle(d.fajrAngle)} / ${angle(d.ishaAngle)}';
  }

  /// One line under the table that says what the alerts are actually doing:
  /// allowed or not, how many the system holds, and when the next one fires.

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        PrayerService.instance,
        Settings.instance,
        PrayerNotifications.instance,
      ]),
      builder: (context, _) {
        final s = Settings.instance;
        final pr = PrayerService.instance;
        final latin = s.latinDigits;
        final next = pr.today.isEmpty ? null : pr.next();
        final current = pr.current();
        final modes = s.adhanModes;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            children: <Widget>[
              Row(
                children: <Widget>[
                  // The title alone. The tune icon here opened the very same
                  // «إعدادات المواقيت» the «طريقة الحساب» card at the foot of
                  // the page opens, so it was a second way into one screen in
                  // the one place the eye lands first (owner, 31 December).
                  Text(Tr.t('الصلاة'), style: t.displaySmall),
                  const Spacer(),
                ],
              ),
              InkWell(
                onTap: () => _push(context, const LocationPage()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: IqraSpace.s2),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: p.inkSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        Tr.t('{city}، {country}', <String, String>{
                          'city': s.cityNameLocalized,
                          'country': s.cityCountryLocalized,
                        }),
                        style: t.labelLarge,
                      ),
                      const Icon(Icons.keyboard_arrow_down, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: IqraSpace.s3),
              PrayerHero(
                label: Tr.t(next?.tomorrow == true ? 'فجر الغد' : 'الصلاة القادمة'),
                name: next == null ? '' : Tr.t(next.slot.ar),
                timeText: next == null
                    ? ''
                    : fmtTimeZoned(next.at, latin: latin),
                ringText: fmtRemaining(pr.remaining(), latin: latin),
                progress: pr.progress(),
                onTap: () => _push(context, const AlertsPage()),
                emptyMessage: next == null ? 'لم يُحدَّد الموقع' : null,
                onEmptyAction: () => _push(context, const LocationPage()),
                errorMessage: pr.error == null ? null : 'تعذّر حساب المواقيت',
                onErrorAction: () => _push(context, const CalculationPage()),
              ),
              const SizedBox(height: IqraSpace.s3),
              // The strip that sets all five at once, the way the shipped
              // table does: one row of choices above a table of six rows, so
              // changing every prayer is one tap instead of five.
              const _BulkModesStrip(),
              // The strip sat flush on the table below it: no gap at all
              // between a control row and the card it governs (1 January).
              // Twelve, not eight: measured, the step held at 8.00 dp at every
              // text scale, which is correct but reads tighter as the rows
              // around it grow. The gap is not text, so it does not scale; it
              // just needs to be big enough that the eye reads it at 1.4.
              const SizedBox(height: IqraSpace.s4),
              IqraCard(
                // Ten, not fourteen: the three fixed columns and the name need
                // the width more than the card needs the inset, and at fourteen
                // the name column came to 34.8dp, which cut three of the six
                // names.
                padding: const EdgeInsets.symmetric(
                  horizontal: IqraSpace.s3h,
                  vertical: IqraSpace.s1,
                ),
                child: _PrayerTable(
                  armed:
                      PrayerNotifications.instance.notificationsAllowed,
                  onMode: (PrayerSlot slot, AdhanMode m) async {
                    final n = PrayerNotifications.instance;
                    // Without the notification permission an alarm cannot fire
                    // at all, so choosing أذان goes to the one place that can
                    // ask for it.
                    if (m == AdhanMode.adhan && !n.notificationsAllowed) {
                      _push(context, const AlertsPage());
                      return;
                    }
                    await s.setAdhanMode(slot.key, m);
                    await n.reschedule();
                  },
                  entries: <_PrayerEntry>[
                    for (final slot in PrayerSlot.values)
                      _PrayerEntry(
                        slot: slot,
                        // One prayer, one time. After Isha the hero and the
                        // alerts line name tomorrow's Fajr, so the row must
                        // show tomorrow's value too: it used to print today's,
                        // a minute or two apart, and the screen contradicted
                        // itself. The row does not say «غدًا» - the hero does
                        // that, and the row already says «لاحقًا».
                        at: (next?.slot == slot && (next?.tomorrow ?? false))
                            ? (pr.tomorrow[slot] ?? pr.today[slot])
                            : pr.today[slot],
                        isCurrent: current == slot,
                        isNext: next?.slot == slot,
                        nextTomorrow:
                            next?.slot == slot && (next?.tomorrow ?? false),
                        mode: modes[slot.key] ?? AdhanMode.vibrate,
                      ),
                  ],
                ),
              ),
              // The muezzin chooser used to sit here as a second, collapsed
              // copy of the one inside التنبيهات والأذان - three places
              // governing the adhan on one tab, which he called duplication and
              // was right about. The top card is now the single entry: it opens
              // AlertsPage, and AlertsPage already carries the full chooser
              // with the four recordings and the preview. Nothing was reachable
              // only from here.
              // The prayer's own ayah card is gone from this page: it is the
              // same card the home screen carries, from the same source, and
              // the owner read the second copy as a duplicate. Home owns it.
              const SizedBox(height: IqraSpace.s2),
              IqraCard(
                onTap: () => _push(context, const QiblaPage()),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.accentContainer,
                        borderRadius: BorderRadius.circular(IqraRadius.rCard),
                      ),
                      child: Icon(
                        Icons.explore_outlined,
                        color: p.onAccentContainer,
                      ),
                    ),
                    const SizedBox(width: IqraSpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(Tr.t('القبلة'), style: t.titleLarge),
                          Text(
                            Tr.t('{d} من الشمال | {c}', <String, String>{
                              'd': degrees(qiblaBearing(s.lat, s.lng).round(),
                                  latin: s.latinDigits),
                              'c': s.cityNameLocalized,
                            }),
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    chevronForward(context, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: IqraSpace.s2),
              IqraCard(
                onTap: () => _push(context, const CalculationPage()),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.surfaceSunken,
                        borderRadius: BorderRadius.circular(IqraRadius.rCard),
                      ),
                      child: MihrabIcon(size: 24, color: p.prayerNext),
                    ),
                    const SizedBox(width: IqraSpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(Tr.t('طريقة الحساب'), style: t.bodyLarge),
                          Text(
                            Tr.t(kMethods[s.method] ?? s.method),
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    chevronForward(context, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: IqraSpace.s2),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  IqraSpace.s2,
                  IqraSpace.s4,
                  IqraSpace.s2,
                  IqraSpace.s0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.place_outlined, size: 18, color: p.inkTertiary),
                    const SizedBox(width: IqraSpace.s3),
                    Expanded(
                      // The method the times were actually computed with, named
                      // from the same map the settings row and the settings
                      // screen read. This line named the Egyptian Authority
                      // whatever he chose (audit, 31 December).
                      child: Text(
                        Tr.t('المواقيت محسوبة على طريقة {m} لموقع المدينة المختارة.',
                            <String, String>{
                              'm': Tr.t(kMethods[s.method] ?? s.method),
                            }),
                        style: t.bodySmall?.copyWith(height: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
              // The alerts card and its footnote are gone from this page: the
              // owner's ruling is that those settings live in «المزيد» alone,
              // and a second door to the same settings is a duplicate he has to
              // read past every time he opens the prayer tab.
              const SizedBox(height: IqraSpace.s6),
            ],
          ),
        );
      },
    );
  }

  static Future<void> _push(BuildContext context, Widget page) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

/// The shipped screen's maroon for the prayer that is coming: the name, the
/// time and the state word of the one row that is less than an hour away.
/// The palette's warning is an amber, and beside the gold «تكبير» pill on the
/// same screen it read as a second accent rather than as a warning.
const Color _kImminent = Color(0xFF8B2E1F);

/// The row's fixed measures, in dp. The time column and the chips are widths,
/// not minimums: the point of them is that all six rows line up, and a column
/// that grows with its content lines up only when the content happens to be
/// the same length. The name takes what is left and ellipsises.
/// The gold of the chosen row's speaker in the shipped panel: the app's own
/// mark colour, sampled off the owner's screenshot. It is an icon, so it needs
/// 3:1 against the lavender wash (#E2E4F6) and this value measures 3.1:1.
const Color _kPanelGold = Color(0xFFA87B12);

const double _kTimeColumn = 56;

/// The mode control's own size. It is a capsule, not a rounded rectangle: the
/// radius is half its height, which is what the owner asked for on 29 December
/// («كبسولة بيضاوية، radius = نصف الارتفاع»). Measured off his own frame at
/// 1.513 px/dp: 99 x 33 dp, the chevron's disc 20 dp inside it.
const double _kChipWidth = 99;
const double _kChipHeight = 33;

/// One row of the day's table: the prayer, its time, and the three chips.
class _PrayerEntry {
  const _PrayerEntry({
    required this.slot,
    required this.at,
    required this.isCurrent,
    required this.isNext,
    required this.nextTomorrow,
    required this.mode,
  });
  final PrayerSlot slot;
  final DateTime? at;
  final bool isCurrent;
  final bool isNext;
  final bool nextTomorrow;
  final AdhanMode mode;
}

/// The day's six rows, in the order the day runs: five prayers and الشروق,
/// which ends the dawn window rather than opening one of its own.
class _PrayerTable extends StatelessWidget {
  const _PrayerTable({
    required this.entries,
    required this.armed,
    this.onMode,
  });
  final List<_PrayerEntry> entries;
  final bool armed;
  final void Function(PrayerSlot slot, AdhanMode mode)? onMode;

  @override
  Widget build(BuildContext context) {
    final int currentIndex = entries.indexWhere((_PrayerEntry e) => e.isCurrent);

    // Which row takes the navy: the prayer after the red one when there is a
    // red one, and otherwise the next prayer itself.
    final DateTime now = PrayerService.instance.now;
    int redIndex = -1;
    for (int i = 0; i < entries.length; i++) {
      final _PrayerEntry e = entries[i];
      if (!e.slot.isPrayer || e.at == null) continue;
      final Duration d = now.difference(e.at!);
      if (d >= const Duration(minutes: -60) && d <= const Duration(minutes: 60)) {
        redIndex = i;
      }
    }
    final int blueIndex = redIndex >= 0 && redIndex + 1 < entries.length
        ? redIndex + 1
        : entries.indexWhere((_PrayerEntry e) => e.isNext);

    /// When this row's own window closes: the next slot's time, because a
    /// prayer's window ends where the following one begins. الشروق is the end
    /// of the dawn window itself, so its own time closes it.
    DateTime? closes(int i) {
      final _PrayerEntry e = entries[i];
      if (e.slot == PrayerSlot.sunrise) return e.at;
      if (i + 1 < entries.length) return entries[i + 1].at;
      return null;
    }
    return ValueListenableBuilder<PrayerSlot?>(
      valueListenable: _openModeRow,
      builder: (BuildContext context, PrayerSlot? openSlot, Widget? _) =>
          Column(
      children: <Widget>[
        for (int i = 0; i < entries.length; i++)
          Column(
            children: <Widget>[
          _PrayerRow(
            slot: entries[i].slot,
            at: entries[i].at,
            isCurrent: entries[i].isCurrent,
            isNext: entries[i].isNext,
            blue: i == blueIndex,
            nextTomorrow: entries[i].nextTomorrow,
            mode: entries[i].mode,
            armed: armed,
            // Ended means its window is behind the clock, not that its adhan
            // time is: at 12:30 the dhuhr row is the live one even though its
            // adhan was at 11:50, because its window runs until asr. Deciding
            // on the adhan time dimmed the prayer in progress.
            passed: closes(i) != null &&
                closes(i)!.isBefore(PrayerService.instance.now) &&
                !entries[i].isNext,
            onMode: onMode == null
                ? null
                : (AdhanMode m) => onMode!(entries[i].slot, m),
            open: openSlot == entries[i].slot,
            onToggle: onMode == null
                ? null
                : () => _openModeRow.value =
                    openSlot == entries[i].slot ? null : entries[i].slot,
          ),
          // The panel belongs to the card, not to a layer over it: full width,
          // under the row it came from, and everything below moves down.
          if (openSlot == entries[i].slot && onMode != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _ModePanel(
                current: entries[i].mode,
                onPicked: (AdhanMode m) {
                  onMode!(entries[i].slot, m);
                  _openModeRow.value = null;
                },
                armed: armed,
                dimmed: false,
              ),
            ),
            ],
          ),
      ],
          ),
    );
  }
}

/// Which row's mode panel is open. One at a time: opening another closes the
/// first, and the table keeps its height to one panel.
final ValueNotifier<PrayerSlot?> _openModeRow =
    ValueNotifier<PrayerSlot?>(null);

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.slot,
    required this.at,
    required this.isCurrent,
    required this.isNext,
    required this.blue,
    required this.nextTomorrow,
    required this.mode,
    this.onMode,
    this.open = false,
    this.onToggle,
    this.armed = true,
    this.passed = false,
  });

  /// Whether this prayer's window is behind the reader: the whole row greys,
  /// the chips included, because an ended row that still looks live is a
  /// control he will press for nothing.
  final bool passed;
  final PrayerSlot slot;
  final DateTime? at;
  final bool isCurrent;

  final bool isNext;

  /// Whether the row takes the navy next-prayer colour. Usually the same row
  /// as [isNext], but not while the imminent row is inside its red hour: then
  /// the navy belongs to the prayer after it.
  final bool blue;
  final bool nextTomorrow;
  final AdhanMode mode;
  final ValueChanged<AdhanMode>? onMode;

  /// Whether this row's mode panel is the one open under it.
  final bool open;
  final VoidCallback? onToggle;

  /// Whether the chosen mode can fire tonight; false while notifications are
  /// not allowed, when every alarm on this screen is dropped by the system.
  final bool armed;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    // One mark in the table, and it is the bar: no colour for "this window is
    // running", because a colour with no legend is a word the person has to be
    // taught. The hero above already says which prayer is next and how long is
    // left, which is the only part he can act on.
    // The next prayer takes the row mark, not the brand accent: #2E3478 on the
    // ordinary row ink #14172B is 1.58:1 - the same colour twice at reading
    // size, which is what he circled. The mark is its own token so repainting
    // the prayer table cannot repaint every screen that borrows the accent.
    // The hour the row is live in: from an hour before the adhan until an
    // hour after it. Inside that band the name and the time go red and the
    // state word says which side of the adhan it is; outside it, the row is
    // the ordinary ink, or grey once its window is behind the clock.
    final DateTime now = PrayerService.instance.now;
    final Duration? fromAdhan = at == null ? null : now.difference(at!);
    final bool inRedBand = slot.isPrayer &&
        fromAdhan != null &&
        fromAdhan >= const Duration(minutes: -60) &&
        fromAdhan <= const Duration(minutes: 60);
    final bool beforeAdhan = inRedBand && fromAdhan!.isNegative;
    final bool atAdhan = fromAdhan != null &&
        !fromAdhan.isNegative &&
        fromAdhan < const Duration(minutes: 10);

    // Past the red hour the row is over, whatever the window says: the shipped
    // table greys a prayer an hour after its adhan, and the window's own end
    // (the next prayer's time) left asr reading «لاحقًا» at 4:41 with its adhan
    // at 2:44.
    final bool ended = slot.isPrayer &&
        fromAdhan != null &&
        fromAdhan > const Duration(minutes: 60);

    final color = inRedBand
        ? _kImminent
        : ended
        ? p.inkTertiary
        : blue
        ? p.nextMark
        : slot.isPrayer
        ? p.ink
        : p.inkTertiary;

    // The columns grow with the system font scale, so a larger setting makes
    // the row taller rather than cutting a time.
    final double k = MediaQuery.textScalerOf(context).scale(1.0);

    // The current prayer says so in words, because a colour with no legend is
    // a word the person has to be taught. It sits on the name's own line, so it
    // cannot change the row's height - which is the defect he reported.
    // The row's state, in words, on its own line under the name: «لاحقًا»
    // while the prayer is still ahead, «انتهى» once its window is behind the
    // clock. One dropdown pill replaced the three chips, so the state has to
    // be said somewhere, and this is where the shipped design puts it.
    // One state per row, and it is one word. The row used to say «• الآن» on
    // the name's line and «لاحقًا» under it at the same time, which is two
    // answers to one question. The order is the clock's: the window that is
    // open, then the one that is over, then the one still ahead.
    final String statusWord = slot == PrayerSlot.sunrise
        ? Tr.t(passed ? 'انتهى وقت الفجر' : 'ينتهي وقت الفجر')
        : inRedBand && !beforeAdhan
        ? Tr.t('الآن')
        : beforeAdhan
        ? Tr.t('لاحقًا.')
        : ended
        ? Tr.t('انتهى')
        : Tr.t('لاحقًا');

    final Widget nameLine = Row(
      children: <Widget>[
        Flexible(
          child: Text(
      key: ValueKey<String>('prayer-name-${slot.name}'),
      // The prayer's name is chrome, not content: it is translated with the
      // rest of the screen. The surah names in the reader are not, and never
      // pass through here.
      Tr.t(slot.ar),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      // The next prayer is named in the accent colour and a little heavier,
      // and marked by the bar at the row's leading edge. No word: a word here
      // took its width out of the mode chips, which are the only thing in the
      // row a person taps.
      style: t.bodyLarge?.copyWith(
        color: color,
        fontWeight: isNext ? FontWeight.w600 : null,
      ),
          ),
        ),
      ],
    );

    final Widget nameText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        nameLine,
        const SizedBox(height: 2),
        Text(
          statusWord,
          key: ValueKey<String>('prayer-status-${slot.name}'),
          // As many lines as it takes. «ينتهي وقت الفجر» is the longest state
          // word in the table and at 1.3 the column is narrower than it is, so
          // a cap of two lines still cut the word («ينتهي وقت» + nothing). The
          // row grows instead: a taller row with the whole sentence beats a
          // tidy row with half of it.
          softWrap: true,
          style: t.labelSmall?.copyWith(
            fontSize: 11,
            height: 1.1,
            // The shipped table puts the red on one word only: the state of
            // the prayer that is coming, beside its blue name. An ended row is
            // grey, and a window that is actually open says «الآن» in the same
            // red because that is the same sentence, sooner.
            color: inRedBand ? _kImminent : p.inkTertiary,
            fontWeight:
                (isNext || isCurrent || inRedBand) ? FontWeight.w600 : null,
          ),
        ),
      ],
    );

    // One text, right-aligned in a column of one width: «٥:١٧ ص» and «١١:٥٨ ص»
    // end on the same edge and the letters follow the digits with the space
    // the string itself carries. Two slots of one width split it in two and
    // left a hole between the digits and the letter, which the owner called
    // out on 29 December, 22:00.
    final String fullTime = at == null
        ? '—'
        : fmtTimeZoned(
            at!,
            latin: Settings.instance.latinDigits,
            // الشروق ends the dawn window; every other row begins one.
            entry: slot != PrayerSlot.sunrise,
          );
    final TextStyle timeStyle = tabular(t.bodyLarge!.copyWith(color: color));
    final Widget timeText = Text(
      fullTime,
      key: ValueKey<String>('prayer-time-${slot.name}'),
      maxLines: 1,
      style: timeStyle,
    );

    // Three chips of one width, in every row, whether or not the row is the
    // next prayer: the mark at the leading edge must never be paid for by the
    // thing a person taps.
    // الشروق is the end of a window, not a prayer with a mode of its own, so it
    // has no chips: the slot where the other rows put them says what its time
    // means, in the same place.
    final Widget? chips = slot == PrayerSlot.sunrise
        // الشروق is the end of a window, not a prayer with a mode of its own,
        // so its capsule is drawn and not offered: the same capsule in the same
        // place at the same size, in a muted tone, with no arrow and nothing to
        // tap. A bare word in that column left the row looking empty beside the
        // three that carry a capsule (30 December).
        ? SizedBox(
            width: _kChipWidth * k,
            height: _kChipHeight * k,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surfaceSunken,
                borderRadius: BorderRadius.circular(_kChipHeight / 2),
                border: Border.all(
                  color: p.borderControl.withValues(alpha: 0.55),
                  width: 1.4,
                ),
              ),
              child: Text(
                Tr.t('لا أذان'),
                key: ValueKey<String>('prayer-state-${slot.name}'),
                textAlign: TextAlign.center,
                maxLines: 1,
                // One size for the state column, whatever it says: «لا أذان»
                // sat a point above the five mode labels beside it, so the
                // sunrise row read as a different table (uniformity harness,
                // line 117).
                style: t.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.inkTertiary,
                ),
              ),
            ),
          )
        : onMode == null
        ? null
        : SizedBox(
            width: _kChipWidth * k,
            height: _kChipHeight * k,
            child: _ModeMenu(
              label: adhanModeLabel(mode),
              labelKey: ValueKey<String>('prayer-state-${slot.name}'),
              icon: adhanModeIcon(mode),
              current: mode,
              onPicked: onMode!,
              open: open,
              onToggle: onToggle ?? () {},
              armed: armed,
              dimmed: passed,
            ),
          );

    return Container(
      // The row itself, findable by the prayer it is: a frame test measures
      // what an ended row does to the control inside it.
      key: ValueKey<String>('prayer-row-${slot.key}'),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      // The frame's rows are 148px at this width; at 4dp of padding they
      // stood 158px, so the table read as looser than the recording.
      // 59.5 dp a row, the pitch the owner measured off the frame: the rows
      // were 44 dp and read as one block («الصفوف ملزوقة»). The divider above
      // each row is the hairline the shipped table draws between prayers.
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          // The bar sits inside the row's own padding, and only on the row it
          // marks, so the time column and the chips keep one x in all six.
          final bool marked = isNext;
          final double chipsW = _kChipWidth * k;
          // The name comes first: its own width, measured, before the chips are
          // given theirs. When both cannot share the line the chips take a line
          // of their own, which is the layout this row already used for large
          // text scales. What must never happen is the name paying for them.
          final TextPainter namePainter = TextPainter(
            text: TextSpan(
              text: Tr.t(slot.ar),
              style: t.bodyLarge?.copyWith(fontSize: (t.bodyLarge?.fontSize ?? 16) * k),
            ),
            textDirection: Directionality.of(context),
            maxLines: 1,
          )..layout();
          final double nameW = namePainter.width;
          final double nameH = namePainter.height;
          namePainter.dispose();
          final TextPainter timePainter = TextPainter(
            text: TextSpan(text: fullTime, style: timeStyle),
            textDirection: Directionality.of(context),
            maxLines: 1,
          )..layout();
          final double needed = chipsW + timePainter.width + 8 + 6;
          timePainter.dispose();
          // The name's own width is part of what has to fit: if it does not,
          // the chips take their own line rather than the name being cut. (The
          // chip pill itself overflows at 320 dp past a 1.5 text scale - an
          // older defect, unrelated to the name, recorded in the ledger.)
          // Stacking is a property of the table, not of one row: if the
          // widest name cannot share the line, every row puts its chips on
          // their own line. Deciding per row left «الشروق» stacked beside an
          // «الفجر» that was not, which is the ragged table he saw.
          double widest = 0;
          for (final PrayerSlot sl in PrayerSlot.values) {
            final TextPainter p2 = TextPainter(
              text: TextSpan(
                text: sl.ar,
                style: t.bodyLarge?.copyWith(
                    fontSize: (t.bodyLarge?.fontSize ?? 16) * k),
              ),
              textDirection: Directionality.of(context),
              maxLines: 1,
            )..layout();
            if (p2.width > widest) widest = p2.width;
            p2.dispose();
          }
          // The state word sits in the same column, under the name, and it is
          // the wider of the two: «ينتهي وقت الفجر» is a sentence where a name
          // is one word. Leaving it out of this measurement is what let the
          // column be sized for «الفجر» and then clip the sentence under it.
          for (final String stateWord in <String>[
            Tr.t('ينتهي وقت الفجر'),
            Tr.t('انتهى وقت الفجر'),
            Tr.t('لاحقًا'),
            Tr.t('الآن'),
            Tr.t('انتهى'),
          ]) {
            final TextPainter p3 = TextPainter(
              text: TextSpan(
                text: stateWord,
                style: t.labelSmall?.copyWith(fontSize: 11 * k, height: 1.1),
              ),
              textDirection: Directionality.of(context),
              maxLines: 1,
            )..layout();
            if (p3.width > widest) widest = p3.width;
            p3.dispose();
          }
          final bool stack =
              needed > c.maxWidth || needed + widest > c.maxWidth;

          // The name and its time are one group on the leading edge, the way
          // the shipped table sets them: «الفجر ٥:١٨ ص» together, then the
          // width of the row, then the pill. The time used to sit in a column
          // of its own beside the pill, which left a hole between the name and
          // the clock (owner, 29 December: «الوقت يلزق بالاسم»).
          final Widget head = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The sunrise row says its state in the chip slot, so its name
              // column has no word under it - and the row would sit 14 dp
              // shorter than its neighbours. The column keeps the height a
              // worded one has, so the table does not jump.
              Flexible(
                child: slot == PrayerSlot.sunrise
                    ? ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: nameH + 2 + 11 * 1.1 * k,
                        ),
                        child: nameText,
                      )
                    : nameText,
              ),
              const SizedBox(width: 8),
              Padding(
                padding: EdgeInsets.only(top: (nameH - 22 * k) / 2),
                child: timeText,
              ),
              // No Spacer here. It was a second flex child beside the name's
              // Flexible, so the row's free space was split between them: at a
              // 1.3 text scale the name was handed 26.7 dp for a word that needs
              // 40 and «الفجر» came out «الف…», while the time beside it kept
              // every dp it asked for. The name and the time are one group on
              // the leading edge; the space left over simply stays empty, which
              // is what the shipped table does.
            ],
          );

          // A row with no chips keeps the chips' width empty, so its time is
          // in the same column as the rest.
          if (chips == null) {
            // Same column as the rest while the row is one line; on the
            // stacked layout there is no chip column to line up with.
            if (stack) return head;
            return Row(
              children: <Widget>[
                Expanded(child: head),
                SizedBox(width: chipsW + 6),
              ],
            );
          }

          // Either the text scale or the name's own width says the chips
          // cannot share the line: they take a line of their own, still equal.
          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                head,
                const SizedBox(height: 4),
                // One pill on its own line, on the same side the other rows
                // put it, so the table still reads as six rows.
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: chips,
                ),
              ],
            );
          }

          return Row(
            children: <Widget>[
              Expanded(child: head),
              // Six, not ten: every dp between the time and the chips is a dp
              // the name does not have, and «المغرب» ellipsised at ten.
              const SizedBox(width: 6),
              chips,
            ],
          );
        },
      ),
    );
  }
}

class LocationPage extends StatefulWidget {
  const LocationPage({super.key});
  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  bool _busy = false;
  String? _error;

  Future<void> _useGps() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() => _error = Tr.t('خدمة الموقع مغلقة في الجهاز'));
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _error = Tr.t('الإذن مرفوض. اختر مدينتك من القائمة'));
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
        ),
      ).timeout(const Duration(seconds: 12));
      await Settings.instance.setGpsLocation(pos.latitude, pos.longitude);
      PrayerService.instance.compute();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = Tr.t('تعذّر تحديد الموقع. اختر مدينتك من القائمة'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('الموقع'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
        children: <Widget>[
          IqraCard(
            onTap: _busy ? null : _useGps,
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(IqraRadius.rCard),
                  ),
                  child: _busy
                      ? const Padding(
                          padding: EdgeInsets.all(IqraSpace.s3h),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.my_location,
                          size: 20,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                ),
                const SizedBox(width: IqraSpace.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(Tr.t('موقعي الحالي'), style: t.bodyLarge),
                      Text(
                        _busy
                            ? Tr.t('جارٍ تحديد الموقع…')
                            : Tr.t('يُستخدم لحساب المواقيت والقبلة فقط'),
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s3),
              child: Text(
                _error!,
                style: t.bodySmall?.copyWith(color: p.warning),
              ),
            ),
          SectionHeader(Tr.t('المدن')),
          for (final c in kCities)
            Padding(
              padding: const EdgeInsets.only(bottom: IqraSpace.s2),
              child: IqraCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: IqraSpace.s4h,
                  vertical: IqraSpace.s4,
                ),
                onTap: () {
                  Settings.instance.setCity(c);
                  PrayerService.instance.compute();
                  Navigator.of(context).pop();
                },
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(c.label, style: t.bodyLarge),
                          Text(Tr.t(kMethods[c.method] ?? ''), style: t.bodySmall),
                        ],
                      ),
                    ),
                    if (Settings.instance.cityName == c.name)
                      Icon(Icons.check, size: 20, color: p.prayerNext),
                  ],
                ),
              ),
            ),
          const SizedBox(height: IqraSpace.s5),
        ],
      ),
    );
  }
}

class CalculationPage extends StatelessWidget {
  const CalculationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('إعدادات المواقيت'))),
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          s,
          PrayerNotifications.instance,
        ]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s4),
              child: Text(Tr.t('طريقة الحساب'), style: t.labelLarge),
            ),
            const SizedBox(height: IqraSpace.s2),
            // The method for the country the city belongs to comes first and is
            // named as such; the rest follow under a divider. Nine identical
            // cards buried the Egyptian method at the top of a long list, which
            // is how it came to look like it was missing.
            for (final String key in <String>[
              'egyptian',
              // Every method but the two the owner struck: the list is the
              // Egyptian method and the world's, and Umm al-Qura is gone from
              // it - «شيل أم القرى» on 26 December. The id stays in kMethods
              // because a Saudi city still resolves to it internally; it is
              // simply not a choice a reader is offered.
              ...kMethods.keys.where((String k) =>
                  k != 'egyptian' && k != 'ummAlQura'),
            ])
              if (kMethods.containsKey(key))
                // The cards were stacked touching, so nine options read as one
                // block with no way to see where one ends (owner, 31 December).
                // The gap is the one the rest of the app puts between cards.
                Padding(
                  padding: const EdgeInsets.only(bottom: IqraSpace.s3),
                  child: IqraCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: IqraSpace.s4h,
                    vertical: IqraSpace.s3h,
                  ),
                  onTap: () {
                    s.methodId = key;
                    PrayerService.instance.compute();
                  },
                  child: Row(
                    children: <Widget>[
                      Icon(
                        s.method == key
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 22,
                        // The chosen one is gold and unmistakable: he could not
                        // tell the blue ring from the rest and asked for gold.
                        color: s.method == key
                            ? IqraPageColors.goldLight
                            : p.inkTertiary,
                      ),
                      const SizedBox(width: IqraSpace.s3),
                      Expanded(child: Text(Tr.t(kMethods[key]!), style: t.bodyLarge)),
                      if (key == 'egyptian')
                        Text(
                          Tr.t('المعتمدة في مصر'),
                          style: t.bodySmall?.copyWith(color: p.inkTertiary),
                        ),
                    ],
                  ),
                ),
                ),
            // Air under the last option, so the list does not end flush with
            // the screen's edge.
            const SizedBox(height: IqraSpace.s6),
          ],
        ),
      ),
    );
  }

  Future<void> _pickZone(BuildContext context) async {
    final s = Settings.instance;
    final String? picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            ListTile(
              title: Text(Tr.t('تلقائي، ساعة الجهاز')),
              trailing: s.timeZoneId.isEmpty
                  ? const Icon(Icons.check, size: 20)
                  : null,
              onTap: () => Navigator.pop(ctx, ''),
            ),
            for (final String id in kZoneChoices)
              ListTile(
                title: Text(zoneLabel(id, at: PrayerService.instance.now)),
                trailing: id == s.timeZoneId
                    ? const Icon(Icons.check, size: 20)
                    : null,
                onTap: () => Navigator.pop(ctx, id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    await s.setTimeZone(picked);
    // The alerts fire at instants, which the display zone does not move; only
    // the clock the times are read on changes.
    PrayerService.instance.compute();
  }
}

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ask the system what is really armed before drawing anything, so the
    // numbers on this screen are the system's, not the app's last intention.
    WidgetsBinding.instance.addPostFrameCallback((_) => _recheck());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // He can grant the permission in Android's settings and come back: the
    // page asks again the moment it is in front of him.
    if (state == AppLifecycleState.resumed) _recheck();
  }

  /// Every number on this page comes from a call made now, never from a flag
  /// remembered from an earlier session.
  Future<void> _recheck() async {
    final n = PrayerNotifications.instance;
    await n.refreshPermissions();
    await n.refreshArmed();
    await n.refreshPower();
    await n.refreshGap();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final n = PrayerNotifications.instance;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('التنبيهات والأذان'))),
      body: AnimatedBuilder(
        // The permission can change while this page is open (he grants it in
        // the system dialog and comes back), so the rows redraw from the same
        // state the status card reads.
        animation: Listenable.merge(<Listenable>[
          s,
          PrayerNotifications.instance,
        ]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            const _SimpleAlertsStatus(),
            const SizedBox(height: IqraSpace.s4),
            const AdhanSoundsCard(collapsible: true),
            const SizedBox(height: IqraSpace.s4),
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(Tr.t('تنبيه كل صلاة'), style: t.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    Tr.t('صامت: إشعار بلا صوت ولا اهتزاز. اهتزاز: اهتزاز بلا صوت. '
                        'أذان: يُسمع الأذان عند دخول الوقت.'),
                    style: t.bodySmall?.copyWith(height: 1.6),
                  ),
                  // The choice below is not in force while notifications are
                  // closed: the system drops every one of these, the vibration
                  // included. Said here, where the choices are, in words that
                  // cannot be read as "handled".

                  const SizedBox(height: IqraSpace.s4),
                  for (final slot in PrayerSlot.values)
                    if (slot.isPrayer)
                      Padding(
                        padding: const EdgeInsets.only(bottom: IqraSpace.s3h),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 58,
                              child: Text(Tr.t(slot.ar), style: t.bodyLarge),
                            ),
                            const SizedBox(width: 8),
                            for (final mode in AdhanMode.values)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 6,
                                  ),
                                  child: _ModePill(
                                    label: adhanModeLabel(mode),
                                    icon: adhanModeIcon(mode),
                                    armed: n.notificationsAllowed,
                                    selected:
                                        (s.adhanModes[slot.key] ??
                                            AdhanMode.vibrate) ==
                                        mode,
                                    onTap: () async {
                                      await s.setAdhanMode(slot.key, mode);
                                      await PrayerNotifications.instance
                                          .reschedule();
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s4),
            const _PrayerAyahCard(),
            // The owner's placement, chosen from frames on 27 December:
            // option A - its own section, with its own header, under the daily
            // message.
            const Padding(
              padding: EdgeInsets.only(top: IqraSpace.s3),
              child: SalawatSection(),
            ),
            const SizedBox(height: IqraSpace.s7),
          ],
        ),
      ),
    );
  }
}

/// The prayer verse's one control, inside the alerts page rather than a screen
/// of its own: a person looking for "why did nothing arrive" looks here, and a
/// second place to look is a second place to forget.
///
/// One switch and nothing else. The owner took the four windows and then the
/// daily cap off this section on 27 December («مفتاح واحد بس»): the verse now
/// follows the five prayers, and the card on Home shows it whether or not the
/// notification is on.
class _PrayerAyahCard extends StatelessWidget {
  const _PrayerAyahCard();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final Settings s = Settings.instance;
    return IqraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(Tr.t('آية الصلاة'), style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            Tr.t(
              'آية الصلاة: آية لكل صلاة من الصلوات الخمس، تتغيّر بعد الأذان بعشر دقائق، وتحملها البطاقة في الرئيسية والإشعار معًا.',
            ),
            style: t.bodySmall?.copyWith(height: 1.6),
          ),
          const SizedBox(height: IqraSpace.s3),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  Tr.t('إظهار آية الصلاة في الإشعارات'),
                  style: t.bodyLarge,
                ),
              ),
              Switch.adaptive(
                value: s.prayerAyahNotify,
                onChanged: (bool v) async {
                  await s.setPrayerAyahNotify(v);
                  await PrayerNotifications.instance.reschedule();
                  await PrayerNotifications.instance.refreshArmed();
                },
              ),
            ],
          ),
          Text(
            Tr.t('الإشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.'),
            style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ qibla

String adhanModeLabel(AdhanMode m) => switch (m) {
  AdhanMode.silent => Tr.t('صامت'),
  AdhanMode.vibrate => Tr.t('اهتزاز'),
  AdhanMode.adhan => Tr.t('أذان'),
};

IconData adhanModeIcon(AdhanMode m) => switch (m) {
  AdhanMode.silent => Icons.notifications_off_outlined,
  AdhanMode.vibrate => Icons.vibration,
  AdhanMode.adhan => Icons.volume_up_outlined,
};

/// The strip above the table: one row of choices that sets all five prayers at
/// once. The shipped table has it, and without it the pill in each row is the
/// only way to change anything, five taps for one decision.
class _BulkModesStrip extends StatelessWidget {
  const _BulkModesStrip();

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final List<AdhanMode> five = <AdhanMode>[
      for (final PrayerSlot sl in PrayerSlot.values)
        if (sl.isPrayer) s.adhanModes[sl.key] ?? AdhanMode.vibrate,
    ];
    // Nothing is chosen while the five disagree: a strip that shows one mode
    // selected when the prayers are not all on it is a control that lies about
    // what one tap will do.
    final AdhanMode? shared = five.every((AdhanMode m) => m == five.first)
        ? five.first
        : null;
    final bool armed = PrayerNotifications.instance.notificationsAllowed;
    // The caption sits above the strip, not inside it. Inside, in the same
    // 36 dp band and the same secondary ink as an unselected segment, it read
    // as a fourth button that did nothing when pressed - his words on 1
    // January: «محتاجة تتحدد وتبقى بلون مختلف لأنها مش زر». As a caption in the
    // small tertiary style, the sunken strip holds only the three things that
    // can be pressed.
    return Column(
      key: const ValueKey<String>('prayer-bulk-strip'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(
              start: 2, bottom: IqraSpace.s2h),
          child: Text(
            Tr.t('لكل الصلوات'),
            style: t.labelMedium?.copyWith(color: p.inkTertiary),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            // The sunken step, which the light theme already used and which now
            // reads in the dark theme too: it used to be darker than the page
            // there, so the group had no shape (owner, 31 December).
            color: p.surfaceSunken,
            borderRadius: BorderRadius.circular(IqraRadius.rCard),
          ),
          child: Row(
            children: <Widget>[
          for (final AdhanMode m in <AdhanMode>[
            AdhanMode.adhan,
            AdhanMode.vibrate,
            AdhanMode.silent,
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Semantics(
                  selected: shared == m,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    onTap: () async {
                      final n = PrayerNotifications.instance;
                      if (m == AdhanMode.adhan && !n.notificationsAllowed) {
                        await n.openNotificationSettings();
                        await n.refreshPermissions();
                        await n.refreshArmed();
                        return;
                      }
                      for (final PrayerSlot sl in PrayerSlot.values) {
                        if (!sl.isPrayer) continue;
                        await s.setAdhanMode(sl.key, m);
                      }
                      await n.reschedule();
                    },
                    child: Container(
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: shared == m ? p.surfaceRaised : Colors.transparent,
                        borderRadius: BorderRadius.circular(IqraRadius.rSm),
                        boxShadow: shared == m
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
                        adhanModeLabel(m),
                        style: t.labelLarge?.copyWith(
                          // One ink for the chosen word, armed or not: the
                          // shipped control never turns its selection amber,
                          // and an amber word here read as a second state.
                          color: shared == m ? p.ink : p.inkSecondary,
                          fontWeight: shared == m ? FontWeight.w600 : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One pill per prayer row: the mode it will use, and a menu of the other two.
/// The table used to carry three chips per row; the shipped design is one
/// control that opens the rest, so the row reads as a prayer, a time, a state
/// and one thing to press.
class _ModeMenu extends StatelessWidget {
  const _ModeMenu({
    required this.label,
    required this.labelKey,
    required this.icon,
    required this.current,
    required this.onPicked,
    required this.open,
    required this.onToggle,
    this.armed = true,
    this.dimmed = false,
  });
  final String label;
  final Key? labelKey;
  final IconData icon;
  final AdhanMode current;
  final void Function(AdhanMode mode) onPicked;

  /// Whether this row's panel is the one showing under it.
  final bool open;
  final VoidCallback onToggle;
  final bool armed;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    // One ink for the word, whatever the row's state: the owner saw the same
    // pill gold on two rows and dark on the rest on 29 December («في القديم
    // كلهم لون واحد غامق»). The arming state stays on the pill's edge, where
    // it does not turn a word into a second colour.
    final Color ink = dimmed ? p.inkTertiary : p.ink;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(_kChipHeight / 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: dimmed ? p.surfaceSunken : p.surface,
            // A capsule: half the height, so the ends are true semicircles.
            borderRadius: BorderRadius.circular(_kChipHeight / 2),
            // One edge colour in every row, as the shipped table has it. The
            // unarmed state used to tint this edge amber, which left two rows
            // ringed in gold and three grey; the permission itself is said on
            // the alerts screen and in the line under the table.
            // The shipped capsule is ringed in the brand navy, not in a
            // hairline: sampled off the owner's own screenshot (image-ac492b11)
            // the edge is #1F243A and the word and speaker inside it are the
            // same navy. A grey edge is what made the pill look unpainted
            // («الكبسولة لسه مش متلونة», 29 December, 22:00).
            border: Border.all(
              color: dimmed
                  ? p.borderControl.withValues(alpha: 0.55)
                  : Theme.of(context).colorScheme.primary,
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Icon(icon,
                  size: 15,
                  color: dimmed
                      ? p.inkTertiary
                      : Theme.of(context).colorScheme.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  key: labelKey,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: t.labelSmall?.copyWith(
                    fontSize: 10,
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surfaceSunken,
                  border: Border.all(color: p.hairline),
                ),
                child: Icon(open ? Icons.expand_less : Icons.expand_more,
                    size: 15,
                    color: dimmed
                        ? p.inkTertiary
                        : Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three modes, in the row's own card, full width, pushing the prayers
/// under it down - the way the shipped table opens them. It used to be a popup
/// floating over the content and hanging off the card's edge, which the owner
/// called out on 29 December: «القائمة طالعة عائمة فوق المحتوى وبره حدود
/// الكارت».
class _ModePanel extends StatelessWidget {
  const _ModePanel({
    required this.current,
    required this.onPicked,
    required this.armed,
    required this.dimmed,
  });
  final AdhanMode current;
  final void Function(AdhanMode mode) onPicked;
  final bool armed;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2, bottom: 6),
      // The shipped panel is tighter than mine was: its three items sit on a
      // 40 dp pitch inside 4 dp of padding, measured off the owner's own
      // screenshot at 1.513 px/dp (the item box is 90 px tall, the next item's
      // word 90 px below it). Mine was 46 dp a row in 6 dp.
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceSunken,
        borderRadius: BorderRadius.circular(IqraRadius.rMd),
      ),
      child: Column(
        children: <Widget>[
          // The shipped panel lists «أذان» first, then «هزاز», then «صامت» -
          // the enum's own order is the reverse.
          for (final AdhanMode m in AdhanMode.values.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 0),
              child: InkWell(
                borderRadius: BorderRadius.circular(IqraRadius.rSm),
                onTap: () => onPicked(m),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    // The chosen row is a lavender wash, not white: sampled
                    // #E2E3F5 off the shipped panel, and the palette's own
                    // primary container is #E2E4F6 - the same colour.
                    color: m == current
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    border: Border.all(
                      color: m == current ? p.hairline : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(adhanModeIcon(m),
                          size: 18,
                          // The chosen row's speaker is gold in the shipped
                          // panel; every other row's is grey.
                          color: m == current
                              ? _kPanelGold
                              : p.inkTertiary),
                      const SizedBox(width: 10),
                      Text(
                        adhanModeLabel(m),
                        style: t.bodyMedium?.copyWith(
                          color: m == current
                              ? p.ink
                              : (dimmed ? p.inkTertiary : p.inkSecondary),
                          fontWeight:
                              m == current ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      const Spacer(),
                      if (m == current)
                        Icon(Icons.check,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.icon,
    this.labelKey,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.armed = true,
    this.dimmed = false,
  });
  final String label;

  /// Set on the pill that is the row's own choice: it is the row's state word.
  final Key? labelKey;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  /// Whether the chosen mode can actually fire. A pill that looks armed when
  /// the system will drop the alarm is the app agreeing with a state it cannot
  /// deliver; the choice stays visible and settable, it just stops looking
  /// ready.
  final bool armed;

  /// On the prayer table the pill sits inside a row that already carries the
  /// prayer and its time, so it is drawn smaller there than on the alerts page.
  final bool compact;

  /// An ended row is grey throughout, the controls included - the text greyed
  /// and the chips stayed bright, which made an ended row look live at the one
  /// place a person touches. The selected chip keeps a visible selected
  /// treatment in the greyed palette rather than losing the distinction.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(IqraRadius.rSm),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: compact ? IqraSpace.s2h : IqraSpace.s3,
            horizontal: compact ? IqraSpace.s1 : IqraSpace.s2,
          ),
          decoration: BoxDecoration(
            // Selected is always filled, whether or not the mode can fire: the
            // selected state has to be the strongest signal in the group and
            // the three chips have to read as one control. An unarmed choice
            // fills with a warning tint rather than dropping to an outline,
            // which is what made the row look like three outlines with one
            // coloured differently.
            color: selected
                ? (armed
                    ? (dimmed
                        ? p.prayerNext.withValues(alpha: 0.30)
                        : p.prayerNext)
                    : p.warning.withValues(alpha: dimmed ? 0.12 : 0.22))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(IqraRadius.rSm),
            border: Border.all(
              color: selected
                  ? (armed
                      ? (dimmed
                          ? p.prayerNext.withValues(alpha: 0.45)
                          : p.prayerNext)
                      : p.warning.withValues(alpha: dimmed ? 0.45 : 1))
                  : (dimmed
                      ? p.borderControl.withValues(alpha: 0.55)
                      : p.borderControl),
              width: 1,
            ),
          ),
          child: Column(
            children: <Widget>[
              Icon(
                icon,
                size: compact ? 17 : 17,
                color: dimmed
                    ? (selected ? p.ink : p.inkTertiary.withValues(alpha: 0.7))
                    : selected && armed
                    ? Theme.of(context).colorScheme.onPrimary
                    : selected
                    ? p.warning
                    : p.inkSecondary,
              ),
              SizedBox(height: compact ? 1 : 3),
              Text(
                label,
                key: labelKey,
                maxLines: 1,
                style: t.labelSmall?.copyWith(
                  fontSize: compact ? 10 : 11,
                  // One line box for every label, so the three chips in a row
                  // are one height and not three: a taller glyph used to make
                  // the middle chip 0.8dp taller than its neighbours.
                  height: 1.0,
                  color: dimmed
                      ? (selected ? p.ink : p.inkTertiary.withValues(alpha: 0.7))
                      : selected && armed
                      ? Theme.of(context).colorScheme.onPrimary
                      : selected
                      ? p.warning
                      : p.inkSecondary,
                  // One weight for all three: a heavier face has different
                  // font metrics, and it made the selected chip 0.8dp taller
                  // than its neighbours. Selection is carried by the fill and
                  // the border, not by the weight.
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

double qiblaBearing(double lat, double lng) {
  const kaabaLat = 21.4224779;
  const kaabaLng = 39.8251832;
  final phi1 = lat * math.pi / 180;
  final phi2 = kaabaLat * math.pi / 180;
  final dLng = (kaabaLng - lng) * math.pi / 180;
  final y = math.sin(dLng) * math.cos(phi2);
  final x =
      math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLng);
  final brng = math.atan2(y, x) * 180 / math.pi;
  return (brng + 360) % 360;
}

/// The shortest way round from one bearing to another, in degrees, in
/// (-180, 180]. Plain subtraction is wrong across north: 359 and 1 are two
/// degrees apart, not 358.
double _signedAngle(double d) {
  var x = d % 360;
  if (x > 180) x -= 360;
  if (x <= -180) x += 360;
  return x;
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});
  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage>
    with WidgetsBindingObserver, RouteAware {
  double? _heading;

  /// The dial listens to this, so a heading change repaints the needle and not
  /// the screen. The words below the dial only need whole degrees, and those
  /// still go through setState - at most a few times per turn instead of
  /// seventeen times a second.
  final ValueNotifier<double?> _headingN = ValueNotifier<double?>(null);
  int _shownDeg = -999;
  // The raw sensor vectors. The heading is computed from both of them, because
  // the magnetometer alone only knows the field's angle in the phone's own
  // frame: tilt the phone, which is how it is held to pray, and the angle moves
  // by tens of degrees. See compassAzimuth.
  Timer? _poll;
  Timer? _sensorCheck;
  /// The feel: a tick whose period encodes how close the bearing is. It runs on
  /// its own slow clock and reads the newest heading, so the sensor's seventeen
  /// samples a second do not each ask the vibrator for something.
  Timer? _feel;
  DateTime _lastFeelAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _lastSampleAt;
  int _accuracy = -1; // SensorManager's own verdict: 0 unreliable .. 3 high
  // Medium is not high. The platform's own scale says so, and the six degrees
  // between his phone's reading and the qibla is exactly what medium means:
  // the needle is usable, the number beside it is not to be trusted to a
  // degree. The screen now says which of the two it is showing.
  /// Set when the reading was untrusted and then became trusted, so the screen
  /// can confirm the calibration took instead of silently changing state.
  bool _justCalibrated = false;
  Timer? _calibratedTimer;
  bool _sensorMissing = false;
  double? _declination;
  bool _declinationTried = false;
  double? _declLat;
  double? _declLng;
  bool _wasAligned = false;
  /// Whether the arrival tick is ready to fire again. Armed on entry, disarmed
  /// by the tick, re-armed only after he leaves the line by more than ten
  /// degrees.
  bool _arrivalArmed = true;

  // ---- the sensor runs only while this screen is the one he is looking at
  //
  // It used to run from the moment the screen opened until it was disposed, and
  // nothing tied it to being seen: he was reading the mushaf, moved the phone,
  // and found the qibla needle had followed him - «فبعرف ان القبلة شغالة في
  // الخلفية، وده مش صح» (31 December). A magnetometer left on is battery and
  // CPU on every screen, so three things decide it now: the tab is showing, no
  // screen is pushed over this one, and the app is in the foreground.
  bool _tabShowing = true;
  bool _covered = false;
  bool _foreground = true;
  bool _sensorOn = false;
  PageRoute<dynamic>? _route;

  // ---- where the bearing's place came from, so the screen can say it
  /// What this phone can do about a tick, so a man who feels nothing is told
  /// which of the three it is instead of guessing.
  ({bool has, bool silent})? _haptics;

  bool _placeRefused = false;
  bool _placeFailed = false;
  bool _placeHandPicked = false;

  bool get _wantSensor => _tabShowing && !_covered && _foreground;

  /// One place that starts and stops everything the screen costs: the platform
  /// sensor and the poll that reads it. Called whenever visibility changes, and
  /// it does nothing when nothing changed, so it cannot double-start.
  void _syncSensors() {
    final bool want = _wantSensor;
    if (want == _sensorOn) return;
    _sensorOn = want;
    if (want) {
      compassStart();
      _poll?.cancel();
      _poll = Timer.periodic(const Duration(milliseconds: 60), (_) => _tick());
    } else {
      compassStop();
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  void initState() {
    super.initState();
    // The heading comes from the platform's rotation vector, polled ten times a
    // second: faster than a needle needs, and far cheaper than a rebuild per
    // sensor sample, which is what made the screen feel heavy. Polled at the
    // sensor's own rate - SENSOR_DELAY_UI is about 60 ms, so a slower timer was
    // sampling less often than the platform updates and adding up to a tenth of
    // a second of pure latency before a reading was even looked at - and only
    // while the screen is visible.
    _syncSensors();
    // Nine ticks a second of the clock, not of the vibrator: [_feelTick] decides
    // from the bearing and the clock whether this pass is a tick. The sensor
    // runs faster; this is only how often that decision is looked at.
    _feel = Timer.periodic(const Duration(milliseconds: 90), _feelTick);
    // The screen is meaningless without a place, so it asks for one: the owner's
    // decision (31 December) is that the qibla asks for the location when it
    // opens, and says which place the bearing belongs to if he says no.
    unawaited(_refreshPlace());
    unawaited(hapticsState().then((({bool has, bool silent}) r) {
      if (mounted) setState(() => _haptics = r);
    }));
    // Held, not thrown away: an uncancelled timer outlives the page it was
    // created for, which is how a closed screen keeps waking the device.
    _sensorCheck = Timer(const Duration(seconds: 3), () {
      if (mounted && _heading == null) setState(() => _sensorMissing = true);
    });
    _loadDeclination();
    // The declination belongs to a place, and the saved place can change while
    // this screen is open. Reloading when it does costs one platform call and
    // stops a stranger in another country reading a correction computed for
    // the city he was in before.
    Settings.instance.addListener(_onPlaceChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A tab that is not on screen is muted by the shell's TickerMode, which is
    // the cheapest true answer to "is this screen showing" - the shell keeps
    // every tab alive, so a hidden tab's screens are built and never disposed.
    final bool showing = TickerMode.of(context);
    if (showing != _tabShowing) {
      _tabShowing = showing;
      _syncSensors();
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _route) {
      if (_route != null) {
        for (final RouteObserver<ModalRoute<dynamic>> o in PlaceRoutes.all) {
          o.unsubscribe(this);
        }
      }
      _route = route;
      for (final RouteObserver<ModalRoute<dynamic>> o in PlaceRoutes.all) {
        o.subscribe(this, route);
      }
    }
  }

  /// A screen was pushed over this one - the mushaf reader, a settings page:
  /// the sensor has no business running behind it.
  @override
  void didPushNext() {
    _covered = true;
    _syncSensors();
  }

  /// That screen was popped: this one is on top again.
  @override
  void didPopNext() {
    _covered = false;
    _syncSensors();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      _syncSensors();
      // Coming back to the screen is the other moment the position may have
      // moved, and the declination belongs to a place: both are asked again.
      _loadDeclination();
      unawaited(_refreshPlace());
      return;
    }
    // Paused, inactive, hidden, detached: none of them is a screen he is
    // looking at, and a magnetometer in the background is the defect he found.
    _foreground = false;
    _syncSensors();
  }

  /// Asks where he is and says so on the screen.
  Future<void> _refreshPlace() async {
    final Settings s = Settings.instance;
    if (s.locationEverChosen && !s.locationFromGps) {
      if (mounted) setState(() => _placeHandPicked = true);
      return;
    }
    final PlaceResult r = await refreshPlaceFromDevice();
    if (!mounted) return;
    setState(() {
      _placeRefused = r == PlaceResult.refused;
      _placeFailed = r == PlaceResult.failed;
      _placeHandPicked = r == PlaceResult.notAsked;
    });
  }

  void _onPlaceChanged() {
    final s = Settings.instance;
    if (_declLat != s.lat || _declLng != s.lng) {
      _loadDeclination();
      // The bearing is a function of the stored place and is read in build, so
      // a new place has to rebuild the screen - otherwise the dial keeps the
      // direction of the city he was in before.
      if (mounted) setState(() {});
    }
  }

  Future<void> _tick() async {
    final CompassReading r = await compassRead();
    if (!mounted) return;
    if (!r.hasSensor) {
      if (!_sensorMissing) setState(() => _sensorMissing = true);
      return;
    }
    lastCompassAccuracy = r.accuracy;
    _lastSampleAt = DateTime.now();
    if (_accuracy != r.accuracy) {
      final bool was = _accuracy >= 2;
      final bool now = r.accuracy >= 2;
      setState(() => _accuracy = r.accuracy);
      if (!was && now) {
        _calibratedTimer?.cancel();
        setState(() => _justCalibrated = true);
        _calibratedTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => _justCalibrated = false);
        });
      }
    }
    final double? h = r.azimuth;
    if (h == null) return;
    _recompute(h);
  }

  /// The needle's smoothing, by how far the heading moved since the last
  /// sample. Higher is faster and lets more jitter through; one step is the
  /// 60 ms poll, so the time to cover 90% of a movement is about
  /// ln(0.1)/ln(1 - alpha) steps.
  ///
  ///   quick turn, over 25 deg: 0.55 - about 3.5 steps, 0.2 s, no overshoot
  ///   medium, 6 to 25 deg:     0.40 - about 4.5 steps, 0.27 s
  ///   slow aim, under 6 deg:   0.60 - about 2.5 steps, 0.15 s
  ///
  /// The slow-aim weight was 0.35, which took 5.4 steps and 0.32 s to settle -
  /// and aiming at the qibla is a slow aim, so that was the lag he felt. Raise
  /// the slow number for a livelier needle, lower it for a calmer one.
  static const double _alphaQuick = 0.55;
  static const double _alphaMedium = 0.40;
  static const double _alphaSlow = 0.60;

  /// One heading, smoothed. The smoothing is the same delta-weighted filter as
  /// before; what changed is where the number comes from - the platform's fused
  /// rotation vector instead of atan2 of the raw field, which was only the
  /// heading while the phone lay perfectly flat.
  void _recompute(double h) {
    final double? last = _heading;
    final double delta = last == null ? 180 : _signedAngle(h - last).abs();
    // Weights, and what they cost in settle time at the 60 ms poll: a slow aim
    // is a run of small deltas, and 0.12 took eighteen steps - 1.8 s - to
    // cover 90% of a small movement, which is the lag he felt. 0.35 takes about
    // five steps, 0.32 s, and leaves the quick-turn branch as it was: a flick
    // is still answered in a fifth of a second and does not overshoot.
    final double alpha = last == null
        ? 1.0
        : delta > 25
        ? _alphaQuick
        : delta > 6
        ? _alphaMedium
        : _alphaSlow;
    final double smoothed = last == null
        ? h
        : (last + _signedAngle(h - last) * alpha + 360) % 360;
    if (!mounted) return;
    // A tenth of a degree is below what the ring can show.
    if (last != null && _signedAngle(smoothed - last).abs() < 0.1) return;
    _heading = smoothed;
    _headingN.value = smoothed;
    final double trueDeg = trueHeadingFrom(smoothed, _declination);
    final int deg = trueDeg.round() % 360;
    if (deg != _shownDeg) setState(() => _shownDeg = deg);
  }

  /// Ask the platform for the local declination once, for the place the times
  /// are computed for. A null answer is not an error: the screen then says the
  /// needle is on magnetic north.
  Future<void> _loadDeclination() async {
    final s = Settings.instance;
    final double lat = s.lat;
    final double lng = s.lng;
    final d = await magneticDeclination(lat: lat, lng: lng);
    if (!mounted) return;
    setState(() {
      _declination = d;
      _declinationTried = true;
      _declLat = lat;
      _declLng = lng;
    });
  }

  /// The tick he feels while turning the phone.
  ///
  /// The period comes from [qiblaFeel] and shrinks as the bearing approaches, so
  /// a hand can converge without watching the screen - which is the whole point
  /// for a blind reader. Nothing fires without a fresh sample: a stopped sensor
  /// must not leave a phone ticking at a direction it stopped measuring.
  void _feelTick(Timer _) {
    final DateTime now = DateTime.now();
    final DateTime? sample = _lastSampleAt;
    if (sample == null || now.difference(sample) > const Duration(milliseconds: 1200)) {
      return;
    }
    final double? raw = _heading;
    if (raw == null) return;
    final Settings s = Settings.instance;
    final double heading = trueHeadingFrom(raw, _declination);
    final double bearing = qiblaBearing(s.lat, s.lng);
    final double offBy = _signedAngle(bearing - heading).abs();
    final ({int periodMs, int tickMs, bool onLine}) feel = qiblaFeel(offBy);
    if (now.difference(_lastFeelAt).inMilliseconds < feel.periodMs) return;
    _lastFeelAt = now;
    unawaited(hapticTick(ms: feel.tickMs));
  }

  @override
  void dispose() {
    _feel?.cancel();
    _poll?.cancel();
    _headingN.dispose();
    _calibratedTimer?.cancel();
    _sensorCheck?.cancel();
    Settings.instance.removeListener(_onPlaceChanged);
    WidgetsBinding.instance.removeObserver(this);
    if (_route != null) {
      for (final RouteObserver<ModalRoute<dynamic>> o in PlaceRoutes.all) {
        o.unsubscribe(this);
      }
    }
    // A last stop even though _syncSensors has already done it: the screen
    // leaving is the one moment a sensor must not survive.
    compassStop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    final t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final bearing = qiblaBearing(s.lat, s.lng);
    // The magnetometer reads magnetic north; the bearing above is from true
    // north. Correct one to the other before comparing or drawing.
    final heading = _heading == null
        ? null
        : trueHeadingFrom(_heading!, _declination);
    // The shortest arc between the two, so "facing it" is true on both sides of
    // north as well: comparing raw differences said a phone 2 degrees from the
    // qibla was 358 degrees away whenever the bearing sat near zero.
    // A direction is only claimed when the platform trusts its own reading.
    // Below medium accuracy the screen says so instead of drawing a confident
    // needle that can be thirty degrees wrong.
    final bool reliable = _accuracy >= 2;
    // High is the platform saying it trusts the reading; medium is it saying
    // the needle is usable. Treating the two the same is how a six-degree
    // error reads as "you are facing it" when he is not quite.
    final bool exact = _accuracy >= 3;
    final double offBy = heading == null
        ? 180
        : _signedAngle(bearing - heading).abs();
    final aligned = reliable && heading != null && offBy < 4;
    // Arriving is no longer a single tick. A man with his eyes shut cannot find
    // the direction from one tap at the line: he has to sweep, stop, wait and
    // sweep again with no way to tell whether he is getting warmer. The phone
    // now ticks on a period that shortens as the bearing approaches and settles
    // into a long slow pulse on the line itself - see [_feelTick] and
    // [qiblaFeel]. The owner's words: «لو لقدر الله في حد اعمي يعرف القبله».
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('القبلة'))),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: SizedBox(
                      width: 264,
                      height: 264,
                      child: ValueListenableBuilder<double?>(
                        valueListenable: _headingN,
                        builder: (BuildContext c, double? raw, Widget? _) =>
                            QiblaDial(
                          bearing: bearing,
                          heading: raw == null
                              ? null
                              : trueHeadingFrom(raw, _declination),
                          aligned: aligned,
                          palette: p,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: IqraSpace.s4),
                  // The reading sits below the dial, never on the needle: the number
                  // and the arrow used to overlap, and the number you cannot read is
                  // the one that tells you where to point.
                  Center(
                    child: Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(text: Tr.t('القبلة '), style: t.bodySmall),
                          TextSpan(
                            text: degrees(
                              bearing.round(),
                              latin: s.latinDigits,
                            ),
                            style: tabular(t.titleLarge!),
                          ),
                          TextSpan(text: Tr.t(' من الشمال'), style: t.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: IqraSpace.s2),
                  // The place the bearing belongs to, named on the screen. A
                  // bearing with no place on it is a number he has to trust;
                  // this is the line that lets him check it, and one tap opens
                  // the place so a wrong one is one tap from right.
                  InkWell(
                    onTap: () =>
                        PrayerPage._push(context, const LocationPage()),
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: IqraSpace.s1),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(Icons.place_outlined,
                              size: 16, color: p.inkSecondary),
                          const SizedBox(width: IqraSpace.s1),
                          Flexible(
                            child: Text(
                              qiblaPlaceLine(
                                fromGps: s.locationFromGps,
                                city: s.cityNameLocalized,
                                refused: _placeRefused,
                                failed: _placeFailed,
                                handPicked: _placeHandPicked,
                              ),
                              textAlign: TextAlign.center,
                              style: t.bodySmall
                                  ?.copyWith(color: p.inkSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (heading != null) ...<Widget>[
                    const SizedBox(height: IqraSpace.s1),
                    Center(
                      child: Text(
                        Tr.t('الهاتف الآن على {d} من الشمال',
                            <String, String>{
                              'd': degrees(heading.round(), latin: s.latinDigits),
                            }),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary),
                      ),
                    ),
                  ],
                  // The distance between the two numbers above, in the same
                  // place: a person reading ١٣١ against ١٣٧ can see the six
                  // degrees instead of concluding the app is wrong, and when
                  // the sensor is only medium the line says so underneath.
                  if (heading != null && reliable) ...<Widget>[
                    const SizedBox(height: 2),
                    Center(
                      child: Text(
                        offBy < 1
                            ? Tr.t('الفارق أقل من درجة')
                            : Tr.t('الفارق {d}', <String, String>{'d': degrees(offBy.round(), latin: s.latinDigits)}),
                        style: t.bodySmall?.copyWith(
                          color: exact ? p.inkTertiary : p.warning,
                        ),
                      ),
                    ),
                  ],
                  if (heading != null) ...<Widget>[
                    const SizedBox(height: IqraSpace.s3),
                    Center(
                      child: Text(
                        !reliable
                            ? Tr.t('اتجاه البوصلة غير مؤكد الآن، وقد يزيد الفارق قليلًا.')
                            : aligned
                            ? Tr.t('أنت متجه إلى القبلة')
                            : !exact
                            ? Tr.t('قريب من القبلة')
                            : Tr.t('أدِر الهاتف حتى تأتي الكعبة تحت المؤشر'),
                        style: t.titleLarge?.copyWith(
                          color: aligned
                              ? p.success
                              : reliable
                              ? p.ink
                              : p.warning,
                        ),
                      ),
                    ),
                  ],
                  // The platform says how much it trusts its own reading. Below medium
                  // the screen asks for the figure-8 instead of drawing a direction it
                  // cannot stand behind: a compass that admits it does not know is worth
                  // more than one that is confidently thirty degrees wrong. The state is
                  // not a dead end - it is read again ten times a second, so it clears
                  // by itself the moment the sensor settles, and the screen says so.
                  // The platform calibrates its own fused rotation vector, and
                  // this screen reads that vector, not the raw magnetometer. So
                  // there is nothing here for him to perform: when the platform
                  // says the heading is not trustworthy yet, the screen says so
                  // in one line and stops - no gesture, no sequence, no button.
                  // (Owner, 1 January: apps today do not ask for calibration,
                  // and being asked made him doubt the app rather than the
                  // phone.)
                  if (!reliable && !_sensorMissing) ...<Widget>[
                    const SizedBox(height: IqraSpace.s2),
                    Center(
                      child: Text(
                        Tr.t('دقة البوصلة منخفضة الآن، والاتجاه يتحسّن من نفسه.'),
                        style: t.bodySmall?.copyWith(
                          color: p.warning,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  // Only when the platform says it trusts the reading. At
                  // medium, «تم ضبط البوصلة» would claim a precision the
                  // sentence right above it is denying.
                  if (_justCalibrated && exact) ...<Widget>[
                    const SizedBox(height: IqraSpace.s2),
                    Center(
                      child: Text(
                        Tr.t('اتجاه البوصلة مستقر الآن.'),
                        style: t.bodySmall?.copyWith(color: p.success),
                      ),
                    ),
                  ],
                  if (compassCaption(
                        sensorMissing: _sensorMissing,
                        declinationTried: _declinationTried,
                        declination: _declination,
                      ) !=
                      null) ...<Widget>[
                    const SizedBox(height: IqraSpace.s2),
                    Center(
                      child: Text(
                        compassCaption(
                          sensorMissing: _sensorMissing,
                          declinationTried: _declinationTried,
                          declination: _declination,
                        )!,
                        style: t.bodySmall?.copyWith(color: p.inkSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  if (_haptics != null && !_haptics!.has) ...<Widget>[
                    const SizedBox(height: IqraSpace.s2),
                    Center(
                      child: Text(
                        Tr.t('هذا الجهاز لا يهتز، فلن تشعر بالقبلة عند الدوران.'),
                        style: t.bodySmall?.copyWith(color: p.inkSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: IqraSpace.s5),
                  if (_sensorMissing)
                    IqraCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(Icons.sensors_off, size: 20, color: p.warning),
                          const SizedBox(width: IqraSpace.s3),
                          Expanded(
                            child: Text(
                              Tr.t('لا يوفّر هذا الجهاز مستشعر اتجاه، أو لم يُسمح به. '
                                  'الاتجاه من الشمال هو {d}. استخدمه بوصلةً ثابتة.',
                                  <String, String>{
                                    'd': degrees(bearing.round(),
                                        latin: s.latinDigits),
                                  }),
                              style: t.bodySmall?.copyWith(height: 1.6),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    IqraCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.explore_outlined,
                            size: 20,
                            color: p.inkSecondary,
                          ),
                          const SizedBox(width: IqraSpace.s3),
                          Expanded(
                            child: Text(
                              Tr.t('ابعد الهاتف عن المعادن. إن انحرف السهم فحرّكه على شكل رقم ٨ لإعادة المعايرة.'),
                              style: t.bodySmall?.copyWith(height: 1.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: IqraSpace.s6),
                  // No sensor, no recalibration: offering to calibrate something the
                  // device does not have is the screen not reading itself.
                  if (!_sensorMissing)
                    OutlinedButton(
                      onPressed: () {
                        // A real reset: drop the averaged heading and ask for the
                        // figure-8 again. Nothing here claims the sensor is calibrated.
                        hapticTick();
                        setState(() {
                          _heading = null;
                          _headingN.value = null;
                          _wasAligned = false;
                          _arrivalArmed = true;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              Tr.t('حرّك الهاتف على شكل رقم ٨ حتى يستقر السهم.'),
                            ),
                          ),
                        );
                      },
                      child: Text(Tr.t('إعادة المعايرة')),
                    ),
                  const SizedBox(height: IqraSpace.s5),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The compass face.
///
/// North is up and the phone's own heading is drawn as a rim marker, so the
/// Kaaba mark sits at the qibla bearing and never moves with the hand. The
/// previous face rotated a single arrow by (bearing - heading) and printed the
/// bearing in the middle of it: the number sat on top of the needle, and there
/// was nothing on the dial that looked like the Kaaba.
/// The compass from the reference the user chose: the ring turns with the
/// phone and carries the numbers, the cardinal letters and the Kaaba marker,
/// while a fixed needle at the top is the phone's own forward direction. When
/// the Kaaba marker comes round to the needle, the phone is facing the qibla.
class QiblaDial extends StatelessWidget {
  const QiblaDial({
    super.key,
    required this.bearing,
    required this.heading,
    required this.aligned,
    required this.palette,
  });

  final double bearing;
  final double? heading;
  final bool aligned;
  final IqraPalette palette;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _QiblaPainter(
        bearing: bearing,
        heading: heading,
        aligned: aligned,
        palette: palette,
        numberStyle: Theme.of(context).textTheme.labelSmall!,
      ),
    );
  }
}

class _QiblaPainter extends CustomPainter {
  _QiblaPainter({
    required this.bearing,
    required this.heading,
    required this.aligned,
    required this.palette,
    required this.numberStyle,
  });

  final double bearing;
  final double? heading;
  final bool aligned;
  final IqraPalette palette;
  final TextStyle numberStyle;

  /// The ring's labels are Latin, as in the reference: numerals every thirty
  /// degrees and the eight cardinal letters between them.
  static const List<String> _cardinals = <String>[
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2;
    // The ring turns so that the reading under the fixed needle is the
    // heading: with no heading yet it stays where north was.
    final double turn = -((heading ?? 0) * math.pi / 180);

    // the rim
    canvas.drawCircle(
      c,
      r - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 3 : 1.2
        ..color = aligned ? palette.success : palette.hairline,
    );

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn);

    // ticks every five degrees, longer every thirty
    final Paint tick = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = palette.inkTertiary;
    for (int deg = 0; deg < 360; deg += 5) {
      final bool major = deg % 30 == 0;
      final double a = (deg - 90) * math.pi / 180;
      final Offset unit = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(unit * (r - (major ? 18 : 11)), unit * (r - 4), tick);
    }

    // numerals every thirty degrees, Latin
    for (int deg = 0; deg < 360; deg += 30) {
      final double a = (deg - 90) * math.pi / 180;
      final Offset at = Offset(math.cos(a), math.sin(a)) * (r - 30);
      _label(canvas, '$deg', at, palette.inkSecondary, numberStyle);
    }

    // the eight cardinals, inside the numerals, set tangentially: each letter
    // turns with the ring so it follows the circle rather than standing
    // upright, which is what makes the dial read as an instrument
    for (int i = 0; i < _cardinals.length; i++) {
      final double deg = i * 45.0;
      final double a = (deg - 90) * math.pi / 180;
      final Offset at = Offset(math.cos(a), math.sin(a)) * (r - 50);
      // On the lower half the letter is turned a further half turn, so it is
      // set tangentially without standing on its head.
      final bool lower = deg > 90 && deg < 270;
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate((deg + (lower ? 180 : 0)) * math.pi / 180);
      _label(
        canvas,
        _cardinals[i],
        Offset.zero,
        palette.inkTertiary,
        numberStyle.copyWith(letterSpacing: 0.5),
      );
      canvas.restore();
    }

    // the Kaaba, set into the ring at the qibla bearing, so it travels with
    // the ring and comes under the needle when the phone faces it
    final double ka = (bearing - 90) * math.pi / 180;
    final Offset k = Offset(math.cos(ka), math.sin(ka)) * (r - 15);
    canvas.save();
    canvas.translate(k.dx, k.dy);
    canvas.rotate(-turn); // the building stays upright as the ring turns
    _kaaba(canvas, palette);
    canvas.restore();

    canvas.restore();

    // the fixed needle: the phone's forward direction, never turning
    final Paint needle = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = aligned ? palette.success : palette.accent;
    // The needle reaches the ring, so the Kaaba marker coming under its tip is
    // the moment the phone faces the qibla.
    canvas.drawLine(c + const Offset(0, -18), c + Offset(0, -(r - 34)), needle);
    final Path tip = Path()
      ..moveTo(c.dx, c.dy - (r - 26))
      ..lineTo(c.dx - 6, c.dy - (r - 38))
      ..lineTo(c.dx + 6, c.dy - (r - 38))
      ..close();
    canvas.drawPath(
      tip,
      Paint()..color = aligned ? palette.success : palette.accent,
    );

    // the fixed crosshair at the centre, which never turns with the ring
    final Paint hair = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = palette.inkTertiary;
    canvas.drawLine(c + const Offset(0, -11), c + const Offset(0, 11), hair);
    canvas.drawLine(c + const Offset(-11, 0), c + const Offset(11, 0), hair);
    canvas.drawCircle(c, 2.6, Paint()..color = palette.inkTertiary);
  }

  /// The Kaaba: a dark cube with its gold band and door, upright, at the
  /// origin of the current transform.
  void _kaaba(Canvas canvas, IqraPalette palette) {
    const double w = 20, h = 22;
    final RRect cube = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      const Radius.circular(3),
    );
    canvas.drawRRect(cube, Paint()..color = const Color(0xFF1B1A20));
    canvas.drawRRect(
      cube,
      Paint()
        ..color = palette.inkTertiary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: const Offset(0, -h / 2 + 6),
        width: w,
        height: 2.4,
      ),
      Paint()..color = palette.accent,
    );
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(0, 4), width: 4.5, height: 7),
      Paint()..color = const Color(0xFFF2F0EA),
    );
  }

  void _label(
    Canvas canvas,
    String s,
    Offset at,
    Color color,
    TextStyle style,
  ) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: s,
        style: style.copyWith(color: color),
      ),
      // Latin labels, read left to right even on an Arabic page.
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_QiblaPainter old) =>
      old.bearing != bearing ||
      old.heading != heading ||
      old.aligned != aligned;
}

/// The five recordings that ship with the build, each one hearable before it is
/// chosen. Nothing here is named after a reciter: the app knows which files it
/// carries, not who recorded them, and inventing a name would be worse than
/// numbering them.
class AdhanSoundsCard extends StatefulWidget {
  const AdhanSoundsCard({super.key, this.collapsible = false});

  /// On the Prayer tab the card sits under the table, where a full four-row
  /// chooser would push everything below it: it opens collapsed to one line
  /// that names the current recording, and expands on tap.
  final bool collapsible;

  // Not const: the names are the app's words, which change with the language.
  static List<String> get _names => <String>[
        Tr.t('الأول'),
        Tr.t('الثاني'),
        Tr.t('الثالث'),
        Tr.t('الرابع'),
        // The fifth recording is the one the owner said he will supply; the
        // row is here because the original build offers five, and its play
        // button waits for the file.
        Tr.t('الخامس'),
      ];

  /// How many recordings ship in `res/raw`. The rest of the rows are offered
  /// and selectable, but there is nothing to play yet.
  /// Five, not four: every row is a choice with a recording behind it, so none
  /// of them reads «قريبًا».
  static const int bundledRecordings = 5;

  @override
  State<AdhanSoundsCard> createState() => _AdhanSoundsCardState();
}

class _AdhanSoundsCardState extends State<AdhanSoundsCard>
    with WidgetsBindingObserver {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The players are prepared before the tap, one per recording, so the tap
    // itself is seekTo(0) plus start(). Preparing on open is what makes the
    // preview instant; releasing on leave and on background is what keeps that
    // from being a leak.
    unawaited(PrayerNotifications.instance.prepareAdhan());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(PrayerNotifications.instance.releaseAdhan());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      unawaited(PrayerNotifications.instance.releaseAdhan());
    } else if (state == AppLifecycleState.resumed && mounted) {
      unawaited(PrayerNotifications.instance.prepareAdhan());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final s = Settings.instance;
    final List<String> names = AdhanSoundsCard._names;
    final bool collapsed = widget.collapsible && !_open;
    return AnimatedBuilder(
      // Both: the chosen recording lives in Settings, and which preview is
      // playing lives in the notifications service. Listening to Settings
      // alone left every row showing its play triangle while a preview ran -
      // the state changed and the card never heard about it.
      animation: Listenable.merge(
          <Listenable>[s, PrayerNotifications.instance]),
      builder: (BuildContext context, _) => IqraCard(
        onTap: widget.collapsible ? () => setState(() => _open = !_open) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // The value and its arrow sit in the middle of the row's height,
            // not at the top of it, and one size up: beside a title and a line
            // under it they were reading as a caption stuck to the corner, and
            // the left edge looked empty (30 December).
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(Tr.t('صوت الأذان'), style: t.titleLarge),
                      if (collapsed)
                        Padding(
                          padding: const EdgeInsets.only(top: IqraSpace.s1),
                          child: Text(
                            Tr.t('اضغط لاختيار المؤذن أو سماعه'),
                            style: t.bodySmall
                                ?.copyWith(color: p.inkSecondary),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.collapsible)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          Tr.t('الأذان {n}', <String, String>{
                            'n': names[s.adhanRecording],
                          }),
                          style: t.bodyMedium?.copyWith(color: p.inkSecondary),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _open ? Icons.expand_less : Icons.expand_more,
                          size: 22,
                          color: p.inkSecondary,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (!collapsed) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                Tr.t('اختر التسجيل الذي يُسمع عند دخول الوقت. اسمع كل واحد قبل أن تختار.'),
                style: t.bodySmall?.copyWith(height: 1.6),
              ),
              const SizedBox(height: IqraSpace.s3),
              for (int i = 0; i < names.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: IqraSpace.s3),
                  child: InkWell(
                    onTap: () => s.setAdhanRecording(i),
                    borderRadius: BorderRadius.circular(IqraRadius.rSm),
                    child: Container(
                      padding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 4,
                      ),
                      decoration: BoxDecoration(
                        color: s.adhanRecording == i ? p.surfaceSunken : null,
                        borderRadius: BorderRadius.circular(IqraRadius.rSm),
                        border: Border.all(
                          color: s.adhanRecording == i
                              ? p.prayerNext
                              : p.hairline,
                          width: s.adhanRecording == i ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            PrayerNotifications.instance.previewing == i
                                ? Icons.graphic_eq
                                : s.adhanRecording == i
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: PrayerNotifications.instance.previewing == i
                                ? p.accent
                                : s.adhanRecording == i
                                ? p.prayerNext
                                : p.inkTertiary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              Tr.t('الأذان {n}', <String, String>{'n': names[i]}),
                              style: t.bodyLarge,
                            ),
                          ),
                          // All five recordings ship in res/raw, so every row
                          // plays. There is no «قريبًا» row left to fall back
                          // to; the fifth file is the owner's own.
                          IconButton(
                            tooltip:
                                PrayerNotifications.instance.previewing == i
                                ? Tr.t('إيقاف')
                                : Tr.t('اسمع'),
                            onPressed: () {
                              final n = PrayerNotifications.instance;
                              if (n.previewing == i) {
                                n.stopAdhan();
                              } else {
                                n.previewAdhan(i);
                              }
                            },
                            // 28 dp inside the IconButton's own 48 dp target:
                            // he asked for a bigger glyph, not a bigger button,
                            // and the row's height is set by the 48 dp box, so
                            // it does not move.
                            iconSize: 28,
                            icon: Icon(
                              PrayerNotifications.instance.previewing == i
                                  ? Icons.stop_circle_outlined
                                  : Icons.play_circle_outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The next alarm as a day and a clock time, in the reader's own numerals.
/// "آخر تنبيه: كان مجدولًا ١١:٥٦:٠٠ — أُطلق ١١:٥٧:٣١ | متأخر ٩١ ث". The pair is
/// the measurement; the difference is only arithmetic on it.


String _fireLabel(DateTime at) {
  final s = Settings.instance;
  final t = wallClock(at, s.effectiveTimeZone);
  final now = wallClock(appNow(), s.effectiveTimeZone);
  final sameDay =
      t.year == now.year && t.month == now.month && t.day == now.day;
  // The one formatter. This line used to convert the hour and leave the
  // minutes in Latin digits, which is exactly the «٢:٤٣» he reported.
  final clock = fmtTime(t, latin: s.latinDigits);
  if (sameDay) return Tr.t('اليوم {t}', <String, String>{'t': clock});
  final tomorrow = now.add(const Duration(days: 1));
  if (t.year == tomorrow.year &&
      t.month == tomorrow.month &&
      t.day == tomorrow.day) {
    return Tr.t('غدًا {t}', <String, String>{'t': clock});
  }
  return '${s.n(t.day)}/${s.n(t.month)} $clock';
}


class _BatteryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.midad;
    final n = PrayerNotifications.instance;
    final bool sleeping = n.standbyBucket == 40 || n.standbyBucket == 45;
    final bool wrong =
        n.powerKnown && (!n.ignoringOptimizations || n.backgroundRestricted);
    final bool gap = n.gapMissed > 0;
    final String line;
    if (!n.powerKnown) {
      // Why it matters and what to do, not just what failed: every row on this
      // screen says its benefit in one line. Without the reading the app cannot
      // promise the alert lands on time, and the card's own settings button is
      // the way out.
      line = Tr.t(
          'تعذّر قراءة حالة تحسين البطارية، فليس مضمونًا وصول التنبيه في وقته. استثني التطبيق يدويًا من «إعدادات البطارية».');
    } else if (!n.ignoringOptimizations) {
      line = Tr.t('أنت غير مستثنى من تحسين البطارية. النظام قد يؤخّر التنبيه أو يمنعه.');
    } else if (n.backgroundRestricted) {
      line = Tr.t('التطبيق مقيّد في الخلفية. افتح إعدادات التطبيق وأزل التقييد.');
    } else if (sleeping) {
      line = Tr.t('النظام وضع التطبيق في مجموعة نائمة. قد لا يصل التنبيه في وقته.');
    } else {
      line = Tr.t('التطبيق مستثنى من تحسين البطارية وغير مقيّد.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (n.shortTotal > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: IqraSpace.s2),
            child: IqraCard(
              color: p.errorContainer,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.error_outline, size: 20, color: p.error),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: Text(
                      Tr.t(
                        'لم تُثبَّت كل التنبيهات عند النظام، ناقص {list}. اضغط «أعِد الجدولة».',
                        <String, String>{'list': _shortList(n)},
                      ),
                      style: t.bodySmall?.copyWith(height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (gap)
          Padding(
            padding: const EdgeInsets.only(bottom: IqraSpace.s2),
            child: IqraCard(
              color: p.errorContainer,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.error_outline, size: 20, color: p.error),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: Text(
                      Tr.t('لم يصل تنبيه في وقته: النظام لم يسلّم سلسلة التنبيهات. '
                          'اضبط البطارية ثم اضغط «أعِد الجدولة».'),
                      style: t.bodySmall?.copyWith(height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        IqraCard(
          color: wrong ? p.warningContainer : p.surfaceRaised,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    wrong ? Icons.battery_alert : Icons.battery_saver,
                    size: 20,
                    color: wrong ? p.warning : p.inkTertiary,
                  ),
                  const SizedBox(width: IqraSpace.s3),
                  Expanded(
                    child: Text(line,
                        style: t.bodySmall?.copyWith(height: 1.6)),
                  ),
                ],
              ),
              if (wrong)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: n.openBatterySettings,
                    child: Text(Tr.t('إعدادات البطارية')),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Which series the platform refused, in words: the reminder is named first
/// because it is the one that went missing without a word.
String _shortList(PrayerNotifications n) {
  final List<String> parts = <String>[];
  if (n.shortSalawat > 0) {
    parts.add(Tr.t('الصلاة على النبي {n}',
        <String, String>{'n': Settings.instance.n(n.shortSalawat)}));
  }
  if (n.shortDaily > 0) {
    parts.add(Tr.t('رسالة اليوم {n}',
        <String, String>{'n': Settings.instance.n(n.shortDaily)}));
  }
  if (n.shortPrayer > 0) {
    parts.add(Tr.t('الصلاة {n}',
        <String, String>{'n': Settings.instance.n(n.shortPrayer)}));
  }
  return parts.join(Tr.isEnglish ? ', ' : '، ');
}

/// The one line a person needs: is an alert coming, and the single button that
/// fixes it. Everything technical lives behind «متقدم».
class _SimpleAlertsStatus extends StatelessWidget {
  const _SimpleAlertsStatus();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    final n = PrayerNotifications.instance;
    final bool notificationsOk = n.notificationsAllowed && !n.channelMuted;
    final bool armedGap = n.notificationsAllowed &&
        n.storedCount > 0 &&
        n.registeredCount < n.storedCount;
    final String line;
    final String action;
    final Future<void> Function()? run;
    if (!notificationsOk) {
      line = Tr.t('الإشعارات مقفولة. لن يصلك تنبيه الصلاة.');
      action = Tr.t('اسمح');
      run = n.requestPermissions;
    } else if (!n.exactAllowed) {
      line = Tr.t('التنبيه قد يتأخر دقيقة أو دقيقتين عن الأذان.');
      action = Tr.t('اسمح');
      run = n.openExactAlarmSettings;
    } else if (armedGap) {
      line = Tr.t('التنبيهات محتاجة ضبط من جديد.');
      action = Tr.t('اسمح');
      run = () async {
        await n.reschedule();
        await n.refreshArmed();
      };
    } else {
      // Nothing is wrong: the screen says nothing about the alert chain at
      // all. A line that says "everything is fine" is a line a person has to
      // read every time to learn nothing.
      return const SizedBox.shrink();
    }
    return IqraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                run == null ? Icons.check_circle_outline : Icons.notifications_off_outlined,
                size: 20,
                color: run == null ? p.success : p.warning,
              ),
              const SizedBox(width: IqraSpace.s2),
              Expanded(child: Text(line, style: t.bodyLarge)),
            ],
          ),
          if (run != null) ...<Widget>[
            const SizedBox(height: IqraSpace.s3),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: () {
                  run!();
                },
                child: Text(action),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
