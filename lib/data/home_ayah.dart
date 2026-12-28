// The ayah banner on home: which verse shows, and when it changes.
//
// Only references live here. The text is never typed into the app - it is read
// from the bundled mushaf by (surah, ayah), so the banner can never drift from
// the scripture or normalise it. A reference that does not resolve is dropped
// from the set, never filled in.
//
// The set is curated for what a person needs on opening an app: mercy,
// patience, gratitude, comfort, the nearness of Allah, the worth of reading.
// Nothing about punishment, and nothing that reads as a ruling taken out of
// context. It is deliberately longer than two months so a reader does not
// learn the order.
//
// Every reference here fits the banner at 3 lines or fewer at 360 dp. Verses
// that needed four or more were dropped rather than shrinking the type for
// them: a verse set smaller than its neighbours reads as a different weight.
import 'dart:math' as math;

import 'content.dart';
import 'daily_message.dart';
import 'prayer.dart';

class AyahRef {
  const AyahRef(this.surah, this.ayah);
  final int surah;
  final int ayah;
}

/// Curated references, in no meaningful order: the day picks by index.
const List<AyahRef> homeAyahRefs = <AyahRef>[
  AyahRef(2, 152), // فاذكروني أذكركم
  AyahRef(2, 153), // إن الله مع الصابرين
  AyahRef(2, 156), // إنا لله وإنا إليه راجعون
  AyahRef(2, 186), // وإذا سألك عبادي عني فإني قريب
  AyahRef(2, 216), // وعسى أن تكرهوا شيئا وهو خير لكم
  AyahRef(3, 8), // لا تزغ قلوبنا بعد إذ هديتنا
  AyahRef(3, 31), // إن كنتم تحبون الله فاتبعوني
  AyahRef(3, 139), // ولا تهنوا ولا تحزنوا
  AyahRef(3, 173), // حسبنا الله ونعم الوكيل
  AyahRef(3, 200), // اصبروا وصابروا
  AyahRef(4, 103), // إن الصلاة كانت على المؤمنين كتابا موقوتا
  AyahRef(5, 35), // وابتغوا إليه الوسيلة
  AyahRef(7, 56), // وادعوه خوفا وطمعا
  AyahRef(7, 180), // ولله الأسماء الحسنى فادعوه بها
  AyahRef(8, 46), // واصبروا إن الله مع الصابرين
  AyahRef(9, 51), // قل لن يصيبنا إلا ما كتب الله لنا
  AyahRef(10, 57), // قد جاءتكم موعظة من ربكم
  AyahRef(12, 87), // ولا تيأسوا من روح الله
  AyahRef(13, 28), // ألا بذكر الله تطمئن القلوب
  AyahRef(14, 7), // لئن شكرتم لأزيدنكم
  AyahRef(14, 40), // رب اجعلني مقيم الصلاة
  AyahRef(16, 97), // فلنحيينه حياة طيبة
  AyahRef(17, 78), // أقم الصلاة لدلوك الشمس
  AyahRef(17, 82), // وننزل من القرآن ما هو شفاء ورحمة
  AyahRef(18, 10), // ربنا آتنا من لدنك رحمة
  AyahRef(18, 24), // وقل عسى أن يهدين ربي
  AyahRef(18, 46), // المال والبنون زينة الحياة الدنيا
  AyahRef(20, 25), // رب اشرح لي صدري
  AyahRef(20, 114), // وقل رب زدني علما
  AyahRef(21, 87), // لا إله إلا أنت سبحانك
  AyahRef(21, 107), // وما أرسلناك إلا رحمة للعالمين
  AyahRef(23, 118), // وقل رب اغفر وارحم
  AyahRef(25, 63), // وعباد الرحمن الذين يمشون على الأرض هونا
  AyahRef(25, 74), // ربنا هب لنا من أزواجنا وذرياتنا قرة أعين
  AyahRef(26, 83), // رب هب لي حكما وألحقني بالصالحين
  AyahRef(27, 62), // أمن يجيب المضطر إذا دعاه
  AyahRef(28, 24), // رب إني لما أنزلت إلي من خير فقير
  AyahRef(29, 69), // والذين جاهدوا فينا لنهدينهم سبلنا
  AyahRef(30, 17), // فسبحان الله حين تمسون
  AyahRef(30, 21), // ومن آياته أن خلق لكم من أنفسكم أزواجا
  AyahRef(31, 17), // يا بني أقم الصلاة
  AyahRef(33, 41), // يا أيها الذين آمنوا اذكروا الله ذكرا كثيرا
  AyahRef(33, 56), // إن الله وملائكته يصلون على النبي
  AyahRef(35, 15), // يا أيها الناس أنتم الفقراء إلى الله
  AyahRef(35, 29), // إن الذين يتلون كتاب الله
  AyahRef(39, 9), // قل هل يستوي الذين يعلمون
  AyahRef(39, 53), // قل يا عبادي الذين أسرفوا
  AyahRef(40, 44), // وأفوض أمري إلى الله
  AyahRef(40, 60), // وقال ربكم ادعوني أستجب لكم
  AyahRef(41, 34), // ادفع بالتي هي أحسن
  AyahRef(48, 1), // إنا فتحنا لك فتحا مبينا
  AyahRef(49, 13), // إن أكرمكم عند الله أتقاكم
  AyahRef(50, 16), // ونحن أقرب إليه من حبل الوريد
  AyahRef(51, 56), // وما خلقت الجن والإنس إلا ليعبدون
  AyahRef(53, 39), // وأن ليس للإنسان إلا ما سعى
  AyahRef(55, 60), // هل جزاء الإحسان إلا الإحسان
  AyahRef(59, 18), // يا أيها الذين آمنوا اتقوا الله
  AyahRef(59, 24), // هو الله الخالق البارئ المصور
  AyahRef(62, 10), // فإذا قضيت الصلاة فانتشروا
  AyahRef(64, 11), // وما أصاب من مصيبة إلا بإذن الله
  AyahRef(65, 3), // ومن يتوكل على الله فهو حسبه
  AyahRef(73, 8), // واذكر اسم ربك وتبتل إليه تبتيلا
  AyahRef(76, 9), // إنما نطعمكم لوجه الله
  AyahRef(87, 14), // قد أفلح من تزكى
  AyahRef(89, 27), // يا أيتها النفس المطمئنة
  AyahRef(90, 17), // وتواصوا بالمرحمة
  AyahRef(92, 5), // فأما من أعطى واتقى
  AyahRef(93, 3), // ما ودعك ربك وما قلى
  AyahRef(93, 5), // ولسوف يعطيك ربك فترضى
  AyahRef(93, 11), // وأما بنعمة ربك فحدث
  AyahRef(94, 1), // ألم نشرح لك صدرك
  AyahRef(94, 5), // فإن مع العسر يسرا
  AyahRef(94, 6), // إن مع العسر يسرا
  AyahRef(95, 4), // لقد خلقنا الإنسان في أحسن تقويم
  AyahRef(96, 1), // اقرأ باسم ربك الذي خلق
  AyahRef(96, 3), // اقرأ وربك الأكرم
  AyahRef(99, 7), // فمن يعمل مثقال ذرة خيرا يره
  AyahRef(103, 3), // وتواصوا بالحق وتواصوا بالصبر
  AyahRef(108, 1), // إنا أعطيناك الكوثر
  AyahRef(110, 3), // فسبح بحمد ربك واستغفره
  AyahRef(112, 1), // قل هو الله أحد
  AyahRef(112, 2), // الله الصمد
];

