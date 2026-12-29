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
    ' · محسوب': ' · calculated',
    '{a} من {b} صفحة · بقي {d}': '{a} of {b} pages · {d} left',
    '{c} · بدون هدف · {d}': '{c} · no target · {d}',
    '{d} وأنت على الخطة تمامًا.': '{d}, and you are exactly on plan.',
    '{d} وأنت متأخر {n} صفحة عن الخطة.': '{d}, and you are {n} pages behind plan.',
    '{d} وأنت متقدّم {n} صفحة على الخطة.': '{d}, and you are {n} pages ahead of plan.',
    '{n} ذكر': '{n} dhikr',
    '{s} · {b} علامة · {n} ملاحظة · {h} نطاق': '{s} · {b} bookmarks · {n} notes · {h} ranges',
    'آخر ما وصل': 'Last reached',
    'آية الأمس': 'Yesterday\'s verse',
    'آية صلاة {slot}': 'Prayer verse {slot}',
    'أبلغ عن ملاحظة على التفسير': 'Report a problem with the tafsir',
    'أثناء أي مكالمة لا صوت، بل اهتزاز وإشعار.': 'During a call: no sound, only a vibration and a notification.',
    'أحسنت بارك الله فيك': 'Well done, may Allah bless you',
    'أدِر الهاتف حتى تأتي الكعبة تحت المؤشر': 'Turn the phone until the Kaaba is under the marker',
    'أذان': 'Adhan',
    'أذكار الصباح': 'Morning adhkar',
    'أذكار المساء': 'Evening adhkar',
    'أنت غير مستثنى من تحسين البطارية — النظام قد يؤخّر التنبيه أو يمنعه.': 'This app is not exempt from battery optimisation — the system may delay or block the notification.',
    'أنت متجه إلى القبلة': 'You are facing the qibla',
    'أوقف الصوت': 'Stop the sound',
    'إخفاء': 'Hide',
    'إعادة': 'Repeat',
    'إعادة الضبط': 'Reset',
    'إعادة الفحص': 'Check again',
    'إعادة المعايرة': 'Recalibrate',
    'إعدادات البطارية': 'Battery settings',
    'إن انتفعْتَ به، فادعُ الله أن ينفع به، وأن يتقبّله خالصًا لوجهه الكريم.': 'If it benefits you, ask Allah that it benefit others, and that He accept it purely for His sake.',
    'إيقاف': 'Stop',
    'ابدأ القراءة': 'Start reading',
    'ابعد الهاتف عن المعادن. إن انحرف السهم فحرّكه على شكل رقم ٨ لإعادة المعايرة.': 'Keep the phone away from metal. If the arrow drifts, move it in a figure of eight to recalibrate.',
    'احذف الموعد': 'Delete the appointment',
    'اختر التسجيل الذي يُسمع عند دخول الوقت. اسمع كل واحد قبل أن تختار.': 'Choose the recording played when the time arrives. Listen to each one before you choose.',
    'اختر قارئًا': 'Choose a reciter',
    'اذكر': 'Dhikr',
    'اسمع': 'Listen',
    'اسمع الصوت': 'Listen to the sound',
    'اضغط لاختيار المؤذن أو سماعه': 'Tap to choose the muezzin or hear it',
    'افتح في المصحف': 'Open in the mushaf',
    'اكتب ذكرك': 'Write your own dhikr',
    'الآيات {r}': 'Verses {r}',
    'الآية {n}': 'Verse {n}',
    'الأذان {n}': 'Adhan {n}',
    'الأذونات': 'Permissions',
    'الأول': 'First',
    'الاتجاه غير موثوق — اضبط البوصلة': 'Direction is unreliable — calibrate the compass',
    'الاهتزاز مغلق من إعدادات النظام': 'Vibration is off in the system settings',
    'البيانات': 'Data',
    'التاريخ الهجري على تقويم أم القرى': 'Hijri date on the Umm al-Qura calendar',
    'التالي: {t}': 'Next: {t}',
    'التبديل إلى المظهر الداكن': 'Switch to the dark theme',
    'التبديل إلى المظهر الفاتح': 'Switch to the light theme',
    'التطبيق مبني على حزم مفتوحة المصدر، ولكل حزمة ترخيصها. ': 'The app is built on open-source packages, and each package carries its own licence. ',
    'التطبيق مستثنى من تحسين البطارية وغير مقيّد.': 'The app is exempt from battery optimisation and unrestricted.',
    'التطبيق مقيّد في الخلفية — افتح إعدادات التطبيق وأزل التقييد.': 'The app is restricted in the background — open the app settings and remove the restriction.',
    'التفسير': 'Tafsir',
    'التنبيهات غير مضبوطة بعد': 'Notifications are not set up yet',
    'التنبيهات مضبوطة': 'Notifications are set up',
    'التنبيهات والأذان': 'Notifications and adhan',
    'الثالث': 'Third',
    'الثاني': 'Second',
    'الجدولة': 'Scheduling',
    'الجزء {j}': 'Juz {j}',
    'الحجم المختار هو حجم النص على الصفحة. وإذا لم يتّسع النص لإطار الصفحة عند حجم أكبر، تُمرَّر الصفحة عموديًا ولا تُصغَّر.': 'The size you choose is the size of the text on the page. If the text no longer fits the page frame at a larger size, the page scrolls instead of shrinking.',
    'الخصوصية': 'Privacy',
    'الذكر': 'Dhikr',
    'الذكر والهدف': 'Dhikr and target',
    'الرابع': 'Fourth',
    'الصباح': 'Morning',
    'الصباح والمساء': 'Morning and evening',
    'الصوت': 'Sound',
    'العرض': 'Display',
    'العلامات': 'Bookmarks',
    'الفارق {d}': 'Difference {d}',
    'الفارق أقل من درجة': 'Less than a degree apart',
    'المساء': 'Evening',
    'المساعدة والأسئلة الشائعة': 'Help and FAQ',
    'المسبحة': 'Tasbih',
    'المشاركة': 'Sharing',
    'المصادر والتراخيص': 'Sources and licences',
    'المصحف': 'Mushaf',
    'المظهر': 'Theme',
    'المظهر وحجم الخط': 'Theme and text size',
    'الملاحظات': 'Notes',
    'المواعيد': 'Appointments',
    'النسخ الاحتياطي والاستعادة': 'Backup and restore',
    'النظام وضع التطبيق في مجموعة نائمة — قد لا يصل التنبيه في وقته.': 'The system put the app in a sleeping group — the notification may not arrive on time.',
    'الهدف': 'Target',
    'الهدف {n}': 'Target {n}',
    'اليوم {t}': 'Today {t}',
    'اهتزاز': 'Vibrate',
    'بدون ذكر': 'No dhikr',
    'بدون هدف': 'No target',
    'بدون هدف — العدّ مستمر': 'No target — counting continues',
    'بقي': 'Left',
    'بقي من الأيام': 'Days left',
    'بلغت {n} — تابع أو أعد الضبط': 'You reached {n} — continue or reset',
    'بيانات الأذكار غير متاحة': 'The adhkar data is not available',
    'تحميل': 'Download',
    'تراخيص البرمجيات المفتوحة': 'Open-source licences',
    'تشخيص التنبيهات': 'Notification diagnostics',
    'تشغيل': 'Play',
    'تعذّر إرسال البلاغ. نُسخ النص إلى الحافظة، ويمكنك إرساله إلى {e}.': 'The report could not be sent. The text was copied to the clipboard, and you can send it to {e}.',
    'تعذّر حساب المواقيت': 'The prayer times could not be calculated',
    'تعذّر قراءة حالة تحسين البطارية على هذا الجهاز.': 'The battery-optimisation state could not be read on this device.',
    'تلاوة': 'Recitation',
    'تم ضبط البوصلة.': 'The compass is calibrated.',
    'توقفت عند الآية {a} · صفحة {p}': 'You stopped at verse {a} · page {p}',
    'حجم خط المصحف': 'Mushaf text size',
    'حدِّد موعدًا': 'Set an appointment',
    'حرّك الهاتف على شكل رقم ٨ حتى يستقر السهم.': 'Move the phone in a figure of eight until the arrow settles.',
    'حسب إعلان دار الإفتاء المصرية': 'Per the announcement of Dar al-Ifta al-Misriyyah',
    'حسب النظام': 'Per the system',
    'حقوق النشر': 'Copyright',
    'داكن': 'Dark',
    'دليل المستخدم': 'User guide',
    'ذكر آخر…': 'Another dhikr…',
    'رملي': 'Sand',
    'ستعود للمراجعة غدًا.': 'It comes back for review tomorrow.',
    'سهرتُ عليه ليالٍ، وتعبْتُ فيه، ولم أُرد به دنيا.': 'I sat up with it for nights, worked hard on it, and sought no worldly gain from it.',
    'شارك التطبيق': 'Share the app',
    'شروط النشر عند QuranEnc': 'QuranEnc publishing terms',
    'صامت': 'Silent',
    'صوت الأذان': 'Adhan sound',
    'عدد المرات في اليوم': 'Times a day',
    'على الخطة': 'On plan',
    'غدًا {t}': 'Tomorrow {t}',
    'فاتح': 'Light',
    'فيه نسخة جديدة من التطبيق': 'A new version of the app is available',
    'قرأت': 'Read',
    'قرأت {p} صفحة في {d} من ٧ أيام': 'You read {p} pages on {d} of 7 days',
    'قريب من القبلة · دقة البوصلة متوسطة': 'Close to the qibla · compass accuracy is medium',
    'لا': 'No',
    'لا أذكار في هذا القسم': 'No adhkar in this section',
    'لا أذكار هنا': 'No adhkar here',
    'لا تفسير متاح لهذه الآية على هذا الجهاز.': 'No tafsir is available for this verse on this device.',
    'لا نتائج لـ «{q}»': 'No results for «{q}»',
    'لم تبدأ بعد': 'Not started yet',
    'لم تبدأ خطة بعد — ابدأ خطة': 'No plan yet — start a plan',
    'لم تختر قارئًا بعد': 'You have not chosen a reciter yet',
    'لم تُثبَّت بيانات هذا القسم.': 'This section is not installed.',
    'لم تُثبَّت قاعدة الأذكار على هذا الجهاز.': 'The adhkar database is not installed on this device.',
    'لم تُثبَّت كل التنبيهات عند النظام — ناقص {list}. اضغط «أعِد الجدولة».': 'Not every notification was registered with the system — missing {list}. Tap «Reschedule».',
    'لم تُحدَّد المواعيد بعد': 'The times are not set yet',
    'لم يصل أي تنبيه بعد': 'No notification has arrived yet',
    'لم يُحدَّد الموقع': 'No location set',
    'لم يُعثر على فصل الصباح والمساء في البيانات المثبّتة.': 'The morning and evening section was not found in the installed data.',
    'لم يُفتح المتصفح. العنوان: https://quranenc.com/ar/home': 'The browser did not open. The address: https://quranenc.com/ar/home',
    'لم يُفتح المتصفح. العنوان: https://quranenc.com/ar/home/contact_us': 'The browser did not open. The address: https://quranenc.com/ar/home/contact_us',
    'لون صفحة المصحف': 'Mushaf page colour',
    'ليلي': 'Night',
    'ما في هذه الشاشة': 'What this screen holds',
    'ما يُقرأ في الصباح. والذكر المشترك بين الصباح والمساء يظهر فيهما.': 'What is read in the morning. A dhikr shared by morning and evening appears in both.',
    'ما يُقرأ في المساء. والذكر المشترك بين الصباح والمساء يظهر فيهما.': 'What is read in the evening. A dhikr shared by morning and evening appears in both.',
    'متأخر {n} عن الخطة': '{n} behind plan',
    'متقدّم {n} على الخطة': '{n} ahead of plan',
    'مشاركة': 'Share',
    'مكتبتي': 'My library',
    'منبّهات مضت بلا وصول: {a} من {b}': 'Alarms that passed without arriving: {a} of {b}',
    'مُفعَّلة · {n} مواعيد': 'On · {n} times',
    'مُفعَّلة · لم تُحدَّد المواعيد': 'On · times not set',
    'نص الصلاة على النبي': 'The salawat text',
    'نعم': 'Yes',
    'هذا الأسبوع': 'This week',
    'هذا العمل صدقةٌ لوجه الله تعالى.': 'This work is given for the sake of Allah.',
    'هذا الفصل فارغ في البيانات المثبّتة.': 'This section is empty in the installed data.',
    'هذا بيان ملكية التطبيق، وليس ترخيصًا للمحتوى.': 'This is a statement of who owns the app, not a licence for the content.',
    'هذه الصفحة تصف ما يفعله التطبيق فعلًا. إن وجدت جملة هنا لا تطابق ما تراه، فالمشكلة في الجملة، وأبلغ عنها.': 'This page describes what the app actually does. If a sentence here does not match what you see, the sentence is wrong — please report it.',
    'هزاز': 'Vibrate',
    'هل حفظت آية أمس؟': 'Did you memorise yesterday\'s verse?',
    'وإن وجدتَ فيه خطأً فسدِّده لي، وإن وجدتَ فيه خيرًا فانشره.': 'If you find a mistake in it, correct it for me; if you find good in it, pass it on.',
    'ورق': 'Paper',
    'ولا تنسَني من دعوةٍ صادقة؛ فربَّ دعوةٍ بظهر الغيب تُغيّر كل شيء.': 'And do not forget me in a sincere prayer; a prayer made in my absence can change everything.',
  };

  /// Whether the language row is offered in More. False in every build that
  /// ships: the conversion is not finished, and a half-English app reads to a
  /// person as work that was cut off mid-way. The tests set it to reach the row.
  static bool languageRowEnabled = false;

  /// Whether a string has an English entry yet. Used by the coverage test that
  /// keeps this table honest as the tree is converted.
  static bool hasEnglish(String ar) => _en.containsKey(ar);
}
