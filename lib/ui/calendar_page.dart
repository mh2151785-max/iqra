// The month on its own page, pushed from the home screen's date pill.
//
// The owner rejected a calendar that opened on the home screen: the date stays
// one line up there, and the month he can read in full lives here, one back tap
// away. Everything on it is the card that was already verified - the Egyptian
// holiday bands, the projected band, the chosen day, today's quiet outline, the
// foot line and the Gregorian span under the hijri month.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import 'month_calendar.dart';

class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key, this.now});

  /// Injectable clock, so a frame can stand on a day it chose.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('التقويم'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IqraSpace.s6,
          IqraSpace.s4,
          IqraSpace.s6,
          IqraSpace.s6,
        ),
        children: <Widget>[HomeMonthCard(now: now)],
      ),
    );
  }
}
