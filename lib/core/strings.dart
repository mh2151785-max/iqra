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
    '{city}، {country}': '{city}, {country}',
    'المصحف {n} صفحة. اختر بعدد الأيام أو بتاريخ الانتهاء، وسنحسب لك ورد كل يوم.':
        'The mushaf is {n} pages. Choose a number of days or an end date, and the daily portion is worked out for you.',
    '{n} يوم': '{n} days',
    'لا سجل بعد. كل ورد تسجّله هنا يبقى محفوظًا، ويبقى حتى لو غيّرت الخطة.':
        'No record yet. Every portion you log here is kept, and stays even if you change the plan.',
    'لا توجد نسخ بعد.': 'No backups yet.',
    'بايت': 'bytes',
    'ك.ب': 'KB',
    'م.ب': 'MB',
    'أُنشئت نسخة احتياطية.': 'A backup was created.',
    'تعذّر إنشاء النسخة. تحقّق من مساحة التخزين.':
        'The backup could not be created. Check the storage space.',
    'استعادة النسخة': 'Restore the backup',
    'إلغاء': 'Cancel',
    'استعادة': 'Restore',
    'استُعيدت البيانات.': 'The data was restored.',
    'تعذّرت الاستعادة.': 'The restore failed.',
    'جاهزة للمشاركة — أرسلها إلى بريدك أو إلى Drive.':
        'Ready to share — send it to your mail or to Drive.',
    'تعذّرت المشاركة على هذا الجهاز.': 'Sharing failed on this device.',
    'مشاركة النسخة': 'Share the backup',
    'النسخة تحفظ ما لا يمكن استرجاعه بعد حذف التطبيق: الختمة، والعلامات، والملاحظات، ونطاقات الحفظ، والمسبحة، والإعدادات. التلاوة تُبثّ ولا تُحفظ على الجهاز، فليس منها شيء في النسخة.':
        'A backup keeps what cannot be recovered after the app is deleted: the khatma, the bookmarks, the notes, the memorisation ranges, the tasbih and the settings. The recitation is streamed and never stored on the device, so none of it is in the backup.',
    'تبقى النسخة داخل مجلد التطبيق حتى تُشاركها إلى مكان آخر. أندرويد لا يسمح لمدير الملفات بالوصول إلى هذا المجلد، فزر المشاركة هو الطريق الوحيد لإخراجها، وهو أيضًا الطريق لإرجاعها عبر «استعادة من ملف».':
        'The backup stays inside the app’s own folder until you share it somewhere else. Android does not let a file manager reach that folder, so the share button is the only way out, and the same route brings it back through «Restore from a file».',
    'صفحة المصحف بمقاس الورق الأصلي: نفس عدد السطور ونفس مواضع الآيات.':
        'The mushaf page at the paper’s own size: the same number of lines and the same verse positions.',
    'شاشة تعريف بخمس صفحات عند أول تشغيل.':
        'A five-page introduction on first launch.',
    'شيت «آية الأمس» وشيت «أحسنت بارك الله فيك».':
        'The «Yesterday’s verse» sheet and the «Well done» sheet.',
    '«المزيد» أقسام أوضح، وصفحة «تراخيص البرمجيات المفتوحة».':
        '«More» in clearer groups, and an «Open-source licences» page.',
    'وضع الحفظ: تتبّع الورد اليومي وتذكير بالمراجعة.':
        'Memorisation mode: track the daily portion and be reminded to review.',
    'إشعارات الصلاة والأذان بمصدر صوتي محلي.':
        'Prayer notifications and the adhan from a local sound source.',
    '{p} صفحة في {d}': '{p} pages in {d}',
    'أي نحو {n} صفحة كل يوم، حتى {date}.': 'About {n} pages a day, until {date}.',
    'ابدأ ختمة': 'Start a khatma',
    'المصحف 604 صفحة. اختر بعدد الأيام أو بتاريخ الانتهاء، وسنحسب لك الورد اليومي.':
        'The mushaf is 604 pages. Choose a number of days or an end date, and the daily portion is worked out for you.',
    'بعدد الأيام': 'By days',
    'بتاريخ الانتهاء': 'By end date',
    '30 يوم': '30 days',
    '60 يوم': '60 days',
    '90 يوم': '90 days',
    '180 يوم': '180 days',
    'أيام': 'days',
    'أو اكتب عددًا آخر': 'Or type another number',
    'ابدأ الختمة': 'Start the khatma',
    'ما قرأته': 'What you have read',
    'لا سجل بعد. كل ورد تسجّله هنا يبقى محفوظًا، ويبقى حتى لو غيّرت الجهاز.':
        'No record yet. Every portion you log here is kept, and stays even if you change device.',
    'كيف يعمل الحفظ؟': 'How does memorisation work?',
    'تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها. يسألك عنها في وقتها، وتُسجَّل مراجعتها.':
        'You add a surah and the verses you are memorising, and they appear in the list with their date. It asks you at the time, and the review is logged.',
    'فهمت': 'Got it',
    'لم تُضِف شيئًا بعد': 'Nothing added yet',
    'اختر سورة ونطاق آيات تحفظها. سيظهر النطاق هنا مع موعده.':
        'Choose a surah and the range of verses you are memorising. The range appears here with its date.',
    'نطاق جديد': 'New range',
    'الحفظ والمراجعة': 'Memorisation and review',
    'إنشاء نسخة الآن': 'Create a backup now',
    'استعادة من ملف': 'Restore from a file',
    'النسخ الموجودة': 'Existing backups',
    'تعذّر قراءة مجلد النسخ.': 'The backup folder could not be read.',
    'النسخ الاحتياطي والاستعادة': 'Backup and restore',
    'صغير': 'Small',
    'متوسط': 'Medium',
    'كبير': 'Large',
    'أكبر': 'Larger',
    'الأكبر': 'Largest',
    'ليل': 'Night',
    '{d} من الشمال · {c}': '{d} from north · {c}',
    'المواقيت محسوبة على طريقة الهيئة المصرية العامة للمساحة، بزوايا {a}، لموقع المدينة المختارة.':
        'The times are calculated by the Egyptian General Authority of Survey, with angles {a}, for the chosen city.',
    'فجر الغد': "Tomorrow's Fajr",
    'ينتهي وقت الفجر': 'Fajr time ends',
    'الآن': 'Now',
    'لاحقًا —': 'Later —',
    'إشعارات التطبيق مسموحة': 'App notifications are allowed',
    'إشعارات التطبيق غير مسموحة — لن يصلك تنبيه':
        'App notifications are not allowed — no alert will arrive',
    'التنبيه المضبوط مسموح — يصل في وقته':
        'Exact alarms are allowed — the alert arrives on time',
    'الإشعارات مغلقة، ولذلك لا شيء مجدول. اسمح بها من الزر أدناه وسيُجدول التنبيه فورًا.':
        'Notifications are off, so nothing is scheduled. Allow them from the button below and the alert is scheduled at once.',
    'صامت: إشعار بلا صوت ولا اهتزاز. هزاز: اهتزاز بلا صوت. أذان: يُسمع الأذان عند دخول الوقت.':
        'Silent: a notification with no sound and no vibration. Vibrate: vibration without sound. Adhan: the call is heard when the time arrives.',
    'الإشعارات مغلقة: ما تختاره هنا يُحفظ، ولا يصل شيء حتى تسمح بها من البطاقة أعلاه.':
        'Notifications are off: what you choose here is saved, and nothing arrives until you allow them from the card above.',
    'تعذّر قراءة حالة تحسين البطارية — يعني مش مضمون إن التنبيه يوصل في وقته. استثني التطبيق يدويًا من «إعدادات البطارية».':
        'Battery optimisation could not be read — the alert is not guaranteed on time. Exclude the app by hand from «Battery settings».',
    // The screen chrome the English sweep found still Arabic on 29 December:
    // the More page's groups, the alerts page's own headings and the prayer
    // page's names. Content is not here - the mushaf, the surah names, the
    // adhkar and the dua stay Arabic in both languages.
    'صفحة لكل جزء من التطبيق': 'A page for every part of the app',
    'التنبيهات والصلاة': 'Alerts and prayer',
    'القراءة': 'Reading',
    'بياناتك': 'Your data',
    'آيه الجديد': "What's new",
    'عن iqra': 'About iqra',
    'حالة الإشعارات': 'Notification status',
    'لم يستجب النظام للسؤال — أعد الفحص': 'The system did not answer — check again',
    'التنبيه المضبوط غير مسموح — قد يتأخر الوقت قليلًا':
        'Exact alarms are not allowed — the time may be a little late',
    'السماح بالإشعارات': 'Allow notifications',
    'إعدادات الإشعارات': 'Notification settings',
    'السماح بالتنبيه المضبوط': 'Allow exact alarms',
    'تنبيه كل صلاة': 'Alert for every prayer',
    'الصلاة': 'Prayer',
    'الصلاة القادمة': 'Next prayer',
    'لكل الصلوات': 'For all prayers',
    'انتهى': 'Ended',
    'انتهى وقت الفجر': 'Fajr time has ended',
    'لا أذان': 'No adhan',
    'طريقة الحساب': 'Calculation method',
    'الهيئة المصرية العامة للمساحة': 'Egyptian General Authority of Survey',
    'متابعة القراءة': 'Continue reading',
    'متابعة': 'Continue',
    'الختمة': 'Khatma',
    'متأخر يومًا': 'One day late',
    'متأخر يومين': 'Two days late',
    'وإذا كان عندك أكثر من نطاق مستحق سألك عنها كلها في جلسة واحدة، ويقول لك كم بقي منها.':
        'If more than one range is due, the app asks you about all of them in one sitting and tells you how many are left.',
    'تضيف ما تحفظه، ويسألك عنه بعد يوم، ثم يبعد.': 'You add what you are memorising; the app asks you about it a day later, then less often.',
    'تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها.': 'You add a surah and the ayat you are memorising, and it appears in the list with its date.',
    'يسألك عنها بعد يوم، ثم يبعد السؤال كلما ثبت حفظك.': 'The app asks you about it a day later, then asks less often as your memorisation holds.',
    '«حفظتُه» يبعد السؤال، و«يحتاج مراجعة» يجعله غدًا.': '«I have memorised it» pushes the question further out; «needs review» brings it back tomorrow.',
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
    'آية صلاة {slot}': '{slot} verse',
    'أبلغ عن ملاحظة على التفسير': 'Report a problem with the tafsir',
    'أثناء أي مكالمة لا صوت، بل اهتزاز وإشعار.': 'During a call: no sound, only a vibration and a notification.',
    'أحسنت بارك الله فيك': 'Well done, may Allah bless you',
    'أدِر الهاتف حتى تأتي الكعبة تحت المؤشر': 'Turn the phone until the Kaaba is under the marker',
    'أذان': 'Adhan',
    'تكبير': 'Takbir',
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
    'توقفت عند الآية {a} · صفحة {p}': 'Verse {a} · page {p}',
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
    'آية الصلاة': 'The prayer verse',
    'آية الصلاة: آية لكل صلاة من الصلوات الخمس، تتغيّر بعد الأذان بعشر دقائق، وتحملها البطاقة في الرئيسية والإشعار معًا.': 'The prayer verse: one verse for each of the five prayers, changing ten minutes after the adhan, carried by the card on Home and by the notification together.',
    'الإشعار وحده يُشغَّل ويُوقَف من «التنبيهات والأذان» بمفتاح «إظهار آية الصلاة في الإشعارات»، وهو إشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.': 'The notification alone is switched on and off from «Alerts and Adhan» with the «Show the prayer verse in notifications» switch, and it is a silent notification; the card on Home shows the verse at all times.',
    'قسم «الصلاة على النبي» في صفحة التنبيهات يُفعّل تذكيرًا بها: عدد المرات في اليوم من واحدة إلى خمس، والمواعيد التي تضيفها أنت؛ ولا مواعيد افتراضية.': 'The «Salawat on the Prophet» section on the Alerts page turns on a reminder for it: the number of times a day from one to five, and the times you add yourself; there are no default times.',
    'كيف تقرأ المصحف': 'How to read the mushaf',
    'من تبويب «القرآن» افتح بطاقة «المصحف» لتبدأ من الصفحة التي وقفت عندها، أو من الفهرس لتختار سورة.': 'From the «Quran» tab open the «Mushaf» card to start from the page you stopped at, or use the index to choose a surah.',
    'الصفحة صفحة مصحف مطبوعة: لا تُمرَّر إلا إذا كبّرت الخط فوق حجم الصفحة. المس الشاشة مرة ليظهر شريط الصفحة، ومسّة أخرى ليختفي.': 'The page is a printed mushaf page: it does not scroll unless you enlarge the text beyond the page size. Tap the screen once and the page bar appears, tap again and it hides.',
    'المس آية مسًّا مطوّلًا لتفتح لوحة الآية: التفسير، والنسخ، والمشاركة، والملاحظة، والانتقال إلى الصفحة.': 'Long-press a verse to open the verse panel: tafsir, copy, share, note, and jump to the page.',
    'الصلاة والمواقيت والقبلة': 'Prayer, times and qibla',
    'تبويب «الصلاة» يعرض المواقيت الخمسة والوقت الباقي للصلاة القادمة، ولكل صلاة نمط تنبيه: أذان، أو هزاز، أو صامت.': 'The «Prayer» tab shows the five times and the time left to the next prayer, and every prayer has an alert mode: adhan, vibrate, or silent.',
    'من زرّ الترس تضبط المدينة أو موقع الجهاز، وطريقة الحساب، والمنطقة الزمنية. ولا يوجد تعديل يدوي بالدقائق لأي صلاة.': 'From the gear button you set the city or the device location, the calculation method, and the time zone. There is no manual minute adjustment for any prayer.',
    'القبلة بوصلة تعمل بحسّاس الجهاز؛ وإن كان الحسّاس غير دقيق يقول التطبيق ذلك ولا يدّعي دقة لا يملكها.': 'The qibla is a compass that uses the device sensor; if the sensor is not accurate the app says so and does not claim an accuracy it does not have.',
    'التلاوة والتظليل': 'Recitation and highlighting',
    'من بطاقة «القراء» في تبويب «القرآن» تختار القارئ، ثم السورة، فيُفتح المصحف على أولها ويبدأ التشغيل.': 'From the «Reciters» card in the «Quran» tab you choose the reciter, then the surah, and the mushaf opens at its beginning and playback starts.',
    'أثناء التلاوة تُظلَّل الآية التي تُقرأ، ويظهر شريط التشغيل أسفل الصفحة. المسّة الواحدة تُظهر الشريط، والمسّ المطوّل يفتح لوحة الآية.': 'While reciting, the verse being read is highlighted and the player bar appears at the bottom of the page. A single tap shows the bar, and a long press opens the verse panel.',
    'التلاوة تُبثّ من الشبكة ولا تُحمَّل مع التطبيق، فتحتاج اتصالًا. أما النص والتفسير والأذكار فتعمل دون اتصال.': 'Recitation is streamed from the network and is not bundled with the app, so it needs a connection. The text, tafsir and adhkar work offline.',
    'الأذكار والمسبحة': 'Adhkar and the tasbih',
    'تبويب «الأذكار» يجمع أذكار الصباح والمساء والنوم وغيرها، ولكل ذكر عدّاده.': 'The «Adhkar» tab gathers the morning, evening, sleep and other adhkar, and each dhikr has its own counter.',
    'المسبحة في تبويب «الرئيسية» تعدّ ما تُسبّح به، وتُصفَّر بضغطة واحدة بلا سؤال.': 'The tasbih in the «Home» tab counts what you say, and is reset with one tap without asking.',
    'الختمة والحفظ': 'Khatma and memorisation',
    'الختمة خطة تقسم المصحف على أيام، وتُظهر في الرئيسية ما عليك اليوم وما فاتك.': 'The khatma is a plan that divides the mushaf over days, and shows on Home what is due today and what you missed.',
    'الحفظ والمراجعة: تحدّد المقدار الذي تحفظه، ويراجعك التطبيق عليه، ويسألك سؤال اليوم مرة واحدة.': 'Memorisation and review: you set the amount you memorise, the app reviews you on it, and asks you the daily question once.',
    'العلامات والملاحظات': 'Bookmarks and notes',
    'العلامة تُحفظ من أيقونة العلامة في شريط الصفحة، وتجدها في تبويب «القرآن» ثم «العلامات».': 'A bookmark is saved from the bookmark icon in the page bar, and you find it in the «Quran» tab, then «Bookmarks».',
    'الملاحظة تُكتب على آية بعينها: مسّ مطوّل على الآية ثم «ملاحظة»، وتظهر في «الملاحظات».': 'A note is written on a particular verse: long-press the verse, then «Note», and it appears in «Notes».',
    'من «المزيد» ثم «التنبيهات والأذان» تختار لكل صلاة نمطها، وتضبط نافذة الرسالة اليومية.': 'From «More», then «Alerts and adhan», you choose each prayer\'s mode and set the daily message window.',
    'إن لم يصل تنبيه، فالبطاقة في صفحة الصلاة تقول السبب: الإشعارات غير مسموح بها، أو القناة موقوفة في إعدادات أندرويد، وزرّها يفتح الصفحة التي تُضبط منها.': 'If no alert arrives, the card on the Prayer page says why: notifications are not allowed, or the channel is stopped in Android settings, and its button opens the page where that is set.',
    'العرض واللغة': 'Display and language',
    'من «المزيد» ثم «المظهر وحجم الخط» تختار لون الصفحة وحجم خط المصحف، وأحجام الخط كلها معروضة بآية حقيقية لتراها قبل الاختيار.': 'From «More», then «Appearance and text size», you choose the page colour and the mushaf text size, and every size is shown on a real verse so you see it before choosing.',
    'اللغة تُغيَّر من صفّ «اللغة» في «المزيد»: العربية أو الإنجليزية. المصحف والأذكار يبقيان عربيين في اللغتين.': 'The language is changed from the «Language» row in «More»: Arabic or English. The mushaf and the adhkar stay Arabic in both languages.',
    'النسخ يحفظ علاماتك وملاحظاتك ومواضع قراءتك وخطتك في ملف، والاستعادة تُعيدها.': 'The backup saves your bookmarks, notes, reading positions and plan in a file, and restore brings them back.',
    'الاستعادة تكتب فوق ما في الجهاز، ولهذا هي آخر صفّ في «المزيد».': 'Restore overwrites what is on the device, which is why it is the last row in «More».',
    'إظهار آية الصلاة في الإشعارات': 'Show the prayer verse in notifications',
    'الإشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.': 'The notification is silent; the card on Home shows the verse in any case.',
    'الخامس': 'Fifth',
    'قريبًا': 'Soon',
    'المواعيد والإعدادات': 'Times and settings',
  };

  /// Whether the language row is offered in More.
  ///
  /// It was false while the conversion was half done, because a half-English
  /// app reads as work cut off mid-way. The conversion is finished now - every
  /// `Tr.t` literal has its English entry, the guide and the questions too -
  /// so the row ships: the owner asked for the switch and for English inside
  /// the app.
  static bool languageRowEnabled = true;

  /// Whether a string has an English entry yet. Used by the coverage test that
  /// keeps this table honest as the tree is converted.
  static bool hasEnglish(String ar) => _en.containsKey(ar);
}
