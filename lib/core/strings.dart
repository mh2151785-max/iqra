// The app's own words, in the language the person chose.
//
// The Arabic literal is the key. A call site asks for the string it already
// says, and this table answers in English when English is chosen and with the
// Arabic itself when there is no translation yet. That is deliberate: a missing
// entry can never blank a screen or show a key name to a person, and the tree
// can be converted one file at a time instead of needing a migration that
// breaks everything until it is finished.
//
// Content is never translated and never passes through here: the mushaf, the
// surah names in the reader, the adhkar and the tasbih phrases are Arabic in
// both languages, because they are what the app is for.
import 'package:flutter/widgets.dart';

import 'settings.dart';

/// The copyright line: one string for the app and for the manifest, so the
/// About page and the OS's own record of the app cannot disagree. The year is
/// written here, not computed: a computed year would change on its own in
/// January while the manifest's copy stayed behind.
const String kCopyright = '© 2026 M.Hossam — جميع الحقوق محفوظة';

class Tr {
  Tr._();

  /// The chosen language: 'ar' (the default) or 'en'.
  static String get language => Settings.instance.language;

  static bool get isEnglish => language == 'en';

  /// The direction the app's own chrome runs in. The mushaf and the adhkar put
  /// their own [Directionality] around their text, so they stay right-to-left
  /// even when the chrome is English.
  static TextDirection get dir =>
      isEnglish ? TextDirection.ltr : TextDirection.rtl;

  /// The word for [ar] in the chosen language, with `{name}` placeholders
  /// replaced from [vars].
  static String t(String ar, [Map<String, String>? vars]) {
    String out = isEnglish ? (_en[ar] ?? ar) : ar;
    if (vars != null && vars.isNotEmpty) {
      vars.forEach((String k, String v) {
        out = out.replaceAll('{$k}', v);
      });
    }
    return out;
  }

  /// A phrase whose English is a different shape of the same fact rather than
  /// a translation of the Arabic: `Tr.either('Days left', 'بقي')` reads «بقي»
  /// in Arabic and "Days left" in English. It exists for the places where the
  /// two languages arrange the words differently - the khatma's day column
  /// carries its unit in the label in English and in the value in Arabic - and
  /// never as a place to keep copy out of the map above.
  static String either(String en, String ar) => isEnglish ? en : ar;

