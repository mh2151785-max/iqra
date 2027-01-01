// The month, on the home screen, with a day you can choose.
//
// This is the card he picked: the month as a real grid, every cell carrying the
// day of the calendar being shown and the other calendar's day beneath it, the
// day he taps filled with the accent, today a quiet outline, a holiday run as
// one shape with its name inside it, and a line at the foot that answers the
// question about the chosen day.
//
// Every date comes from HijriService.dateOf: the stored announcement inside the
// month it vouches for, then the bundled Egyptian table, then Umm al-Qura. The
// status that comes back decides how a holiday is drawn, so a projection is
// never presented with an announcement's confidence.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/hijri_date.dart';
import '../data/hijri_table.dart';
import '../data/holidays.dart';
import 'direction.dart';

/// One day in the grid.
class CalendarDay {
  const CalendarDay({
    required this.greg,
    required this.hDay,
    required this.hMonth,
    required this.hYear,
    required this.status,
  });

  final DateTime greg;
  final int hDay;
  final int hMonth;
  final int hYear;
  final HijriStatus status;

  String? get holiday => holidayName(hMonth, hDay);
  bool get projected => status == HijriStatus.projection;
}

CalendarDay calendarDayOf(DateTime greg) {
  final DateTime d = DateTime(greg.year, greg.month, greg.day);
  final HijriDate h = HijriService.instance.dateOf(d);
  return CalendarDay(
    greg: d,
    hDay: h.day,
    hMonth: h.month,
    hYear: h.year,
    status: h.status,
  );
}