/// The verse for a given moment: one per day, the same all day, changing at
/// local midnight. Derived from the date rather than stored, so it cannot skip
/// a day, repeat early, or disagree with a second device.
///
/// The epoch is a fixed local date, and the index counts whole local days from
/// it: `DateTime(y, m, d)` already drops the time of day, so the value changes
/// once, at midnight, and never inside a day.
AyahRef homeAyahForDay(DateTime now) {
  final DateTime day = DateTime(now.year, now.month, now.day);
  final int index = day.difference(DateTime(2026, 1, 1)).inDays;
  return homeAyahRefs[math.max(0, index) % homeAyahRefs.length];
}


/// The day's message, resolved once at startup so the banner paints on the
/// first frame instead of a frame later.
///
/// It holds one day only: a card asked for a different day than the one it
/// warmed returns null and loads its own verse, so a stale entry can never be
/// shown as today's.
class HomeAyahCache {
  HomeAyahCache._();
  static final HomeAyahCache instance = HomeAyahCache._();

  DailyMessage? _message;
  Ayah? _ayah;
  String _surahName = '';
  int? _day;

  /// Resolves the message for [now] and its text. A reference that does not
  /// resolve leaves the cache empty rather than filling it with a blank.
  Future<void> preload(DateTime now) async {
    final DailyMessage m = messageFor(
      now: now,
      today: PrayerService.instance.today,
      ayahCount: homeAyahRefs.length,
    );
    final AyahRef ref = m.ayah;
    final Ayah? a = await Content.instance.ayahAt(ref.surah, ref.ayah);
    if (a == null) return;
    _ayah = a;
    _surahName = Content.instance.surahNameOf(a.surah);
    _message = m;
    _day = dayNumber(now);
  }

  /// What is held for [now]'s day, or null when nothing is held for that day.
  ({DailyMessage message, Ayah? ayah, String surahName})? forDay(DateTime now) {
    final DailyMessage? m = _message;
    if (m == null || _day != dayNumber(now)) return null;
    return (message: m, ayah: _ayah, surahName: _surahName);
  }
}