  /// English for the strings that have been converted so far. An entry appears
  /// here only when a call site asks for it, so this grows with the tree.
  static const Map<String, String> _en = <String, String>{
    'متأخر يومًا': 'One day late',
    'متأخر يومين': 'Two days late',
    'وإذا كان عندك أكثر من نطاق مستحق سألك عنها كلها في جلسة واحدة، ويقول لك كم بقي منها.':
        'If more than one range is due, the app asks you about all of them in one sitting and tells you how many are left.',
    'تضيف ما تحفظه، ويسألك عنه بعد يوم، ثم يبعد.': 'You add what you are memorising; the app asks you about it a day later, then less often.',
    'كيف يعمل الحفظ؟': 'How does memorisation work?',
    'تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها.': 'You add a surah and the ayat you are memorising, and it appears in the list with its date.',
    'يسألك عنها بعد يوم، ثم يبعد السؤال كلما ثبت حفظك.': 'The app asks you about it a day later, then asks less often as your memorisation holds.',
    '«حفظتُه» يبعد السؤال، و«يحتاج مراجعة» يجعله غدًا.': '«I have memorised it» pushes the question further out; «needs review» brings it back tomorrow.',
    'فهمت': 'Got it',
    'مستحق اليوم': 'Due today',
    'بعد ذلك': 'After that',
    'متأخر {d}': '{d} late',
    'غدًا': 'Tomorrow',
    'بعد {n} أيام': 'In {n} days',
    'قيد الحفظ': 'Being memorised',
    'محفوظ': 'Memorised',
    'حفظتُه': 'I have memorised it',
    'يحتاج مراجعة': 'Needs review',
    'تم — سيسألك عنه غدًا': 'Done — it will be asked tomorrow',
    'تم — سيسألك عنه بعد {n} أيام': 'Done — it will be asked in {n} days',
    'لم تُضِف شيئًا بعد': 'Nothing added yet',
    'اختر سورة ونطاق آيات تحفظها.': 'Choose a surah and a range of ayat to memorise.',
    'سيظهر النطاق هنا مع موعده.': 'The range will appear here with its date.',
    'سيُسجَّل: {s} {r} · {n} آيات · أول مراجعة غدًا': 'Will be saved: {s} {r} · {n} ayat · first review tomorrow',
    'آخر سؤال {d}': 'Last asked {d}',
    'حفظته': 'I have memorised it',
    'محتاج أراجعه': 'I need to review it',
    'خلصت': 'Done',
    'مراجعة واحدة النهارده.': 'One review today.',
    '{n} مراجعات النهارده.': '{n} reviews today.',
    '{i} من {n}': '{i} of {n}',
    'سؤال الحفظ اليومي بقى عن النطاق الذي تحفظه فعلًا: «نعم» تدخله جدول المراجعة، و«لا» ترجعه إلى الغد حتى تحفظه.':
        'The daily memorisation question is now about the range you are actually memorising: «yes» puts it into the review schedule, and «no» brings it back tomorrow until you have it.',
    'الحفظ': 'Memorisation',
    'مراجعة الحفظ': 'Memorisation review',
    'هل حفظت هذه الآية؟': 'Have you memorised this ayah?',
    'الصلاة على النبي': 'Salawat on the Prophet',
    'من «المزيد» ثم «التنبيهات والأذان» تختار لكل صلاة نمط تنبيهها: أذان، أو هزاز، أو صامت.':
        'From «More», then «Notifications and adhan», you choose each prayer’s alert mode: adhan, vibrate, or silent.',
    'وفي الصفحة نفسها مفتاح «إظهار آية الصلاة في الإشعارات»، وقسم «الصلاة على النبي».':
        'The same page carries the switch «Show the prayer ayah in notifications» and the «Salawat on the Prophet» section.',
    'إن لم يصل تنبيه، فالبطاقة أعلى الصفحة تقول السبب: الإشعارات غير مسموح بها، أو القناة موقوفة في إعدادات أندرويد، وزرّها يفتح الصفحة التي تُضبط منها.':
        'If an alert does not arrive, the card at the top of the page says why: notifications are not allowed, or the channel is muted in Android settings, and its button opens the page where it is set.',
    'صفحة لكل جزء من التطبيق. افتح الصفحة التي تريدها، وإن كان عندك سؤال فصفحة «المساعدة والأسئلة الشائعة» في «المزيد» تجيب عن المتكرر منها.':
        'One page for each part of the app. Open the one you want, and if you have a question, «Help and FAQ» in «More» answers the common ones.',
    // The shell's tabs.
    'الرئيسية': 'Home',
    'الصلاة': 'Prayer',
    'القرآن': 'Quran',
    'الأذكار': 'Adhkar',
    'المزيد': 'More',

    // The language control itself.
    'اللغة': 'Language',
    'العربية': 'Arabic',
    'الإنجليزية': 'English',



    'اقرأ': 'iqra',
    'تابعنا على تيك توك': 'Follow us on TikTok',
    'عن اقرأ': 'About iqra',
    'متابعة أذكار اليوم': "Continue today's adhkar",
    'صفحة': 'page',

    'الفجر': 'Fajr',
    'الشروق': 'Sunrise',
    'الظهر': 'Dhuhr',
    'العصر': 'Asr',
    'المغرب': 'Maghrib',
    'العشاء': 'Isha',

    'متبقية': 'remaining',

    'إصدار جديد متاح الآن': 'A new version is available',
    'حدّث التطبيق لتحصل على آخر التحسينات.': 'Update the app to get the latest improvements.',
    'الإصدار {v} من اقرأ جاهز للتنزيل. حدّث التطبيق لتحصل على آخر التحسينات.': 'Version {v} of iqra is ready to download. Update the app to get the latest improvements.',
    'تنزيل التحديث': 'Download the update',
    'لاحقًا': 'Later',





    'القبلة': 'Qibla',



    '{n} ذكرًا في {h}': '{n} adhkar in {h}',
    ' · اكتمل {n}': ' · {n} done',



    'التحديثات': 'Updates',
    'إصدار جديد متاح: {v}': 'New version available: {v}',
    'أنت على أحدث إصدار': 'You are on the newest version',
    'تعذّر الفحص الآن — تحقق من اتصالك': 'Could not check just now - check your connection',
    'لم يُفحص بعد': 'Not checked yet',



    // Words every screen needs.
    'حسنًا': 'OK',
    'إلغاء': 'Cancel',
    'حفظ': 'Save',
    'حذف': 'Delete',
    'إضافة': 'Add',
    'تم': 'Done',
    'رجوع': 'Back',
    'التالي': 'Next',
    'السابق': 'Previous',
    'إغلاق': 'Close',
    'فتح': 'Open',
    'بحث': 'Search',
    'الإعدادات': 'Settings',
    'عن التطبيق': 'About',
    'المصادر': 'Sources',
    'مساعدة': 'Help',
    'نسخ احتياطي': 'Backup',
    'تشخيص': 'Diagnostics',
    // The daily message and its notification.
    'بعد الفجر': 'After Fajr',
    'النهار': 'Daytime',
    'بعد المغرب': 'After Maghrib',
    'قبل النوم': 'Before sleep',
    'الرسالة اليومية — {slot}': 'Daily message — {slot}',
    'الرسالة القرآنية اليومية': 'The daily Quran message',
    'إشعار صامت يعرض آية اليوم ومرجعها، في النوافذ التي تختارها.':
        'A silent notification showing the day\'s verse and its reference, in the windows you choose.',
    'تنبيه بالرسالة اليومية': 'Notify me of the daily message',
    'البطاقة في الرئيسية تعرض الرسالة دائمًا؛ هذا الإعداد للتنبيه وحده.':
        'The card on home always shows the message; this setting is for the notification alone.',
    'أقصى عدد في اليوم': 'At most per day',
    'التنبيهات التي ستصل: {n} في اليوم': '{n} a day',
    '{n} تنبيه في اليوم، وكل تنبيه بآية مختلفة، ولا تتكرر الآية نفسها مرتين.':
        '{n} a day, and each one carries a different verse - never the same '
            'verse twice.',
    'اخترتَ {n}، والمفعَّل {m} نافذة، فالحد الأعلى {e}.':
        'You chose {n} and {m} windows are on, so the most you get is {e}.',
    'أقل': 'Fewer',
    'أكثر': 'More',
    'لا نافذة مفعّلة — لن يصل تنبيه': 'No window is on, so nothing will be sent',
    'الإشعارات مغلقة: يبقى الاختيار محفوظًا، ولا يصل شيء حتى تسمح بها من البطاقة أعلاه.':
        'Notifications are off: your choice is saved, and nothing arrives until you allow them in the card above.',
    'حُفظت الرسالة': 'Message saved',
    'أُزيلت من المحفوظ': 'Removed from saved',
    'من التفسير': 'From the tafsir',
    'المصدر: {s}': 'Source: {s}',
    'محفوظة': 'Saved',
    'مشاركة الآية': 'Share the ayah',
    'مشاركة الصورة': 'Share the picture',
    'سورة {s} · الآية {a}': 'Surah {s} · ayah {a}',
    '{s} · الآية {a}': '{s} · ayah {a}',
    'حجم الصفحة': 'Page size',
    'صغير': 'Small',
    'متوسط': 'Medium',
    'كبير': 'Large',
    'أكبر': 'Largest',
  };

  /// Whether the language row is offered in More. False in every build that
  /// ships: the conversion is not finished, and a half-English app reads to a
  /// person as work that was cut off mid-way. The tests set it to reach the row.
  static bool languageRowEnabled = false;

  /// Whether a string has an English entry yet. Used by the coverage test that
  /// keeps this table honest as the tree is converted.
  static bool hasEnglish(String ar) => _en.containsKey(ar);
}