/// The days of the Hijri month that holds [anyDay].
List<CalendarDay> hijriMonthDays(DateTime anyDay) {
  final HijriDate h = HijriService.instance.dateOf(anyDay);
  DateTime d = DateTime(anyDay.year, anyDay.month, anyDay.day - (h.day - 1));
  final List<CalendarDay> out = <CalendarDay>[];
  for (int i = 0; i < 31; i++) {
    final CalendarDay c = calendarDayOf(d);
    if (c.hMonth != h.month || c.hYear != h.year) break;
    out.add(c);
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return out;
}

/// The days of the Gregorian month [year]-[month].
List<CalendarDay> gregorianMonthDays(int year, int month) {
  final int len = DateTime(year, month + 1, 0).day;
  return <CalendarDay>[
    for (int i = 1; i <= len; i++) calendarDayOf(DateTime(year, month, i)),
  ];
}

/// Consecutive days of one holiday.
class MonthRun {
  const MonthRun(this.name, this.first, this.last, this.projected);
  final String name;
  final DateTime first;
  final DateTime last;
  final bool projected;
  int get days => last.difference(first).inDays + 1;
}

List<MonthRun> holidayRuns(List<CalendarDay> days) {
  final List<MonthRun> out = <MonthRun>[];
  for (final CalendarDay d in days) {
    final String? n = d.holiday;
    if (n == null) {
      continue;
    }
    if (out.isNotEmpty &&
        out.last.name == n &&
        d.greg.difference(out.last.last).inDays == 1) {
      final MonthRun last = out.removeLast();
      out.add(MonthRun(n, last.first, d.greg, last.projected));
    } else {
      out.add(MonthRun(n, d.greg, d.greg, d.projected));
    }
  }
  return out;
}

/// The next marked day strictly after [from].
({String name, DateTime date, int days, bool projected})? nextHoliday(
    DateTime from) {
  DateTime d = DateTime(from.year, from.month, from.day);
  for (int i = 0; i < 400; i++) {
    final CalendarDay c = calendarDayOf(d);
    final String? n = c.holiday;
    if (n != null) {
      return (name: n, date: d, days: i, projected: c.projected);
    }
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return null;
}

String _hijriMonthName(int m) => hijriMonthName(m);

/// A number in the language's digits. A named helper, so no string literal is
/// built inside another one's interpolation.
String _n(int v) => ar('$v');

String _span(DateTime a, DateTime b) => a == b
    ? fmtDayMonth(a)
    : '${_n(a.day)} ${Tr.t('إلى')} ${_n(b.day)} '
        '${gregorianMonthName(b.month)}';

/// The line at the foot: the chosen day when there is one, the month's holiday
/// otherwise, and the next holiday when the month has none.
String footLineFor(List<CalendarDay> days, DateTime today, DateTime? chosen) {
  if (chosen != null) {
    final CalendarDay c = calendarDayOf(chosen);
    final String hol = c.holiday == null ? '' : ' · ${Tr.t(c.holiday!)}';
    return '${weekdayAr(chosen)} ${fmtGregorian(chosen)} · '
        '${_n(c.hDay)} ${_hijriMonthName(c.hMonth)} ${_n(c.hYear)} '
        '${Tr.t('هـ')}$hol';
  }
  final List<MonthRun> runs = holidayRuns(days);
  if (runs.isNotEmpty) {
    final MonthRun longest = runs.reduce((MonthRun a, MonthRun b) =>
        b.days > a.days ? b : a);
    return '${Tr.t(longest.name)} · ${_span(longest.first, longest.last)}'
        '${longest.projected ? ' · ${Tr.t('متوقع')}' : ''}';
  }
  final ({String name, DateTime date, int days, bool projected})? after =
      nextHoliday(DateTime(days.last.greg.year, days.last.greg.month,
          days.last.greg.day + 1));
  if (after == null) {
    return '';
  }
  return '${Tr.t('التالي')}: ${Tr.t(after.name)} · ${fmtDayMonth(after.date)}'
      '${after.projected ? ' · ${Tr.t('متوقع')}' : ''}';
}

/// H: the month, and the day he chooses in it.
class HomeMonthCard extends StatefulWidget {
  const HomeMonthCard({
    super.key,
    this.now,
    this.showFoot = true,
    this.weekOnly = false,
    this.collapsible = false,
    this.trailing,
  });

  /// Injectable clock, so a frame can stand on a day it chose.
  final DateTime Function()? now;

  /// False draws the month alone, with no line at the foot.
  final bool showFoot;

  /// True draws the week instead of the month: the fallback for the home screen.
  final bool weekOnly;

  /// True opens the card as one date line in the card's clothes, and a tap
  /// unfolds the month in place. The owner rejected an always-open calendar:
  /// he wants the date card he had, inside a card, that opens when he taps it.
  final bool collapsible;

  /// A control that belongs to the screen but sits in the card's title row, so
  /// it cannot float outside the card's edge and squeeze the grid. The home
  /// screen puts the light/dark moon here.
  final Widget? trailing;

  @override
  State<HomeMonthCard> createState() => _HomeMonthCardState();
}

class _HomeMonthCardState extends State<HomeMonthCard> {
  bool _hijri = true;
  late bool _open = !widget.collapsible;
  bool _down = false;
  DateTime? _anchor;
  DateTime? _chosen;

  DateTime get _today {
    final DateTime n = (widget.now ?? DateTime.now)();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get _shown => _anchor ?? _today;

  List<CalendarDay> _days() {
    if (widget.weekOnly) {
      final DateTime t = _shown;
      final DateTime start =
          DateTime(t.year, t.month, t.day - (t.weekday % 7));
      return <CalendarDay>[
        for (int i = 0; i < 7; i++)
          calendarDayOf(DateTime(start.year, start.month, start.day + i)),
      ];
    }
    if (_hijri) {
      return hijriMonthDays(_shown);
    }
    return gregorianMonthDays(_shown.year, _shown.month);
  }

  void _move(int dir) {
    setState(() {
      final DateTime t = _shown;
      if (widget.weekOnly) {
        _anchor = DateTime(t.year, t.month, t.day + 7 * dir);
        return;
      }
      if (_hijri) {
        final List<CalendarDay> days = hijriMonthDays(t);
        final DateTime edge = dir < 0 ? days.first.greg : days.last.greg;
        _anchor = DateTime(edge.year, edge.month, edge.day + dir);
      } else {
        _anchor = DateTime(t.year, t.month + dir, 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color bg = cs.primaryContainer;
    final Color edge = Color.alphaBlend(cs.primary.withValues(alpha: 0.30), bg);
    final Color band = Color.alphaBlend(cs.primary.withValues(alpha: 0.26), bg);
    final List<CalendarDay> days = _days();
    if (days.isEmpty) {
      return const SizedBox.shrink();
    }
    final DateTime first = days.first.greg;
    final CalendarDay firstDay = days.first;
    final String hijriTitle = '${_hijriMonthName(firstDay.hMonth)} '
        '${_n(firstDay.hYear)} ${Tr.t('هـ')}';
    // A hijri month does not line up with a Gregorian one, so a single
    // Gregorian month under it reads as a mistake: Rajab 1448 is 10 December
    // to 8 January, and «ديسمبر ٢٠٢٦» alone under it looks like the card thinks
    // it is still December. Name both ends when it crosses.
    final String gregTitle = first.month == days.last.greg.month
        ? '${gregorianMonthName(first.month)} ${_n(first.year)}'
        : '${gregorianMonthName(first.month)} ${_n(first.year)} '
            '– ${gregorianMonthName(days.last.greg.month)} '
            '${_n(days.last.greg.year)}';
    final String title = widget.weekOnly
        ? '${_n(days.first.greg.day)} ${Tr.t('إلى')} '
            '${_n(days.last.greg.day)} '
            '${gregorianMonthName(days.last.greg.month)}'
        : (_hijri ? hijriTitle : gregTitle);
    final String subtitle = widget.weekOnly
        ? '${_n(firstDay.hDay)} ${Tr.t('إلى')} ${_n(days.last.hDay)} '
            '${_hijriMonthName(firstDay.hMonth)}'
        : (_hijri ? gregTitle : hijriTitle);
    final double ts =
        (MediaQuery.textScalerOf(context).scale(46) / 46).clamp(1.0, 1.35);
    final double ch = (widget.weekOnly ? 52 : 46) * ts;
    final List<List<CalendarDay?>> weeks = _weeks(days, widget.weekOnly);

    final bool open = !widget.collapsible || _open;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(IqraRadius.rCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // The whole card is the control when it can fold: the owner asked for
        // the date card to open on a tap, not for a chevron to hunt.
        onTap: widget.collapsible
            ? () => setState(() => _open = !_open)
            : null,
        // A card this size needs to answer the finger: the ripple alone is
        // invisible on it, so the whole surface darkens while it is held.
        onHighlightChanged: widget.collapsible
            ? (bool v) => setState(() => _down = v)
            : null,
        child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(IqraRadius.rCard),
          color: _down ? Color.alphaBlend(const Color(0x14000000), bg) : null,
          border: Border.all(color: edge),
        ),
        padding: const EdgeInsets.all(IqraSpace.s4),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!open)
              _closedHeader(context)
            else ...<Widget>[
            Row(
              children: <Widget>[
                _chevron(context, previous: true, onTap: () => _move(-1)),
                Expanded(
                  child: InkWell(
                    key: const Key('swap-calendars'),
                    onTap: widget.weekOnly
                        ? null
                        : () => setState(() => _hijri = !_hijri),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(title,
                              key: const Key('month-title'),
                              style: t.titleMedium?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: p.onAccentContainer)),
                          const SizedBox(height: 1),
                          Text(subtitle,
                              style: t.labelSmall?.copyWith(
                                  fontSize: 11.5, color: p.inkTertiary)),
                        ],
                      ),
                    ),
                  ),
                ),
                _chevron(context, previous: false, onTap: () => _move(1)),
                if (widget.trailing != null) ...<Widget>[
                  const SizedBox(width: IqraSpace.s1),
                  widget.trailing!,
                ],
                if (widget.collapsible) _toggle(context),
              ],
            ),
            const SizedBox(height: IqraSpace.s3),
            Row(
              children: <Widget>[
                for (final String w in const <String>[
                  'ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س',
                ])
                  Expanded(
                    child: Center(
                      child: Text(Tr.t(w),
                          style: t.labelSmall?.copyWith(
                              fontSize: 11, color: p.inkTertiary)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: IqraSpace.s2),
            LayoutBuilder(builder: (BuildContext c, BoxConstraints k) {
              const double gap = 2;
              final double cw = (k.maxWidth - 6 * gap) / 7;
              double width(_Band b) =>
                  (b.end - b.start + 1) * cw + (b.end - b.start) * gap;
              double left(_Band b) => k.maxWidth - (b.end + 1) * cw - b.end * gap;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int w = 0; w < weeks.length; w++) ...<Widget>[
                    Builder(builder: (BuildContext _) {
                      final List<_Band> bands = _bands(weeks, w);
                      bool named(int i) =>
                          bands.any((_Band b) =>
                              i >= b.start && i <= b.end && width(b) >= 70);
                      return SizedBox(
                        height: ch,
                        child: Stack(
                          children: <Widget>[
                            for (final _Band b in bands)
                              Positioned(
                                left: left(b),
                                width: width(b),
                                top: 0,
                                bottom: 0,
                                child: DecoratedBox(
                                  key: Key('band-${_iso(b.first)}-${_iso(b.last)}'),
                                  decoration: BoxDecoration(
                                    color: b.projected ? null : band,
                                    border: b.projected
                                        ? Border.all(
                                            color: p.onAccentContainer
                                                .withValues(alpha: 0.55),
                                            width: 1.2)
                                        : null,
                                    borderRadius: BorderRadius.horizontal(
                                      left: Radius.circular(
                                          b.joinsBelow ? 0 : 12),
                                      right: Radius.circular(
                                          b.joinsAbove ? 0 : 12),
                                    ),
                                  ),
                                ),
                              ),
                            for (final _Band b in bands)
                              if (width(b) >= 70)
                                Positioned(
                                  left: left(b),
                                  width: width(b),
                                  bottom: 3,
                                  height: 12,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                        b.projected
                                            ? '${b.name} · ${Tr.t('متوقع')}'
                                            : b.name,
                                        maxLines: 1,
                                        style: t.labelSmall?.copyWith(
                                            fontSize: 9,
                                            height: 1.1,
                                            fontWeight: FontWeight.w600,
                                            color: p.onAccentContainer)),
                                  ),
                                ),
                            Row(
                              children: <Widget>[
                                for (int i = 0; i < 7; i++) ...<Widget>[
                                  SizedBox(
                                    width: cw,
                                    height: ch,
                                    child: weeks[w][i] == null
                                        ? const SizedBox.shrink()
                                        : _cell(context, weeks[w][i]!,
                                            named: named(i), ch: ch),
                                  ),
                                  if (i < 6) const SizedBox(width: gap),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    if (w < weeks.length - 1) const SizedBox(height: gap),
                  ],
                ],
              );
            }),
            if (widget.showFoot) ...<Widget>[
              const SizedBox(height: IqraSpace.s3),
              Container(height: 1, color: p.hairline),
              const SizedBox(height: IqraSpace.s3),
              Text(
                  footLineFor(days, _today,
                      _chosen == null ? null : calendarDayOf(_chosen!).greg),
                  key: const Key('foot-line'),
                  maxLines: 2,
                  style: t.bodySmall?.copyWith(
                      fontSize: 12.5, color: p.inkSecondary)),
            ],
            ],
          ],
          ),
          ),
        ),
      ),
    );
  }

  /// The card shut: the date line it replaced, at the size it had, in the
  /// card's clothes - one hijri line and the Gregorian day under it.
  Widget _closedHeader(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final DateTime d = _today;
    final HijriDate hd = HijriService.instance.dateOf(d);
    final bool latin = Settings.instance.latinDigits;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(fmtHijriDate(hd, d, latin: latin),
                  key: const Key('closed-hijri'),
                  style: t.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: p.onAccentContainer)),
              const SizedBox(height: 2),
              Text(fmtGregorian(d, latin: latin),
                  key: const Key('closed-gregorian'),
                  // Not a caption: the second half of the date, at the size the
                  // card's own foot line uses and in a colour that reads.
                  style: t.bodySmall?.copyWith(
                      fontSize: 12.5, color: p.inkSecondary)),
            ],
          ),
        ),
        if (widget.trailing != null) widget.trailing!,
        _toggle(context),
      ],
    );
  }

  /// One chevron for the whole card: down when the month is folded away, up
  /// when it is open. The two rows are one date, not two controls.
  Widget _toggle(BuildContext context) {
    final IqraPalette p = context.midad;
    final bool open = !widget.collapsible || _open;
    return Semantics(
      button: true,
      label: open ? Tr.t('إغلاق') : Tr.t('فتح'),
      child: InkResponse(
        key: const Key('toggle-calendar'),
        onTap: () => setState(() => _open = !_open),
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            size: 20,
            color: p.inkTertiary,
          ),
        ),
      ),
    );
  }

  Widget _chevron(BuildContext context,
      {required bool previous, required VoidCallback? onTap}) {
    final IqraPalette p = context.midad;
    return Semantics(
      button: true,
      label: previous ? Tr.t('السابق') : Tr.t('التالي'),
      child: InkResponse(
        key: Key(previous ? 'prev-month' : 'next-month'),
        onTap: onTap,
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: previous
              ? chevronBackward(context, size: 18, color: p.inkTertiary)
              : chevronForward(context, size: 18, color: p.inkTertiary),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, CalendarDay d,
      {required bool named, required double ch}) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final DateTime today = _today;
    final bool isToday = d.greg.year == today.year &&
        d.greg.month == today.month &&
        d.greg.day == today.day;
    final bool chosen = _chosen != null &&
        d.greg.year == _chosen!.year &&
        d.greg.month == _chosen!.month &&
        d.greg.day == _chosen!.day;
    final bool hol = d.holiday != null;
    final Color ink = chosen
        ? cs.onPrimary
        : (isToday || hol ? p.onAccentContainer : p.ink);
    return GestureDetector(
      key: Key('cell-${_iso(d.greg)}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _chosen = d.greg),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: chosen ? p.accent : null,
          borderRadius: BorderRadius.circular(10),
          border: isToday && !chosen
              ? Border.all(
                  color: p.onAccentContainer.withValues(alpha: 0.45), width: 1.2)
              : null,
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: 4,
              left: 0,
              right: 0,
              child: Text(ar('${_hijri ? d.hDay : d.greg.day}'),
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(
                      fontSize: 17.5,
                      height: 1.05,
                      fontWeight: FontWeight.w600,
                      color: ink)),
            ),
            if (!named)
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: Text(ar('${_hijri ? d.greg.day : d.hDay}'),
                    textAlign: TextAlign.center,
                    style: t.labelSmall?.copyWith(
                        fontSize: 10,
                        height: 1.15,
                        color: chosen
                            ? cs.onPrimary.withValues(alpha: 0.82)
                            : p.inkTertiary)),
              ),
          ],
        ),
      ),
    );
  }

  List<List<CalendarDay?>> _weeks(List<CalendarDay> days, bool single) {
    final List<List<CalendarDay?>> weeks = <List<CalendarDay?>>[];
    List<CalendarDay?> row = List<CalendarDay?>.filled(7, null);
    int col = days.first.greg.weekday % 7;
    for (final CalendarDay d in days) {
      row[col] = d;
      col++;
      if (col == 7) {
        weeks.add(row);
        row = List<CalendarDay?>.filled(7, null);
        col = 0;
      }
    }
    if (col != 0) weeks.add(row);
    return weeks;
  }

  String? _name(List<List<CalendarDay?>> weeks, int w, int i) {
    if (w < 0 || w >= weeks.length) return null;
    return weeks[w][i]?.holiday;
  }

  List<_Band> _bands(List<List<CalendarDay?>> weeks, int w) {
    final List<_Band> out = <_Band>[];
    int i = 0;
    while (i < 7) {
      final String? n = _name(weeks, w, i);
      if (n == null) {
        i++;
        continue;
      }
      final int start = i;
      while (i + 1 < 7 && _name(weeks, w, i + 1) == n) {
        i++;
      }
      out.add(_Band(
        start,
        i,
        start == 0 && _name(weeks, w - 1, 6) == n,
        i == 6 && _name(weeks, w + 1, 0) == n,
        n,
        weeks[w][start]!.greg,
        weeks[w][i]!.greg,
        weeks[w][start]!.projected,
      ));
      i++;
    }
    return out;
  }

  static String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _Band {
  const _Band(this.start, this.end, this.joinsAbove, this.joinsBelow, this.name,
      this.first, this.last, this.projected);
  final int start;
  final int end;
  final bool joinsAbove;
  final bool joinsBelow;
  final String name;
  final DateTime first;
  final DateTime last;
  final bool projected;
}
