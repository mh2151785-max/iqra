// The week, quietly: how many pages were read and on how many days. No points,
// no streak to break, no comparison with anyone - and it does not exist until
// there is a week to describe.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import '../core/strings.dart';
import '../data/reading_log.dart';
import 'widgets.dart';

class WeeklySummaryCard extends StatelessWidget {
  const WeeklySummaryCard({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ReadingLog log = ReadingLog.instance;
    if (!log.hasWeek(now)) return const SizedBox.shrink();
    final List<({String day, int pages})> week = log.week(now);
    final int pages = week.fold<int>(0, (int a, ({String day, int pages}) d) => a + d.pages);
    final int days = week.where((({String day, int pages}) d) => d.pages > 0).length;
    final int most = week.fold<int>(1, (int a, ({String day, int pages}) d) => d.pages > a ? d.pages : a);
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final Settings s = Settings.instance;
    return IqraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(Tr.t('هذا الأسبوع'), style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            Tr.t('قرأت {p} صفحة في {d} من ٧ أيام', <String, String>{
              'p': s.n(pages),
              'd': s.n(days),
            }),
            style: t.bodySmall?.copyWith(height: 1.6),
          ),
          const SizedBox(height: IqraSpace.s3),
          // Seven bars, one per day, tallest for the busiest day. A shape, not
          // a score: nothing here is compared with anyone.
          SizedBox(
            height: 34,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (final ({String day, int pages}) d in week)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Container(
                        height: d.pages == 0
                            ? 3
                            : 6 + 28 * (d.pages / most),
                        decoration: BoxDecoration(
                          color: d.pages == 0
                              ? p.borderControl
                              : p.prayerNext.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
