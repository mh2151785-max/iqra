// The Islamic holidays the app marks on the calendar, and nothing else.
//
// Eleven days across seven holidays, as the owner agreed them on 1 January:
// 1 Ramadan; 1, 2 and 3 Shawwal (Eid al-Fitr); 9 Dhu al-Hijjah (Arafat day);
// 10, 11, 12 and 13 Dhu al-Hijjah (Eid al-Adha); 1 Muharram (the Hijri new
// year); 10 Muharram (Ashura); 12 Rabi al-Awwal (the Mawlid). Islamic only:
// no civil list, no national days.
//
// The days are Hijri month and day, never a Gregorian date. The calendar
// converts them through the same HijriService the header uses, so a holiday
// moves with the announcement instead of being pinned to a day of the
// Gregorian year.
import '../core/strings.dart';

const int _muharram = 1;
const int _rabiAwwal = 3;
const int _ramadan = 9;
const int _shawwal = 10;
const int _dhulHijjah = 12;

/// The holiday [day] falls on in Hijri month [month], or null for an ordinary
/// day. Consecutive days of one holiday carry the same name, which is what
/// makes them one run on the calendar.
String? holidayName(int month, int day) {
  if (month == _ramadan && day == 1) return Tr.t('أول رمضان');
  if (month == _shawwal && day >= 1 && day <= 3) return Tr.t('عيد الفطر');
  if (month == _dhulHijjah && day == 9) return Tr.t('يوم عرفة');
  if (month == _dhulHijjah && day >= 10 && day <= 13) return Tr.t('عيد الأضحى');
  if (month == _muharram && day == 1) return Tr.t('رأس السنة الهجرية');
  if (month == _muharram && day == 10) return Tr.t('عاشوراء');
  if (month == _rabiAwwal && day == 12) return Tr.t('المولد النبوي');
  return null;
}

/// True for every day the calendar marks.
bool isHoliday(int month, int day) => holidayName(month, day) != null;
