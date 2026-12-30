// The line a person reads about the last alert.
//
// Shared by the alerts card and the diagnostics page so there is one wording,
// not two: "المغرب: كان مجدولًا ٥:٠١:٠٠ م — أُطلق ٥:٠١:٠٩ م · متأخر ٩ ث".

import '../core/format.dart';
import '../core/strings.dart';
import '../core/settings.dart';
import '../core/time_zone.dart';

String firedLabel(Map<String, dynamic> e) {
  final s = Settings.instance;
  final int armed = (e['armed'] as num?)?.toInt() ?? 0;
  final int fired = (e['fired'] as num?)?.toInt() ?? 0;
  final int late = (e['lateMs'] as num?)?.toInt() ?? 0;
  String hms(int ms) {
    if (ms <= 0) return '—';
    final DateTime t = wallClock(
      DateTime.fromMillisecondsSinceEpoch(ms),
      s.effectiveTimeZone,
    );
    return fmtClockSeconds(t, latin: s.latinDigits);
  }

  // Whole seconds, truncated: the log prints the fire at second precision, so
  // a 1.5 s delay shown between «٥:١٦:٠٠» and «٥:١٦:٠١» read as 2 and
  // contradicted the two times on the same line.
  final int secs = late.abs() ~/ 1000;
  final String verdict = armed <= 0
      ? ''
      : late == 0
      ? Tr.t(' · في وقته')
      : late > 0
      ? Tr.t(' · متأخر {n} ث', <String, String>{'n': s.n(secs)})
      : Tr.t(' · مبكر {n} ث', <String, String>{'n': s.n(secs)});
  final String name = (e['title'] as String?)?.trim() ?? '';
  final String outcome = (e['outcome'] as String?) ?? '';
  final String why = switch (outcome) {
    'permission' => Tr.t(' · لم يُنشر: الإشعارات موقوفة للتطبيق'),
    'channel' => Tr.t(' · لم يُنشر: قناة التنبيه موقوفة'),
    'service' => Tr.t(' · لم يُنشر: تعذّر بدء تشغيل الصوت'),
    'error' => Tr.t(' · لم يُنشر: خطأ'),
    _ => '',
  };
  final String head = name.isEmpty ? Tr.t('تنبيه') : name;
  return Tr.t('{head}: كان مجدولًا {armed} — أُطلق {fired}', <String, String>{
      'head': head,
      'armed': hms(armed),
      'fired': hms(fired),
    }) + verdict + why;
}
