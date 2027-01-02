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
/// About page and the OS's own record of the app cannot disagree.
///
/// The owner's words, 30 December, after three versions of this line were
/// tried and rejected: the line is «© M.Hossam 2026», in Latin, in the Arabic
/// interface and in the English one, exactly as written - no translation, no
/// Arabic transliteration, nothing added. The year is written here, not
/// computed: a computed year would change on its own in January while the
/// manifest's copy stayed behind.
///
/// Because it is Latin inside a right-to-left interface, every place that draws
/// it pins the direction to LTR: without that the © would be laid out on the
/// right-hand end of the line and the line would read backwards.
const String kCopyright = '© M.Hossam 2026';

/// The three states of a memorisation range. Keys for Tr.t, not sentences: a
/// label is something the interface says, so it is translated where it is drawn
/// - the data layer only names the state.
const String kHifzLearning = 'قيد الحفظ';
const String kHifzMemorised = 'محفوظ';
const String kHifzNeedsReview = 'يحتاج مراجعة';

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

  /// A list of numbers or names, joined the way the language joins them:
  /// «٣ و٧ و١٤» in Arabic, «3, 7, 14» in English. The join is a word, so it
  /// follows the language even when the items are digits.
  static String listJoin(List<String> parts) =>
      isEnglish ? parts.join(', ') : parts.join(' و');

  /// English for the strings that have been converted so far. An entry appears
  /// here only when a call site asks for it, so this grows with the tree.
  static const Map<String, String> _en = <String, String>{
    'شاشة الحفظ صارت تضع عنوانها بجانب سهم الرجوع، كما تفعل بقية الشاشات، بدل أن يبقى في الطرف الآخر وحدها.':
        'The memorisation screens put their title beside the back arrow, the way every other screen does, instead of leaving it alone in the opposite corner.',
    'والواجهة الإنجليزية صارت تقتبس أسماء الأزرار بعلامات الاقتباس المعتادة بدل «»، وسطر النتيجة لم يعد يبدأ الجملة بـ and.':
        'The English interface quotes button names with ordinary quotation marks instead of the Arabic ones, and the result line no longer opens a sentence with "and".',
    'متوقع': 'Projected',
    // «ما الجديد» is part of the app, so it follows the interface language like
    // every other screen (owner, 30 December). The Arabic line is the key and
    // the English is written here; the page itself needs no branch.
    'الواجهة الإنجليزية كاملة: كل نص في التطبيق له ترجمة إنجليزية.':
        'The English interface is complete: every string in the app has an English translation.',
    'الشريطان يصيران طبقة فوق الصفحة، ويختفيان معًا بمسّة واحدة على الصفحة.':
        'The two bars are a layer over the page now, and both hide together with one tap on the page.',
    'شريط التشغيل يقول السورة والآية التي تُتلى، ولا يتحرك عندما يتغيّر الرقم.':
        'The player bar names the surah and the verse being recited, and does not shift when the number changes.',
    'الزخرفة فوق اسم السورة ثابتة في مكانها، ولا تختفي مع الشريطين.':
        'The ornament above the surah name stays in place, and does not vanish with the bars.',
    'اسم السورة في الواجهة الإنجليزية يُكتب بالإنجليزية، والصفحة تبقى عربية.':
        'In the English interface the surah name is written in English; the page itself stays Arabic.',
    // The separator between a prayer's name and its time in a notification
    // title. It is a string so the title's own punctuation is not a bare
    // literal in the code.
    '، ': ', ',
    'الضغط على آية يظلّل الآية الجارية وحدها، فلا تُعاد الصفحة كلها.':
        'Tapping a verse highlights that verse alone, so the whole page is not redrawn.',
    // 1.3.27. The owner's own lines, 30 December: formal Arabic, no dashes.
    'أصبحت التلاوة تبدأ من السورة المفتوحة. كان التطبيق يقرأ بسملة الفاتحة أولًا ثم يرجع إلى السورة.':
        'Recitation now starts from the surah you have open. The app used to recite the basmala of al-Fatiha first, then return to the surah.',
    'أصبح فحص التحديثات أدق: إذا تعذّر الفحص يقول التطبيق ذلك، ولا يقول إنك على أحدث إصدار إلا بعد التحقق.':
        'The update check is more precise: when the check fails the app says so, and it says you are on the latest version only after it has verified it.',
    'شريط تحديث جديد في الرئيسية، بلون ذهبي في الوضعين الفاتح والغامق.':
        'A new update bar on home, in gold in both the light and the dark theme.',
    'يعرض صف «التحديثات» في «المزيد» الحالة بدقة: لم يُفحص بعد، جارٍ الفحص، أنت على أحدث إصدار، تعذّر الفحص، أو إصدار جديد متاح.':
        'The Updates row in More shows the state precisely: not checked yet, checking, you are on the latest version, could not check, or a new version available.',
    'أصبحت حلقة عدّاد الصلاة لفة ضوء مستمرة أهدأ، بلا بداية ولا نهاية.':
        'The prayer counter ring is now a calmer, continuous turn of light, with no beginning and no end.',
    'تابع من صفحة {n}': 'Continue from page {n}',
    'الفهرس': 'Index',
    'البحث': 'Search',
    'العلامات': 'Bookmarks',
    'الملاحظات': 'Notes',
    'التلاوة': 'Recitation',
    'القراء': 'Reciters',
    'جارٍ تحميل القائمة…': 'Loading the list…',
    'لم تبدأ خطة بعد. ابدأ خطة': 'No plan yet. Start a plan',
    'المصحف': 'Mushaf',
    'اضغط للعدّ': 'Tap to count',
    'أصغر حجم هو الذي تُعرض به الصفحة كاملة بلا تمرير. وإذا لم يتّسع النص لإطار الصفحة عند حجم أكبر نُمرّر الصفحة عموديًا ولا نُصغّر.':
        'The smallest size is the one at which the page is shown whole without scrolling. If the text does not fit the page frame at a larger size, the page scrolls vertically and is not shrunk.',
    'تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها. يسألك عنها بعد يوم، ثم بعد ٣ و٧ و١٤ و٣٠ يومًا كلما ثبت حفظك. «راجعته» يعد السؤال، و«يحتاج مراجعة» يرجعه غدًا.':
        'You add a surah and the verses you are memorising, and they appear in the list with their date. It asks you about them after a day, then after 3, 7, 14 and 30 days as your memorisation settles. "I reviewed it" counts the question, and "Needs review" brings it back tomorrow.',
    'اختر سورة ونطاق آيات تحفظها. سيظهر النطاق هنا مع موعده.':
        'Choose a surah and the range of verses you are memorising. The range appears here with its date.',
    'لا سجل بعد. كل ورد تسجّله هنا يبقى محفوظًا، ويبقى حتى لو غيّرت الخطة.':
        'No record yet. Every portion you log here is kept, and stays even if you change the plan.',
    'هل يعمل التطبيق دون اتصال؟ وما الاستثناء؟':
        'Does the app work offline? What is the exception?',
    'يعمل دون اتصال في كل شيء إلا التلاوة الصوتية: النص والتفسير والأذكار والمواقيت والقبلة والعلامات والملاحظات والختمة والحفظ كلها على الجهاز. التلاوة تُبثّ من الشبكة، فتحتاج اتصالًا.':
        'It works offline for everything except the recitation audio: the text, the tafsir, the adhkar, the prayer times, the qibla, the bookmarks, the notes, the khatma and the memorisation are all on the device. The recitation is streamed from the network, so it needs a connection.',
    'كيف أحفظ التلاوة لأسمعها دون اتصال؟':
        'How do I save the recitation to hear it offline?',
    'لا يمكن اليوم: التلاوات تُبثّ ولا تُحفظ على الجهاز، ولهذا لا تدخل في النسخة الاحتياطية. الذي يعمل دون اتصال هو النص والتفسير وتوقيت الآيات.':
        'Not today: the recitations are streamed and never stored on the device, which is why they are not in the backup either. What works offline is the text, the tafsir and the verse timings.',
    'من أين يأتي النص والتفسير والتلاوات؟':
        'Where do the text, the tafsir and the recitations come from?',
    'نص المصحف من مشروع تنزيل كما هو دون تعديل، والتفسير من QuranEnc بالنص المنشور عليه، والتلاوات من MP3Quran تُبثّ ولا تُضمَّن. صفحة المصادر والتراخيص في التطبيق تفصّل كل مصدر وترخيصه.':
        'The mushaf text is the Tanzil Project\'s, verbatim and unmodified; the tafsir is QuranEnc\'s, as published there; the recitations are streamed from MP3Quran and never bundled. The Sources and licences page in the app sets out each source and its licence.',
    'كيف أبحث في القرآن أو أصل إلى سورة؟':
        'How do I search the Quran or get to a surah?',
    'من أعلى صفحة المصحف: أيقونة البحث تبحث في نص القرآن كله وتنقلك إلى الآية، وأيقونة القائمة تفتح فهرس السور والأجزاء والأحزاب. الضغط على أي منها ينقلك إلى صفحته مباشرة.':
        'From the top of the mushaf page: the search icon searches the whole Quran text and takes you to the verse, and the list icon opens the index of surahs, juz\' and hizb. Tapping any of them takes you straight to its page.',
    'كيف أشارك آية؟':
        'How do I share a verse?',
    'من لوحة الآية: اضغط مطوّلًا على الآية ثم «مشاركة». يخرج منها نص الآية واسم السورة ورقم الآية، ومعها سطر التطبيق ورابط صفحته، ثم يختار نظام الجهاز إلى أين تُرسل. وإن تعذّرت المشاركة يُنسخ النص إلى الحافظة.':
        'From the verse panel: long-press the verse, then "Share". The verse text, the surah name and the verse number go out with it, together with the app\'s line and a link to its page, and then the device\'s own sheet chooses where it goes. If sharing is not possible, the text is copied to the clipboard.',
    'على أي شيء أضع علامة؟ وكيف أكتب ملاحظة؟':
        'What can I bookmark, and how do I write a note?',
    'العلامة من أيقونة العلامة في شريط الصفحة، فتُحفظ الصفحة التي تقرأها وتجدها في تبويب القرآن، في صف العلامات والملاحظات. والملاحظة تُكتب على آية بعينها: اضغط مطوّلًا على الآية، ثم «ملاحظة»، وتُحفظ مع الآية وتظهر في الملاحظات.':
        'The bookmark is the bookmark icon in the page bar: it saves the page you are reading, and you find it in the Quran tab, on the row with Notes. A note is written on one particular verse: long-press the verse, then "Note", and it is saved with the verse and listed under Notes.',
    'كيف أغيّر القارئ أو السورة أثناء الاستماع؟':
        'How do I change the reciter or the surah while listening?',
    'من المشغّل: قائمة القرّاء تغيّر القارئ، واختيار سورة يبدأ من أولها. واختيار سورة ينقلك إلى صفحتها الأولى ويبدأ من آيتها الأولى، ثم يتبع القارئ الصفحة آية بآية.':
        'From the player: the reciter list changes the reciter, and choosing a surah starts from its beginning. Choosing a surah takes you to its first page and starts at its first verse, and then the reciter follows the page verse by verse.',
    'لماذا لا يتحرك التظليل مع بعض السور؟':
        'Why does the highlight not move on some surahs?',
    'كل قارئ في التطبيق يأتي معه توقيت آياته. وإن تعذّر تحميل توقيت سورة بعينها، تعمل التلاوة ويقول المشغّل إن التظليل غير متاح لهذه السورة، ولا يحرّك التظليل بتقدير.':
        'Every reciter in the app comes with that reciter\'s verse timings. If the timings for a particular surah cannot be loaded, the recitation plays and the player says the highlight is not available for that surah; it does not move the highlight on a guess.',
    'كيف أغيّر طريقة الحساب أو الموقع؟':
        'How do I change the calculation method or the location?',
    'من إعدادات المواقيت: تختار مدينة أو تستخدم موقع الجهاز، وتختار طريقة الحساب من القائمة، ويمكنك تثبيت منطقة زمنية تُعرض بها المواقيت إن كنت تتابع مدينة من بلد آخر.':
        'From the prayer settings: you choose a city or use the device\'s own location, you choose the calculation method from the list, and you can pin a time zone for the times if you follow a city in another country.',
    'لماذا تختلف المواقيت دقيقة أو دقيقتين عن المسجد؟':
        'Why do the times differ by a minute or two from the mosque?',
    'المواقيت تُحسب فلكيًا من موقعك وطريقة الحساب المختارة، ولا تُؤخذ من مسجد بعينه. والاختلاف دقيقة أو دقيقتين أمر متوقع: المساجد تختلف في الطريقة، وبعضها يتبع رؤية الهلال أو إعلانًا محليًا. والذي يمكنك تغييره من إعدادات المواقيت ثلاثة، لا أكثر: المدينة أو موقع الجهاز، وطريقة الحساب، والمنطقة الزمنية. ولا يوجد تعديل يدوي بالدقائق لكل صلاة، لا في تلك الشاشة ولا في غيرها، فالتطبيق لا يدّعي مطابقة مسجد بعينه.':
        'The times are calculated astronomically from your location and the chosen method; they are not taken from any one mosque. A minute or two of difference is expected: mosques differ in method, and some follow the sighting of the moon or a local announcement. Three things, and no more, can be changed in the prayer settings: the city or the device\'s location, the calculation method, and the time zone. There is no manual minute adjustment for each prayer, not on that screen and not anywhere else, because the app does not claim to match one particular mosque.',
    'لماذا يتحرك سهم القبلة؟':
        'Why does the qibla arrow move?',
    'السهم يشير إلى القبلة من الشمال الحقيقي، ويُصحَّح بانحراف الشمال المغناطيسي لموقعك وتاريخه، ولهذا يتحرك قليلًا كلما تحركت أو تغيّر التاريخ. وإن لم يستطع الجهاز إعطاء الانحراف، يقول السهم إنه على الشمال المغناطيسي ولا يدّعي غيره.':
        'The arrow points to the qibla from true north, corrected by the magnetic declination for your location and date, which is why it moves a little as you move or as the date changes. If the device cannot supply the declination, the arrow says it is on magnetic north and claims nothing else.',
    'كيف أضبط نمط التنبيه لكل صلاة؟':
        'How do I set the alert mode for each prayer?',
    'لكل صلاة ثلاثة أنماط في صفها على صفحة الصلاة: أذان، واهتزاز، وصامت. يُحفظ النمط لكل صلاة على حدة، ويُضبط معه تنبيه الوقت، فلكل صلاة ما يناسبها.':
        'Each prayer has three modes in its row on the prayer page: adhan, vibrate and silent. The mode is saved per prayer, and the alert for the time is set with it, so each prayer has what suits it.',
    'لماذا لا يُشغَّل الأذان عند دخول الوقت؟':
        'Why does the adhan not play when the time arrives?',
    'غالبًا لأن الإشعارات غير مسموح بها للتطبيق، أو لأن نمط الصلاة مضبوط على «صامت» أو «اهتزاز». بطاقة التنبيهات في صفحة الصلاة تقول أي الحالتين هي، وزرها يفتح الصفحة التي يُسمح منها بالإشعارات.':
        'Usually because notifications are not allowed for the app, or because that prayer\'s mode is set to "Silent" or "Vibrate". The alerts card on the prayer page says which of the two it is, and its button opens the page where notifications are allowed.',
    'لماذا يصل التنبيه متأخرًا أو لا يصل؟':
        'Why does the alert arrive late, or not at all?',
    'بعض الأنظمة تقيّد التطبيقات في الخلفية فتؤخّر الإشعار أو تمنعه، وهذا خارج ما يتحكم فيه التطبيق. صفحة الصلاة تعرض حالة الاستثناء من تحسين البطارية وحالة القيد في الخلفية كما هي على جهازك، وتفتح الشاشة التي يُضبط منها ذلك؛ وبعد ضبطها اضغط «أعِد الجدولة» ليُعاد ضبط التنبيهات.':
        'Some systems restrict apps in the background, so they delay the notification or block it, and that is outside what the app controls. The prayer page shows the battery-optimisation exemption and the background restriction exactly as they are on your device, and opens the screen where each is set; after setting them, press "Reschedule" so the alerts are armed again.',
    'لماذا قد يختلف التاريخ الهجري يومًا؟':
        'Why can the Hijri date differ by a day?',
    'التاريخ المعروض يأتي من إعلان دار الإفتاء المصرية: يُطلب مرة واحدة في اليوم ويُحفظ مع اليوم الميلادي الذي ورد فيه، ثم يُعدّ منه بقية الشهر. وإن تعذّر الطلب عُرض التاريخ المحسوب على تقويم أم القرى مع بيان أنه محسوب. ولهذا قد يختلف يومًا عن تقويم آخر أو عن بلد آخر، وكذلك عند دخول رمضان والعيدين.':
        'The date shown comes from the Egyptian Dar al-Ifta\'s announcement: it is requested once a day and stored with the Gregorian day it was announced on, and the rest of the month is counted from it. If the request fails, the date computed from the Umm al-Qura calendar is shown, with a note that it is computed. That is why it can differ by a day from another calendar or another country, and likewise at the start of Ramadan and the two Eids.',
    'كيف تعمل خطة الختمة؟ وماذا لو تأخرت؟':
        'How does the khatma plan work, and what if I fall behind?',
    'تختار من صفحة إلى صفحة، ثم بعدد الأيام أو بتاريخ انتهاء، فيوزّع التطبيق الصفحات على الأيام. الصفحة التي تقلبها تُحسب لك تلقائيًا، وإن تأخرت يقول كم صفحة أنت متأخر عن الخطة.':
        'You choose a start page and an end page, then a number of days or an end date, and the app spreads the pages over the days. A page you turn is counted for you automatically, and if you fall behind it says how many pages behind the plan you are.',
    'كيف أتابع الحفظ والمراجعة؟':
        'How do I follow the memorisation and the review?',
    'تختار سورة ونطاق آيات، فيضع التطبيق موعد مراجعة لكل نطاق ويعرض ما استحقّ منها. تضغط «راجعته» بعد المراجعة، ويُحدَّد لك الموعد التالي.':
        'You choose a surah and a range of verses, and the app sets a review date for each range and shows what has come due. You press "I reviewed it" after the review, and the next date is set for you.',
    'كيف أنشئ نسخة احتياطية وأنقلها إلى هاتف جديد؟':
        'How do I make a backup and move it to a new phone?',
    'النسخ الاحتياطي والاستعادة: «إنشاء نسخة الآن» يجمع الختمة والعلامات والملاحظات ونطاقات الحفظ والمسبحة والإعدادات في ملف، ثم تشاركه إلى مكان تحفظه فيه. وعلى الهاتف الجديد تفتح الاستعادة وتختار الملف، فيحلّ ما فيه محلّ ما على الجهاز.':
        'Backup and restore: "Create a backup now" gathers the khatma, the bookmarks, the notes, the memorisation ranges, the tasbih and the settings into one file, and then you share it somewhere you keep it. On the new phone you open Restore and choose the file, and what is in it replaces what is on the device.',
    'ماذا يحدث إذا حذفت التطبيق؟':
        'What happens if I delete the app?',
    'حذفه يمحو ما على الجهاز: العلامات والملاحظات والختمة ونطاقات الحفظ والمسبحة والإعدادات. أنشئ نسخة احتياطية قبل الحذف واستعدها بعد التثبيت من جديد، فهي الطريقة الوحيدة لاسترجاعها.':
        'Deleting it erases what is on the device: the bookmarks, the notes, the khatma, the memorisation ranges, the tasbih and the settings. Make a backup before deleting it and restore it after installing again, because that is the only way back.',
    'درس الحفظ صار معلمًا: تقول الآية من حفظك على لوحة المفاتيح بعد أن تسمعها وتقرأها، وتأتيك أول كلمتين هدية، والتلاوة الحقيقية تعمل داخل الدرس. ثم نتيجتك بعدد الكلمات الصحيحة، وبالمساعدة، وبالخطأ، ثم إعادة لما أخطأت فيه وحده.':
        'The memorisation lesson is now a teacher: you say the ayah from memory on the keyboard after hearing it and reading it, the first two words are given to you, and the real recitation plays inside the lesson. Then your result with the words that were right, the ones you were helped with and the ones you missed, and a repeat of only what you missed.',
    'والختمة تقول ما عليك اليوم بالاسم: من أول صفحة لم تقرأها إلى نصيب اليوم، لا الجزء. الخطط الأربع - ٣٠ و٦٠ و٩٠ و١٨٠ يومًا - صارت تعطي أربعة أوراد مختلفة، والجزء سطر تحت الورد لا فوقه، وسجل كل يوم يقول عدده ومداه.':
        'The khatma now says what is on you today by name: from the first page you have not read to the end of today’s share, not the juz. The four plans - 30, 60, 90 and 180 days - now give four different portions, the juz is a line under the portion instead of above it, and each day’s record gives its count and its range.',
    'وسطر الصلاة لا يقول «انتهى» قبل أن ينتهي وقتها: ينتهي بانتهاء الوقت، لا بعد ساعة من الأذان. وسطر الحفظ في المساعدة يقول مواعيد المراجعة الحقيقية (١ ثم ٣ ثم ٧ ثم ١٤ ثم ٣٠)، والمساعدة تدل على مكان العلامات الصحيح، وصفحة الخصوصية تذكر سؤال التحديث.':
        'A prayer row no longer says it is over before its time is over: it ends when the window ends, not an hour after the adhan. The memorisation answer in the help gives the real review dates (1, then 3, then 7, then 14, then 30), the help points to where the bookmarks actually are, and the privacy page names the update check.',
    'والبسملة فوق سورة التين وسورة القدر تُرسم كما في بقية السور، والواجهة الإنجليزية أُكملت: عناوين الصفحات وأزرار الحوارات والنسخ الاحتياطي والملاحظات صارت إنجليزية فعلًا.':
        'The basmalah above at-Tin and al-Qadr is drawn like every other surah, and the English interface is finished: page titles, dialog buttons, backup and notes are actually in English.',
    'هل يحتاج التطبيق حسابًا؟ وما الذي يخرج من الجهاز؟':
        'Does the app need an account? What leaves the device?',
    'لا حساب ولا تسجيل. وما يخرج من الجهاز خمسة أشياء فقط: التلاوة تُبثّ من MP3Quran، وتوقيت الآيات يُطلب من الخدمة نفسها، والتاريخ الهجري يُطلب من موقع دار الإفتاء مرة في اليوم، والتطبيق يسأل GitHub كل ربع ساعة هل صدر إصدار أحدث ولا يرسل مع السؤال شيئًا عنك، والبلاغ لا يُرسل إلا حين تضغط إرسال. لا يُرسل شيء عن قراءتك، ولا معرّف جهاز.':
        'No account and no sign-up. Only five things leave the device: the recitation is streamed from MP3Quran, the verse timings are requested from the same service, the Hijri date is requested from Dar al-Ifta\'s site once a day, the app asks GitHub every fifteen minutes whether a newer release exists and sends nothing about you with the question, and a report is sent only when you press send. Nothing about your reading is sent, and no device identifier.',
    'كيف أبلّغ عن مشكلة؟ وماذا يحمل البلاغ؟':
        'How do I report a problem, and what does the report carry?',
    'من هذه الصفحة: تكتب ما حدث وتضغط «إرسال»، فيُرسل البلاغ مرة واحدة إلى عنوان واحد. ويحمل مع كلامك الإصدار والجهاز وطريقة الحساب والمدينة وحجم الشاشة والمظهر. لا يُرسل شيء قبل أن تضغط إرسال، وإن تعذّر الإرسال يُنسخ النص إلى الحافظة كي لا يضيع.':
        'From this page: you write what happened and press "Send", and the report goes once, to one address. Along with your words it carries the version, the device, the calculation method, the city, the screen size and the theme. Nothing is sent before you press send, and if sending fails the text is copied to the clipboard so it is not lost.',
    'الإبلاغ عن مشكلة':
        'Report a problem',
    'ما الذي حدث؟ وماذا كنت تفعل قبله؟':
        'What happened, and what were you doing before it?',
    'إلغاء':
        'Cancel',
    'إرسال':
        'Send',
    'وصل البلاغ. شكرًا لك.':
        'The report arrived. Thank you.',
    'رفض الخادم البلاغ. نُسخ النص إلى الحافظة.':
        'The server rejected the report. The text was copied to the clipboard.',
    'تعذّر إرسال البلاغ. نُسخ النص إلى الحافظة، ويمكنك إرساله إلى {e}.':
        'The report could not be sent. The text was copied to the clipboard, and you can send it to {e}.',
    'تعذّر فتح البريد. النص منسوخ، وأرسله إلى {e}.':
        'Mail could not be opened. The text is copied; send it to {e}.',
    'المساعدة والأسئلة الشائعة':
        'Help and FAQ',
    'هذه الصفحة تصف ما يفعله التطبيق فعلًا. إن وجدت جملة هنا لا تطابق ما تراه، فالمشكلة في الجملة، وأبلغ عنها.':
        'This page describes what the app actually does. If a line here does not match what you see, the fault is in the line, and please report it.',
    '{city}، {country}': '{city}, {country}',
    'المصحف {n} صفحة. اختر بعدد الأيام أو بتاريخ الانتهاء، وسنحسب لك ورد كل يوم.':
        'The mushaf is {n} pages. Choose a number of days or an end date, and the daily portion is worked out for you.',
    '{n}٪': '{n}%',
    '{n} يوم': '{n} days',
    'لا توجد نسخ بعد.': 'No backups yet.',
    'بايت': 'bytes',
    'ك.ب': 'KB',
    'م.ب': 'MB',
    'أُنشئت نسخة احتياطية.': 'A backup was created.',
    'تعذّر إنشاء النسخة. تحقّق من مساحة التخزين.':
        'The backup could not be created. Check the storage space.',
    'استعادة النسخة': 'Restore the backup',
    'استعادة': 'Restore',
    'استُعيدت البيانات.': 'The data was restored.',
    'تعذّرت الاستعادة.': 'The restore failed.',
    'جاهزة للمشاركة. أرسلها إلى بريدك أو إلى Drive.':
        'Ready to share. Send it to your mail or to Drive.',
    'تعذّرت المشاركة على هذا الجهاز.': 'Sharing failed on this device.',
    'مشاركة النسخة': 'Share the backup',
    'النسخة تحفظ ما لا يمكن استرجاعه بعد حذف التطبيق: الختمة، والعلامات، والملاحظات، ونطاقات الحفظ، والمسبحة، والإعدادات. التلاوة تُبثّ ولا تُحفظ على الجهاز، فليس منها شيء في النسخة.':
        'A backup keeps what cannot be recovered after the app is deleted: the khatma, the bookmarks, the notes, the memorisation ranges, the tasbih and the settings. The recitation is streamed and never stored on the device, so none of it is in the backup.',
    'تبقى النسخة داخل مجلد التطبيق حتى تُشاركها إلى مكان آخر. أندرويد لا يسمح لمدير الملفات بالوصول إلى هذا المجلد، فزر المشاركة هو الطريق الوحيد لإخراجها، وهو أيضًا الطريق لإرجاعها عبر «استعادة من ملف».':
        'The backup stays inside the app’s own folder until you share it somewhere else. Android does not let a file manager reach that folder, so the share button is the only way out, and the same route brings it back through "Restore from a file".',
    'صفحة المصحف بمقاس الورق الأصلي: نفس عدد السطور ونفس مواضع الآيات.':
        'The mushaf page at the paper’s own size: the same number of lines and the same verse positions.',
    'شاشة تعريف بخمس صفحات عند أول تشغيل.':
        'A five-page introduction on first launch.',
    'شيت «آية الأمس» وشيت «أحسنت بارك الله فيك».':
        'The "Yesterday’s verse" sheet and the "Well done" sheet.',
    '«المزيد» أقسام أوضح، وصفحة «تراخيص البرمجيات المفتوحة».':
        '"More" in clearer groups, and an "Open-source licences" page.',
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
    '{d} من الشمال | {c}': '{d} from north | {c}',
    'المواقيت محسوبة على طريقة الهيئة المصرية العامة للمساحة، بزوايا {a}، لموقع المدينة المختارة.':
        'The times are calculated by the Egyptian General Authority of Survey, with angles {a}, for the chosen city.',
    'فجر الغد': "Tomorrow's Fajr",
    'ينتهي وقت الفجر': 'Fajr time ends',
    'الآن': 'Now',
    'لاحقًا.': 'Later.',
    'إشعارات التطبيق مسموحة': 'App notifications are allowed',
    'إشعارات التطبيق غير مسموحة. لن يصلك تنبيه':
        'App notifications are not allowed. No alert will arrive',
    'التنبيه المضبوط مسموح. يصل في وقته':
        'Exact alarms are allowed. The alert arrives on time',
    'الإشعارات مغلقة، ولذلك لا شيء مجدول. اسمح بها من الزر أدناه وسيُجدول التنبيه فورًا.':
        'Notifications are off, so nothing is scheduled. Allow them from the button below and the alert is scheduled at once.',
    'صامت: إشعار بلا صوت ولا اهتزاز. اهتزاز: اهتزاز بلا صوت. أذان: يُسمع الأذان عند دخول الوقت.':
        'Silent: a notification with no sound and no vibration. Vibrate: vibration without sound. Adhan: the call is heard when the time arrives.',
    'الإشعارات مغلقة: ما تختاره هنا يُحفظ، ولا يصل شيء حتى تسمح بها من البطاقة أعلاه.':
        'Notifications are off: what you choose here is saved, and nothing arrives until you allow them from the card above.',
    'تعذّر قراءة حالة تحسين البطارية، فليس مضمونًا وصول التنبيه في وقته. استثني التطبيق يدويًا من «إعدادات البطارية».':
        'Battery optimisation could not be read. The alert is not guaranteed on time. Exclude the app by hand from «Battery settings».',
    // The screen chrome the English sweep found still Arabic on 29 December:
    // the More page's groups, the alerts page's own headings and the prayer
    // page's names. Content is not here - the mushaf, the surah names, the
    // adhkar and the dua stay Arabic in both languages.
    'صفحة لكل جزء من التطبيق': 'A page for every part of the app',
    'التنبيهات والصلاة': 'Alerts and prayer',
    'القراءة': 'Reading',
    'بياناتك': 'Your data',
    'ما الجديد في هذا الإصدار': "What's new",
    'لا توجد ملاحظات لهذا الإصدار.': 'There are no release notes for this build.',
    'القبلة محسوبة من موقعك الحالي. اضغط لتغيير الموقع.':
        'The qibla is calculated from your current location. Tap to change the location.',
    'القبلة محسوبة من {city}، وهي المدينة التي اخترتها. اضغط لتغييرها.':
        'The qibla is calculated from {city}, the city you chose. Tap to change it.',
    'القبلة محسوبة من {city}، لا من موقعك: لم يُسمح بالموقع. اضغط لتغيير الموقع.':
        'The qibla is calculated from {city}, not from your location: the location was not allowed. Tap to change it.',
    'تعذّر تحديد موقعك. القبلة محسوبة من {city}. اضغط لتغيير الموقع.':
        'Your location could not be determined. The qibla is calculated from {city}. Tap to change it.',
    'القبلة محسوبة من {city}. اضغط لتغيير الموقع.':
        'The qibla is calculated from {city}. Tap to change the location.',
    'أوقات الصلاة كانت تُحسب للقاهرة افتراضيًا إذا لم يكن موقعك محفوظًا. صارت تُحسب من موقعك، والقبلة كذلك.':
        'Prayer times were calculated for Cairo by default when no location was saved. They now follow your location, and so does the qibla.',
    'القبلة تسأل عن موقعك عند فتحها، فإن رفضتَ تقول الشاشة لأي مكان تُحسب بدل أن تعرض رقمًا صامتًا.':
        'The qibla asks for your location when it opens; if you refuse, the screen says which place the bearing belongs to instead of showing a silent number.',
    'نافذة «نطاق حفظ جديد» أوسع: كل حقل في سطره، والملخّص وحده في سطر، والزرّان أسفلها.':
        'The new memorisation range is wider: every field on its own line, the summary alone on its line, and the buttons below.',
    'شاشة «ما الجديد» تعرض ما تغيّر في هذا الإصدار وحده، لا ما تغيّر في إصدارات سابقة.':
        'This screen lists only what changed in this release, not what changed in earlier ones.',
    'البوصلة: كانت تعرض سطر «الاتجاه غير موثوق» في غرفة عادية، فصار السطر للحالة السيئة وحدها. أما «متوسطة» فهي حالة عادية ولا تُقال.':
        'The compass showed an unreliable-direction line in an ordinary room. That line is now for the genuinely bad reading alone; medium is the normal state and is not mentioned.',
    'البوصلة: لم تعد تطلب منك معايرة. الاتجاه يتحسّن من نفسه، وإن كان ضعيفًا تقول الشاشة ذلك بهدوء.':
        'The compass no longer asks you to calibrate. The direction improves by itself, and when it is weak the screen says so quietly.',
    'الاهتزاز: صار يعمل فعلًا على المسبحة والذكر والقبلة، وإن كان الجهاز لا يهتز يعرض السبب بدل أن يسكت.':
        'The vibrator now actually ticks on the tasbih, the dhikr and the qibla, and a device that cannot vibrate says why instead of staying silent.',
    'الفاصل بين اسم السورة والآية صار خطًا واضحًا بدل النقطة الصغيرة.':
        'The separator between the surah name and the ayah is a clear bar instead of a small dot.',
    'في المصحف: رقم الصفحة صار فوق في البانر جمب اسم السورة.':
        'In the mushaf the page number now sits at the top, in the banner beside the surah name.',
    'بطاقة «متابعة القراءة» في الرئيسية كانت تبقى على مكانك القديم بعد القراءة؛ صارت تُحدَّث عند الرجوع من المصحف.':
        'The continue-reading card on the home screen kept your old place after reading; it now updates when you come back from the mushaf.',
    'عنوان «لكل الصلوات» في شاشة الصلاة صار سطرًا مستقلًا فوق الأزرار، والمسافة تحته أوسع.':
        'The for-all-prayers label on the prayer screen is its own line above the buttons, with more room under it.',
    'الأذكار: أضفنا أربع بطاقات جديدة — الهم والحزن، والسفر، والطعام والشراب، والمنزل والمسجد — صارت كلها تُفتح من الشاشة مباشرة.':
        'Adhkar: four new cards - hardship and grief, travel, food and drink, home and mosque - all reachable from the screen directly.',
    'بطاقة النوم صارت «النوم والاستيقاظ» وتضم أذكار الاستيقاظ.':
        'The sleep card is now sleep and waking, and carries the adhkar of waking.',
    'هذا الإصدار يغيّر البطاقات لا النصوص: النصوص نفسها كانت موجودة، ولم يُضَف ذكر واحد ولم يُحذف.':
        'This release changes the cards, not the text: the texts were already there, and not one dhikr was added or removed.',
    'لأن الذكر الواحد يظهر في أكثر من بطاقة، صارت أعداد البطاقات تتقاطع ولا تجمع إلى ٢٧١.':
        'Because one dhikr can appear on more than one card, the card counts overlap and no longer add up to 271.',
    'عن iqra': 'About iqra',
    'حالة الإشعارات': 'Notification status',
    'لم يستجب النظام للسؤال. أعد الفحص': 'The system did not answer. Check again',
    'التنبيه المضبوط غير مسموح. قد يتأخر الوقت قليلًا':
        'Exact alarms are not allowed. The time may be a little late',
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
    'سهم الرجوع في الدرس يشير إلى جهة القراءة: يمينًا في العربية ويسارًا في الإنجليزية، كان في الإنجليزية يشير إلى الأمام.': 'The lesson\'s back arrow points the way the language reads: right in Arabic, left in English. In English it pointed forward.',
    'وسطر مدى الآيات في نطاق الحفظ يقول ما هو: «أرقام الآيات في هذه السورة من ١ إلى ٧» بدل أن يكرر ما في الحقلين.': 'The range line in the new-range dialog says what it is - the surah\'s verse numbers - instead of repeating the two fields.',

    'شاشة الحفظ صارت تقول أين أنت: كل نطاق في القائمة يحمل تحته الآية التي وصلت إليها، وموعد عودته، وما جاءت به آخر مرة - بلا أن تفتحه. وسهم على البطاقة يقول إنها تُفتح.': 'The memorisation screen now says where you are: every range in the list carries the ayah you reached, when it comes back, and how the last sitting went - without opening it. A chevron on the card says it opens.',
    'و«المستحق اليوم» إن لم يكن شيء مستحقًا صار سطرًا لا بطاقة، وشرح الحفظ صار رابطًا يُفتح عند الطلب بدل أن يجلس فوق عملك، واسم السورة واحد في القائمة وفي الاختيار (بلا حركات)، وعدد آيات السورة صار مدى الحقلين وخطأهما بدل سطر منفصل، وأي إدخال يُراجع أثناء الكتابة، وحالة المفتاح مشروحة في الحالين.': '"Due today" with nothing due is a line, not a card; the explanation is a link you open on request instead of a block above your work; a surah has one spelling in the list and in the picker; the surah\'s length is the fields\' own range and error instead of a separate line; the fields answer while you type; and the switch explains both of its states.',
    'وفي الدرس: سطر يقول إنه ست خطوات، وزر تلميح واحد يعدّ ما أعطاه، وتعليم الأخطاء صار اختياريًا والنتيجة تقول إنها من تعليمك أنت، وطريق إلى القائمة بلا تسجيل، وإعادة تقول ما تريده وتصحّح نفسها وتتيح محاولة أخرى قبل أن تسجّل.': 'In the lesson: a line that says it is six steps, one hint button that counts what it has given, marking made plainly optional with the result saying it comes from your marking, a way back to the list without recording, and a repeat that says what it wants, marks what it saw, and offers another attempt before recording.',

    ' · آخر مرة: {n} كلمة تحتاج إعادة': ' · last time: {n} words needed repeating',
    ' · آخر مرة: بلا أخطاء': ' · last time: no mistakes',
    '«إلى» لا تسبق «من»': '"To" cannot come before "From"',
    '«إلى» من ١ إلى {n}': '"To" runs from 1 to {n}',
    '«من» من ١ إلى {n}': '"From" runs from 1 to {n}',
    'إلى القائمة بلا تسجيل': 'To the list without recording',
    'اكتب رقمين بين ١ و{n}': 'Type two numbers between 1 and {n}',
    'التالي: الآية {n}': 'Next: ayah {n}',
    'الدرس ست خطوات: عمل اليوم، ثم اسمع وأعد، ثم قلها من حفظك، ثم اختبر نفسك، ثم نتيجتك، ثم إعادة ما أخطأت فيه.': 'The lesson is six steps: today\'s work, then listen and repeat, then say it from memory, then test yourself, then your result, then repeating what you missed.',
    'الكلمات المعلَّمة بالأحمر ليست في مواضعها. لك محاولة أخرى، ولا يُسجَّل شيء حتى تُتمها.': 'The words marked in red are not in their places. You have another attempt, and nothing is recorded until you finish it.',
    'المس الكلمة التي أخطأت فيها، أو تجاوز إن لم تخطئ. التعليم اختياري، وما لم تعلّمه لا يُحسب عليك.': 'Tap the word you got wrong, or skip it if you did not. Marking is optional, and what you do not mark is not counted against you.',
    'النطاق كامل': 'The whole range is sat',
    'تعود {d}': 'Back {d}',
    'تلميح': 'Hint',
    'تلميح آخر ({n})': 'Another hint ({n})',
    'تم، سجّل الإعادة': 'Done, record the repeat',
    'حاول مرة أخرى': 'Try again',
    'ضع الكلمة التي أخطأت فيها في مكانها، ثم اضغط تحقق. تحقق يريد كل الفراغات مملوءة.': 'Put the word you missed back in its place, then press check. Check wants every gap filled.',
    'كل الكلمات في الآية الآن.': 'Every word is in the ayah now.',
    'كل الكلمات في مواضعها. سيُسجَّل أن الإعادة تامة.': 'Every word is in its place. The record will say the repeat was complete.',
    'لم تبدأ مراجعته بعد': 'Not in the review yet',
    'ما أخطأت فيه - بحسب ما علّمته أنت، لا بحسب سماع': 'What you missed - by your own marking, not by listening',
    'من ١ إلى {n}': 'From 1 to {n}',
    'أرقام الآيات في هذه السورة من ١ إلى {n}': 'This surah\'s verse numbers run from 1 to {n}',
    'يبقى «قيد الحفظ» حتى تحفظه، ولا يُسأل عنه': 'Stays "being memorised" until you hold it, and is not asked about',

    'الواجهة الإنجليزية صارت إنجليزية فعلًا. كان التطبيق يبدّل الكلمات ويترك لغة النظام كما هي على الهاتف، فكان الحقل الرقمي يعيد كتابة ما تكتبه بالأرقام العربية، وكانت شاشة الحفظ تقول «قيد الحفظ» و«محفوظ» بالعربية. صار للتطبيق لغة خاصة به تُعلن للنظام، والأرقام والقوائم والاختيارات كلها تتبعها.': 'The English interface is actually English now. The app was swapping its words and leaving the phone\'s language in place, so a number field rewrote what you typed in Arabic-Indic digits and the memorisation screen printed its section headers and its state chip in Arabic. The app now declares its own language to the system, and every number, list and picker follows it.',
    'وأسماء السور في قائمة اختيار السورة وفي سطر الملخّص صارت Al-Baqarah في الواجهة الإنجليزية، والأرقام التي تكتبها في الحقول تبقى كما كتبتها: 8 تبقى 8، وفي العربية تبقى ٨.': 'Surah names in the surah picker and in the summary line read Al-Baqarah in the English interface, and the digits you type into a field stay as you typed them: 8 stays 8 on an English screen, and the Arabic screen keeps its own digits.',
    'واختبار جديد يمشي على كل شاشة بالإنجليزية وينظر إلى ما رُسم عليها، ويفشل على أي حرف عربي أو رقم عربي في الواجهة - إلا نص القرآن والذكر. فما حدث في شاشة الحفظ لا يمرّ في شاشة لم ننظر إليها.': 'A new test walks every screen in English and looks at what was actually drawn, failing on one Arabic letter or one Arabic-Indic digit in the chrome - except the Quran text and the dhikr. What happened on the memorisation screen cannot pass unnoticed on a screen nobody looked at.',

    'عند أول تشغيل يسألك التطبيق بأي لغة تقرأ، قبل الشرح: العربية أو الإنجليزية. ومن اختار الإنجليزية لا يقرأ صفحات عربية ليجد المفتاح، وزر المتابعة يجيبه باللغة التي اختارها قبل أن يضغطه.': 'On the first launch the app asks which language you read in, before the walkthrough: Arabic or English. A person who chooses English does not read four Arabic pages to find the switch, and the button under the choice already answers in the language that was chosen.',
    'والشرح والمساعدة والنسخ الاحتياطي صارت تتكلم اللغة المختارة، وكل رقم في كل شاشة يتبعها، وأسماء السور تُكتب Al-Baqarah في الواجهة الإنجليزية. والمصحف ونصه يبقيان عربيًا في اللغتين، وكذلك كل مدينة وكل دولة في القائمة لها اسمها بالإنجليزية.': 'The help, the guide and the backup speak the chosen language, every number on every screen follows it, and surah names read Al-Baqarah in the English chrome. The mushaf and its text stay Arabic in both languages, and every city and country in the list has its English name.',
    'أسماء الشهور الهجرية في صفحة التقويم تتبع لغة التطبيق: كانت الصفحة تعرض «رجب» داخل واجهة إنجليزية، وصارت تقول Rajab كما تقولها بطاقة الرئيسية، من جدول واحد بلغتين.': 'The hijri month names on the calendar page follow the app\'s language: the page used to print the Arabic name inside an English interface, and now says Rajab the way the home card does, from one table in two languages.',
    'ودرس الحفظ صار معلمًا: عمل اليوم في ثلاث مسارات، ثم حلقة تسمع فيها الآية كلمة كلمة وتعيدها ثلاث مرات بسرعة ٠٫٧٥، ثم تقولها من حفظك ويأتيك التلميح كلمة ثم كلمتين ثم الآية، ثم اختبار بأول الكلام والباقي من حفظك، ثم نتيجتك وفيها ما أخطأت فيه ولكل كلمة «ليست غلطة»، ثم تعيد ما أخطأت فيه وحده. والمراجعة تجيء غدًا ثم بعد ٣ و٧ و١٤ و٣٠ يومًا.': 'The memorisation lesson is now a teacher: today\'s work in three tracks, a loop that recites the ayah a word at a time three times at 0.75x, then saying it from memory with a hint that climbs from one word to two to the whole ayah, then a test that gives you the opening and takes the rest from memory, then your result with what you missed and "not a mistake" on any word, then a repeat of only what you missed. The review comes tomorrow, then after 3, 7, 14 and 30 days.',

    '{h}، و{n} كلمة تحتاج إعادة': '{h}, and {n} words need repeating',
    'الآية تامة': 'The ayah is whole',
    '{n} تلميح': '{n} hints',
    '{n} دروس': '{n} lessons',
    '{n} في الدوران': '{n} in rotation',
    'أخذت {n} تلميحًا، ويُحسب في نتيجتك': 'You have taken {n} hints, and they count towards your result',
    'أخفِ الآية': 'Hide the ayah',
    'أظهر الآية': 'Show the ayah',
    'أظهر الآية وأقارن': 'Show the ayah and compare',
    'أكملت الآية': 'I finished the ayah',
    'إلى النتيجة': 'To the result',
    'ابدأ الدرس الجديد': 'Start the new lesson',
    'الآية التي حفظتها الآن': 'The ayah you have just learnt',
    'التالي: {r}': 'Next: {r}',
    'الدورة {a} من {b}': 'Round {a} of {b}',
    'الكلمة التي علّمتها بنفسك': 'The word you marked yourself',
    'الكلمة الناقصة': 'The missing word',
    'المراجعة غدًا، ثم بعد {list} يومًا': 'Review tomorrow, then after {list} days',
    'المس الكلمة التي أخطأت فيها': 'Tap the word you got wrong',
    'انتهيت من التكرار': 'I have finished repeating',
    'التلاوة تحتاج اتصالًا بالإنترنت، والنص يعمل بدونه.':
        'The recitation needs the internet; the text works without it.',
    'مش متأكد': 'Not sure',
    'سماعها هنا يُحسب مساعدة، لا خطأ':
        'Hearing it counts as help, not a mistake',
    'اكتب الكلمة': 'Type the word',
    'التشكيل مختلف': 'Vowels differ',
    'انتهيت من الكتابة': 'Done writing',
    'مغلق في الدرس كله': 'Off for the whole lesson',
    'الصوت مغلق، والآية أمامك': 'Sound is off, and the verse is in front of you',
    'وقفة، ثم تعود': 'A pause, then it comes again',
    'التكرار': 'Repeats',
    'من كلمات الآية في موضعها': "of the verse's words in place",
    'صحيحة': 'Right',
    'بمساعدة': 'Helped',
    'خطأ': 'Wrong',
    'لم تُكتب': 'not written',
    'كتبت: {w}': 'you wrote: {w}',
    'المكان هنا، والكلمة ليست هذه. لك محاولة أخرى، ثم تظهر.':
        'The place is here, and this is not the word. One more try, then it shows.',
    'كل الكلمات من الآية': 'Every word here is from the verse',
    'كلمة واحدة في الصف ليست من هذه الآية':
        'One word in this row is not from this verse',
    'ما حكم هنا هو الكلمات وترتيبها. التشكيل والتجويد لا يقيسهما لوحة المفاتيح، والتلاوة تبقى في شاشة السماع.':
        'What was judged here is the words and their order. A keyboard cannot measure the vowels or tajweed, and recitation stays on the listening screen.',
    'بعد كل مرة وقفة بقدرها': 'with a pause as long as the ayah after each round',
    'تلميحان': 'two hints',
    'وكلمة واحدة تحتاج إعادة': 'One word needs repeating',
    'وكلمتان تحتاجان إعادة': 'Two words need repeating',
    'و{n} كلمات تحتاج إعادة': '{n} words need repeating',
    '{h}، {w}': '{h}, {w}',
    'بلا تلميح حتى الآن': 'No hint taken yet',
    'تبدأ بـ': 'It starts with',
    'تحقق': 'Check',
    'ثم تظهر الآية، وتعلّم منها ما أخطأت فيه': 'Then the ayah appears, and you mark what you missed',
    'جديد': 'New',
    'ضع الكلمة التي أخطأت فيها في مكانها': 'Put the word you missed back in its place',
    'عمل اليوم': 'Today\'s work',
    'قلها بصوتك من أولها، والباقي من حفظك': 'Say it aloud from the start, and the rest from memory',
    'قلها من حفظك': 'Say it from memory',
    'كلمة واحدة': 'One word',
    'كلمتان': 'Two words',
    'ليست غلطة': 'Not a mistake',
    'ما تُعلّمه الآن هو ما تعود إليه المراجعة': 'What you mark now is what the review comes back to',
    'ما وقع': 'How it went',
    'مراجعة الدروس الأخيرة': 'Recent lessons',
    'مراجعة قديمة': 'Older revision',
    'نحو {n} دقيقة لليوم كله': 'About {n} minutes for the whole day',
    'هذا النطاق كله محفوظ. الدور الآن على المراجعة.': 'This whole range is held. The turn is the review\'s now.',
    'يعيدها لك {n} مرات': 'Repeats it for you {n} times',
    'بأي لغة تقرأ؟': 'Which language do you read in?',
    'القرآن يبقى عربيًا في اللغتين.': 'The Quran stays Arabic either way.',
    'الختمة': 'Khatma',
    'متأخر يومًا': 'One day late',
    'متأخر يومين': 'Two days late',
    'وإذا كان لديك أكثر من نطاق مستحق سألك عنها كلها في جلسة واحدة، ويخبرك بكم الباقي منها.':
        'If more than one range is due, the app asks you about all of them in one sitting and tells you how many are left.',
    'تضيف ما تحفظه، ويسألك عنه بعد يوم، ثم يبعد.': 'You add what you are memorising; the app asks you about it a day later, then less often.',
    'تضيف سورة وآيات تحفظها، فتظهر في القائمة بموعدها.': 'You add a surah and the ayat you are memorising, and it appears in the list with its date.',
    'يسألك عنها بعد يوم، ثم يبعد السؤال كلما ثبت حفظك.': 'The app asks you about it a day later, then asks less often as your memorisation holds.',
    '«حفظتُه» يبعد السؤال، و«يحتاج مراجعة» يجعله غدًا.': '"I have memorised it" pushes the question further out; "needs review" brings it back tomorrow.',
    'مستحق اليوم': 'Due today',
    'بعد ذلك': 'After that',
    'متأخر {d}': '{d} late',
    'غدًا': 'Tomorrow',
    'بعد {n} أيام': 'In {n} days',
    'قيد الحفظ': 'Being memorised',
    'محفوظ': 'Memorised',
    'حفظتُه': 'I have memorised it',
    'يحتاج مراجعة': 'Needs review',
    'تم. سيسألك عنه غدًا': 'Done. It will be asked tomorrow',
    'تم. سيسألك عنه بعد {n} أيام': 'Done. It will be asked in {n} days',
    'اختر سورة ونطاق آيات تحفظها.': 'Choose a surah and a range of ayat to memorise.',
    'سيظهر النطاق هنا مع موعده.': 'The range will appear here with its date.',
    'سيُسجَّل: {s} {r} | {n} آيات | أول مراجعة غدًا': 'Will be saved: {s} {r} | {n} ayat | first review tomorrow',
    'آخر سؤال {d}': 'Last asked {d}',
    'حفظته': 'I have memorised it',
    'مراجعة واحدة اليوم.': 'One review today.',
    '{n} مراجعات اليوم.': '{n} reviews today.',
    '{i} من {n}': '{i} of {n}',
    'سؤال الحفظ اليومي صار عن النطاق الذي تحفظه فعلًا: «نعم» تدخله جدول المراجعة، و«لا» ترجعه إلى الغد حتى تحفظه.':
        'The daily memorisation question is now about the range you are actually memorising: "yes" puts it into the review schedule, and "no" brings it back tomorrow until you have it.',
    'الحفظ': 'Memorisation',
    'مراجعة الحفظ': 'Memorisation review',
    'هل حفظت هذه الآية؟': 'Have you memorised this ayah?',
    'الصلاة على النبي': 'Salawat on the Prophet',
    'اللهم صل على محمد وعلى آل محمد':
        'O Allah, send blessings upon Muhammad and the family of Muhammad.',
    'من «المزيد» ثم «التنبيهات والأذان» تختار لكل صلاة نمط تنبيهها: أذان، أو اهتزاز، أو صامت.':
        'From "More", then "Notifications and adhan", you choose each prayer’s alert mode: adhan, vibrate, or silent.',
    'وفي الصفحة نفسها مفتاح «إظهار آية الصلاة في الإشعارات»، وقسم «الصلاة على النبي».':
        'The same page carries the switch "Show the prayer ayah in notifications" and the "Salawat on the Prophet" section.',
    'إن لم يصل تنبيه، فالبطاقة أعلى الصفحة تقول السبب: الإشعارات غير مسموح بها، أو القناة موقوفة في إعدادات أندرويد، وزرّها يفتح الصفحة التي تُضبط منها.':
        'If an alert does not arrive, the card at the top of the page says why: notifications are not allowed, or the channel is muted in Android settings, and its button opens the page where it is set.',
    'صفحة لكل جزء من التطبيق. افتح الصفحة التي تريدها، وإن كان لديك سؤال فصفحة «المساعدة والأسئلة الشائعة» في «المزيد» تجيب عن المتكرر منها.':
        'One page for each part of the app. Open the one you want, and if you have a question, "Help and FAQ" in "More" answers the common ones.',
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
    ' | اكتمل {n}': ' | {n} done',



    'التحديثات': 'Updates',
    'إصدار جديد متاح: {v}': 'New version available: {v}',
    'أنت على أحدث إصدار': 'You are on the newest version',
    'تعذّر الفحص الآن. تحقق من اتصالك': 'Could not check just now. Check your connection',
    // "محدّث" is a fact, so it is only said after a comparison. Before that,
    // and after a failure, the row says what it knows (owner, 30 December).
    'تعذّر الفحص': 'Could not check',
    'جارٍ الفحص…': 'Checking…',
    'لم يُفحص بعد': 'Not checked yet',



    // Words every screen needs.
    'حسنًا': 'OK',
    'حفظ': 'Save',
    'حذف': 'Delete',
    'إضافة': 'Add',
    'تم': 'Done',
    'رجوع': 'Back',
    'التالي': 'Next',
    'التقويم': 'Calendar',
    'إلى': 'to',
    'هـ': 'AH',
    // The weekday initials above the month grid. Arabic uses the letter the day
    // starts with; English takes the usual one-letter column heads.
    'ح': 'S',
    'ن': 'M',
    'ث': 'T',
    'ر': 'W',
    'خ': 'T',
    'ج': 'F',
    'س': 'S',
    // The Islamic holidays the card names. The names are the app's, not the
    // user's data, so they follow the interface language.
    'أول رمضان': 'First of Ramadan',
    'عيد الفطر': 'Eid al-Fitr',
    'يوم عرفة': 'Day of Arafah',
    'عيد الأضحى': 'Eid al-Adha',
    'رأس السنة الهجرية': 'Hijri new year',
    'عاشوراء': 'Ashura',
    'المولد النبوي': 'The Prophet\'s birthday',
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
    'الرسالة اليومية، {slot}': 'Daily message, {slot}',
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
    'لا نافذة مفعّلة. لن يصل تنبيه': 'No window is on, so nothing will be sent',
    'الإشعارات مغلقة: يبقى الاختيار محفوظًا، ولا يصل شيء حتى تسمح بها من البطاقة أعلاه.':
        'Notifications are off: your choice is saved, and nothing arrives until you allow them in the card above.',
    'حُفظت الرسالة': 'Message saved',
    'أُزيلت من المحفوظ': 'Removed from saved',
    'من التفسير': 'From the tafsir',
    'المصدر: {s}': 'Source: {s}',
    'محفوظة': 'Saved',
    'مشاركة الآية': 'Share the ayah',
    'مشاركة الصورة': 'Share the picture',
    'سورة {s} | الآية {a}': 'Surah {s} | ayah {a}',
    '{s} | الآية {a}': '{s} | ayah {a}',
    'حجم الصفحة': 'Page size',
    ' | محسوب': ' | calculated',
    '{a} من {b} صفحة | بقي {d}': '{a} of {b} pages | {d} left',
    '{c} | بدون هدف | {d}': '{c} | no target | {d}',
    '{d} وأنت على الخطة تمامًا.': '{d}, and you are exactly on plan.',
    '{d} وأنت متأخر {n} صفحة عن الخطة.': '{d}, and you are {n} pages behind plan.',
    '{d} وأنت متقدّم {n} صفحة على الخطة.': '{d}, and you are {n} pages ahead of plan.',
    '{n} ذكر': '{n} dhikr',
    '{s} | {b} علامة | {n} ملاحظة | {h} نطاق': '{s} | {b} bookmarks | {n} notes | {h} ranges',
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
    'أنت غير مستثنى من تحسين البطارية. النظام قد يؤخّر التنبيه أو يمنعه.': 'This app is not exempt from battery optimisation. The system may delay or block the notification.',
    'أنت متجه إلى القبلة': 'You are facing the qibla',
    'أوقف الصوت': 'Stop the sound',
    'إخفاء': 'Hide',
    'إعادة': 'Repeat',
    'إعادة الضبط': 'Reset',
    'إعادة الفحص': 'Check again',
    'إعدادات البطارية': 'Battery settings',
    'إن انتفعْتَ به، فادعُ الله أن ينفع به، وأن يتقبّله خالصًا لوجهه الكريم.': 'If it benefits you, ask Allah that it benefit others, and that He accept it purely for His sake.',
    'إيقاف': 'Stop',
    'ابدأ القراءة': 'Start reading',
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
    'اتجاه البوصلة غير مؤكد الآن، وقد يزيد الفارق قليلًا.':
        'The compass direction is uncertain right now, and the difference may grow a little.',
    'الاهتزاز مغلق من إعدادات النظام': 'Vibration is off in the system settings',
    'البيانات': 'Data',
    'التاريخ الهجري على تقويم أم القرى': 'Hijri date on the Umm al-Qura calendar',
    'التالي: {t}': 'Next: {t}',
    'التبديل إلى المظهر الداكن': 'Switch to the dark theme',
    'التبديل إلى المظهر الفاتح': 'Switch to the light theme',
    'التطبيق مبني على حزم مفتوحة المصدر، ولكل حزمة ترخيصها. ': 'The app is built on open-source packages, and each package carries its own licence. ',
    'التطبيق مستثنى من تحسين البطارية وغير مقيّد.': 'The app is exempt from battery optimisation and unrestricted.',
    'التطبيق مقيّد في الخلفية. افتح إعدادات التطبيق وأزل التقييد.': 'The app is restricted in the background. Open the app settings and remove the restriction.',
    'التفسير': 'Tafsir',
    'التنبيهات غير مضبوطة بعد': 'Notifications are not set up yet',
    'التنبيهات مضبوطة': 'Notifications are set up',
    'التنبيهات والأذان': 'Notifications and adhan',
    'الثالث': 'Third',
    'الثاني': 'Second',
    'الجدولة': 'Scheduling',
    'الحجم المختار هو حجم النص على الصفحة. وإذا لم يتّسع النص لإطار الصفحة عند حجم أكبر، تُمرَّر الصفحة عموديًا ولا تُصغَّر.': 'The size you choose is the size of the text on the page. If the text no longer fits the page frame at a larger size, the page scrolls instead of shrinking.',
    'الخصوصية': 'Privacy',
    'الذكر': 'Dhikr',
    'الذكر والهدف': 'Dhikr and target',
    'الرابع': 'Fourth',
    'الصباح': 'Morning',
    'الصباح والمساء': 'Morning and evening',
    'الصوت': 'Sound',
    'العرض': 'Display',
    'الفارق {d}': 'Difference {d}',
    'الفارق أقل من درجة': 'Less than a degree apart',
    'المساء': 'Evening',
    'المسبحة': 'Tasbih',
    'المشاركة': 'Sharing',
    'المصادر والتراخيص': 'Sources and licences',
    'المظهر': 'Theme',
    'المظهر وحجم الخط': 'Theme and text size',
    'المواعيد': 'Appointments',
    'النظام وضع التطبيق في مجموعة نائمة. قد لا يصل التنبيه في وقته.': 'The system put the app in a sleeping group. The notification may not arrive on time.',
    'الهدف': 'Target',
    'الهدف {n}': 'Target {n}',
    'اليوم {t}': 'Today {t}',
    'اهتزاز': 'Vibrate',
    'بدون ذكر': 'No dhikr',
    'بدون هدف': 'No target',
    'بدون هدف. العدّ مستمر': 'No target. Counting continues',
    'بقي': 'Left',
    'بقي من الأيام': 'Days left',
    'بلغت {n}. تابع أو أعد الضبط': 'You reached {n}. Continue or reset',
    'بيانات الأذكار غير متاحة': 'The adhkar data is not available',
    'تحميل': 'Download',
    'تراخيص البرمجيات المفتوحة': 'Open-source licences',
    'التراخيص': 'Licences',
    'تشخيص التنبيهات': 'Notification diagnostics',
    'تشغيل': 'Play',
    'تعذّر حساب المواقيت': 'The prayer times could not be calculated',
    'تعذّر قراءة حالة تحسين البطارية على هذا الجهاز.': 'The battery-optimisation state could not be read on this device.',
    'تلاوة': 'Recitation',
    'تم ضبط البوصلة.': 'The compass is calibrated.',
    'توقفت عند الآية {a} | صفحة {p}': 'Verse {a} | page {p}',
    'حجم خط المصحف': 'Mushaf text size',
    'حدِّد موعدًا': 'Set an appointment',
    'حسب إعلان دار الإفتاء المصرية': 'Per the announcement of Dar al-Ifta al-Misriyyah',
    'حسب النظام': 'Per the system',
    'حقوق النشر': 'Copyright',
    'داكن': 'Dark',
    'دليل المستخدم': 'User guide',
    'ذكر آخر…': 'Another dhikr…',
    // The tasbih's dhikr names in English (owner, 30 December). The words being
    // counted are Arabic in both languages; these are the names the chips and
    // the line over the counter carry.
    'سبحان الله': 'SubhanAllah',
    'الحمد لله': 'Alhamdulillah',
    'الله أكبر': 'Allahu Akbar',
    'لا إله إلا الله': 'La ilaha illa Allah',
    'أستغفر الله': 'Astaghfirullah',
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
    'صدرت نسخة جديدة من التطبيق': 'A new version of the app is available',
    'قرأت': 'Read',
    'قرأت {p} صفحة في {d} من ٧ أيام': 'You read {p} pages on {d} of 7 days',
    'قريب من القبلة': 'Close to the qibla',
    'غير موثوقة': 'Unreliable',
    'منخفضة': 'Low',
    'متوسطة': 'Medium',
    'عالية': 'High',
    'دقة البوصلة عند آخر قراءة: {v}': 'Compass accuracy at the last reading: {v}',
    'لا': 'No',
    'لا أذكار في هذا القسم': 'No adhkar in this section',
    'لا أذكار هنا': 'No adhkar here',
    'لا تفسير متاح لهذه الآية على هذا الجهاز.': 'No tafsir is available for this verse on this device.',
    'لا نتائج لـ «{q}»': 'No results for "{q}"',
    'لم تبدأ بعد': 'Not started yet',
    'لم تختر قارئًا بعد': 'You have not chosen a reciter yet',
    'لم تُثبَّت بيانات هذا القسم.': 'This section is not installed.',
    'لم تُثبَّت قاعدة الأذكار على هذا الجهاز.': 'The adhkar database is not installed on this device.',
    'لم تُثبَّت كل التنبيهات عند النظام، ناقص {list}. اضغط «أعِد الجدولة».': 'Not every notification was registered with the system, missing {list}. Tap "Reschedule".',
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
    'مُفعَّلة | {n} مواعيد': 'On | {n} times',
    'مُفعَّلة | لم تُحدَّد المواعيد': 'On | times not set',
    'نص الصلاة على النبي': 'The salawat text',
    'نعم': 'Yes',
    'هذا الأسبوع': 'This week',
    'هذا العمل صدقةٌ لوجه الله تعالى.': 'This work is given for the sake of Allah.',
    'هذا الفصل فارغ في البيانات المثبّتة.': 'This section is empty in the installed data.',
    'هذا بيان ملكية التطبيق، وليس ترخيصًا للمحتوى.': 'This is a statement of who owns the app, not a licence for the content.',
    'هل حفظت آية أمس؟': 'Did you memorise yesterday\'s verse?',
    'وإن وجدتَ فيه خطأً فسدِّده لي، وإن وجدتَ فيه خيرًا فانشره.': 'If you find a mistake in it, correct it for me; if you find good in it, pass it on.',
    'ورق': 'Paper',
    'ولا تنسَني من دعوةٍ صادقة؛ فربَّ دعوةٍ بظهر الغيب تُغيّر كل شيء.': 'And do not forget me in a sincere prayer; a prayer made in my absence can change everything.',
    'آية الصلاة': 'The prayer verse',
    'آية الصلاة: آية لكل صلاة من الصلوات الخمس، تتغيّر بعد الأذان بعشر دقائق، وتحملها البطاقة في الرئيسية والإشعار معًا.': 'The prayer verse: one verse for each of the five prayers, changing ten minutes after the adhan, carried by the card on Home and by the notification together.',
    'الإشعار وحده يُشغَّل ويُوقَف من «التنبيهات والأذان» بمفتاح «إظهار آية الصلاة في الإشعارات»، وهو إشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.': 'The notification alone is switched on and off from "Alerts and Adhan" with the "Show the prayer verse in notifications" switch, and it is a silent notification; the card on Home shows the verse at all times.',
    'قسم «الصلاة على النبي» في صفحة التنبيهات يُفعّل تذكيرًا بها: عدد المرات في اليوم من واحدة إلى خمس، والمواعيد التي تضيفها أنت؛ ولا مواعيد افتراضية.': 'The "Salawat on the Prophet" section on the Alerts page turns on a reminder for it: the number of times a day from one to five, and the times you add yourself; there are no default times.',
    'كيف تقرأ المصحف': 'How to read the mushaf',
    'من تبويب «القرآن» افتح بطاقة «المصحف» لتبدأ من الصفحة التي وقفت عندها، أو من الفهرس لتختار سورة.': 'From the "Quran" tab open the "Mushaf" card to start from the page you stopped at, or use the index to choose a surah.',
    'الصفحة صفحة مصحف مطبوعة: لا تُمرَّر إلا إذا كبّرت الخط فوق حجم الصفحة. المس الشاشة مرة ليظهر شريط الصفحة، ومسّة أخرى ليختفي.': 'The page is a printed mushaf page: it does not scroll unless you enlarge the text beyond the page size. Tap the screen once and the page bar appears, tap again and it hides.',
    'المس آية مسًّا مطوّلًا لتفتح لوحة الآية: التفسير، والنسخ، والمشاركة، والملاحظة، والانتقال إلى الصفحة.': 'Long-press a verse to open the verse panel: tafsir, copy, share, note, and jump to the page.',
    'الصلاة والمواقيت والقبلة': 'Prayer, times and qibla',
    'تبويب «الصلاة» يعرض المواقيت الخمسة والوقت الباقي للصلاة القادمة، ولكل صلاة نمط تنبيه: أذان، أو اهتزاز، أو صامت.': 'The "Prayer" tab shows the five times and the time left to the next prayer, and every prayer has an alert mode: adhan, vibrate, or silent.',
    'من زرّ الترس تضبط المدينة أو موقع الجهاز، وطريقة الحساب، والمنطقة الزمنية. ولا يوجد تعديل يدوي بالدقائق لأي صلاة.': 'From the gear button you set the city or the device location, the calculation method, and the time zone. There is no manual minute adjustment for any prayer.',
    'القبلة بوصلة تعمل بحسّاس الجهاز؛ وإن كان الحسّاس غير دقيق يقول التطبيق ذلك ولا يدّعي دقة لا يملكها.': 'The qibla is a compass that uses the device sensor; if the sensor is not accurate the app says so and does not claim an accuracy it does not have.',
    'التلاوة والتظليل': 'Recitation and highlighting',
    'من بطاقة «القراء» في تبويب «القرآن» تختار القارئ، ثم السورة، فيُفتح المصحف على أولها ويبدأ التشغيل.': 'From the "Reciters" card in the "Quran" tab you choose the reciter, then the surah, and the mushaf opens at its beginning and playback starts.',
    'أثناء التلاوة تُظلَّل الآية التي تُقرأ، ويظهر شريط التشغيل أسفل الصفحة. المسّة الواحدة تُظهر الشريط، والمسّ المطوّل يفتح لوحة الآية.': 'While reciting, the verse being read is highlighted and the player bar appears at the bottom of the page. A single tap shows the bar, and a long press opens the verse panel.',
    'التلاوة تُبثّ من الشبكة ولا تُحمَّل مع التطبيق، فتحتاج اتصالًا. أما النص والتفسير والأذكار فتعمل دون اتصال.': 'Recitation is streamed from the network and is not bundled with the app, so it needs a connection. The text, tafsir and adhkar work offline.',
    'الأذكار والمسبحة': 'Adhkar and the tasbih',
    'تبويب «الأذكار» يجمع أذكار الصباح والمساء والنوم وغيرها، ولكل ذكر عدّاده.': 'The "Adhkar" tab gathers the morning, evening, sleep and other adhkar, and each dhikr has its own counter.',
    'المسبحة في تبويب «الرئيسية» تعدّ ما تُسبّح به، وتُصفَّر بضغطة واحدة بلا سؤال.': 'The tasbih in the "Home" tab counts what you say, and is reset with one tap without asking.',
    'الختمة والحفظ': 'Khatma and memorisation',
    'الختمة خطة تقسم المصحف على أيام، وتُظهر في الرئيسية ما عليك اليوم وما فاتك.': 'The khatma is a plan that divides the mushaf over days, and shows on Home what is due today and what you missed.',
    'الحفظ والمراجعة: تحدّد المقدار الذي تحفظه، ويراجعك التطبيق عليه، ويسألك سؤال اليوم مرة واحدة.': 'Memorisation and review: you set the amount you memorise, the app reviews you on it, and asks you the daily question once.',
    'العلامات والملاحظات': 'Bookmarks and notes',
    'العلامة تُحفظ من أيقونة العلامة في شريط الصفحة، وتجدها في تبويب «القرآن» ثم «العلامات».': 'A bookmark is saved from the bookmark icon in the page bar, and you find it in the "Quran" tab, then "Bookmarks".',
    'الملاحظة تُكتب على آية بعينها: مسّ مطوّل على الآية ثم «ملاحظة»، وتظهر في «الملاحظات».': 'A note is written on a particular verse: long-press the verse, then "Note", and it appears in "Notes".',
    'من «المزيد» ثم «التنبيهات والأذان» تختار لكل صلاة نمطها، وتضبط نافذة الرسالة اليومية.': 'From "More", then "Alerts and adhan", you choose each prayer\'s mode and set the daily message window.',
    'إن لم يصل تنبيه، فالبطاقة في صفحة الصلاة تقول السبب: الإشعارات غير مسموح بها، أو القناة موقوفة في إعدادات أندرويد، وزرّها يفتح الصفحة التي تُضبط منها.': 'If no alert arrives, the card on the Prayer page says why: notifications are not allowed, or the channel is stopped in Android settings, and its button opens the page where that is set.',
    'العرض واللغة': 'Display and language',
    'من «المزيد» ثم «المظهر وحجم الخط» تختار لون الصفحة وحجم خط المصحف، وأحجام الخط كلها معروضة بآية حقيقية لتراها قبل الاختيار.': 'From "More", then "Appearance and text size", you choose the page colour and the mushaf text size, and every size is shown on a real verse so you see it before choosing.',
    'اللغة تُغيَّر من صفّ «اللغة» في «المزيد»: العربية أو الإنجليزية. المصحف والأذكار يبقيان عربيين في اللغتين.': 'The language is changed from the "Language" row in "More": Arabic or English. The mushaf and the adhkar stay Arabic in both languages.',
    'النسخ يحفظ علاماتك وملاحظاتك ومواضع قراءتك وخطتك في ملف، والاستعادة تُعيدها.': 'The backup saves your bookmarks, notes, reading positions and plan in a file, and restore brings them back.',
    'الاستعادة تكتب فوق ما في الجهاز، ولهذا هي آخر صفّ في «المزيد».': 'Restore overwrites what is on the device, which is why it is the last row in "More".',
    'إظهار آية الصلاة في الإشعارات': 'Show the prayer verse in notifications',
    'الإشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.': 'The notification is silent; the card on Home shows the verse in any case.',
    'الخامس': 'Fifth',
    'قريبًا': 'Soon',
    'المواعيد والإعدادات': 'Times and settings',
    'التطبيق محدّث': 'The app is up to date',
    'iqra': 'iqra',
    'الشكل': 'Appearance',
    'راجعته': 'Reviewed',
    'حذف النطاق؟': 'Delete this range?',
    'يُحذف النطاق وسجل مراجعته. لا يمكن التراجع.': 'The range and its review history are deleted. This cannot be undone.',
    'احذف': 'Delete',
    'نطاق حفظ جديد': 'New memorisation range',
    'سيُسجَّل: {s} {r} | {n} {w} | أول مراجعة غدًا': 'Will be saved: {s} {r} | {n} {w} | first review tomorrow',
    'عدد آيات السورة {n}': 'The surah has {n} verses',
    'أحفظه بالفعل': 'I already know it',
    'يبدأ في جدول المراجعة من اليوم': 'It enters the review schedule today',
    'أضف': 'Add',
    'المستحق اليوم': 'Due today',
    'تمّ. سجّل ورد اليوم': 'Done. Log today’s portion',
    'ورد اليوم مسجّل': 'Today’s portion is logged',
    'إنهاء الخطة والبدء من جديد': 'End the plan and start again',
    'إنهاء الخطة؟': 'End the plan?',
    'يُحذف الورد الحالي. الختمات التي أتممتها تبقى في السجل.': 'The current portion is deleted. The khatmas you finished stay in the record.',
    'أنهِ': 'End',
    'خط اسم التطبيق على شاشة الإطلاق': 'The app name face on the launch screen',
    'عن': 'About',
    'المساعدة': 'Help',
    'اختر القارئ': 'Choose a reciter',
    'اختر سورة': 'Choose a surah',
    'التوقيت متاح. سيُظلَّل الآية الجارية': 'Timings available. The current verse is highlighted',
    'البسملة': 'Basmala',
    'هذا القارئ بلا توقيت آيات. التلاوة تعمل بدون تظليل': 'This reciter has no verse timings. It plays without a highlight',
    'توقيت هذه السورة غير متاح. التلاوة تعمل بدون تظليل': 'Timings for this surah are not available. It plays without a highlight',
    'جارٍ تحميل التوقيت…': 'Loading the timings…',
    'السرعة': 'Speed',
    'تكرار الآية': 'Repeat the verse',
    'يعيد الآية الجارية': 'Repeats the current verse',
    'يحتاج بيانات توقيت': 'Needs verse timings',
    'تعذّر التشغيل: {e}': 'Could not play: {e}',
    'الآيات': 'Verses',
    'تلقائي، ساعة الجهاز': 'Automatic, the device clock',
    'الموقع': 'Location',
    'موقعي الحالي': 'My current location',
    'إعدادات المواقيت': 'Prayer time settings',
    'لا مواعيد': 'No reminders',
    'موعد واحد': 'One reminder',
    'موعدان': 'Two reminders',
    '{n} مواعيد': '{n} reminders',
    'الإشعارات مقفولة. لن يصلك تنبيه الصلاة.': 'Notifications are off. You will not get the prayer reminder.',
    'اسمح': 'Allow',
    'التنبيه قد يتأخر دقيقة أو دقيقتين عن الأذان.': 'The reminder may come a minute or two after the adhan.',
    'التنبيهات محتاجة ضبط من جديد.': 'The reminders need setting up again.',
    'iqra. القرآن كامل على هاتفك.': 'iqra. The whole Quran on your phone.',
    'مجانًا، وبدون إنترنت.': 'Free, and without internet.',
    'تخطي': 'Skip',
    'اقرأ بالوضع الذي يريحك، وأكمل من حيث توقفت.': 'Read in the mode that suits you, and carry on from where you stopped.',
    'مواقيت الصلاة محسوبة لموقعك.': 'Prayer times are calculated for your location.',
    'مع تنبيه قبل الأذان.': 'With a reminder before the adhan.',
    'تتحدث المواقيت تلقائيًا مع موقعك، وتختار صوت الأذان.': 'The times update with your location, and you choose the adhan voice.',
    'ختمة القرآن في مدة تحددها.': 'A khatma of the Quran in a span you set.',
    'ويحسب لك ما تقرأه كل يوم.': 'And it works out what you read each day.',
    'اختر المدة، ويقسم التطبيق الصفحات عليك، ويخبرك إن كنت متقدمًا أو متأخرًا.': 'Choose the span: the app divides the pages for you and tells you whether you are ahead or behind.',
    'الأذكار بعدّاد يتذكر موضعك.': 'Adhkar with a counter that remembers your place.',
    'صباحًا ومساءً، وبعد كل صلاة.': 'Morning and evening, and after every prayer.',
    'عدّاد يحفظ ما وصلت إليه حتى لو أغلقت التطبيق.': 'A counter that keeps your place even if you close the app.',
    'شريطا القراءة صارا طبقة فوق الصفحة: لا يزحزان النص ولا يقصّان آخر سطر.': 'The two reading bars are now a layer over the page: they neither shift the text nor cut its last line.',
    'زخرفة اسم السورة تحت شريط الحالة والكاميرا، وظاهرة في الحالتين.': 'The surah name ornament sits below the status bar and the camera, and stays visible in both states.',
    'القراءة والتظليل أخفّ: دوسة واحدة لا تعيد بناء الصفحة.': 'Reading and the highlight are lighter: one tap no longer rebuilds the page.',
    'الأجزاء والأحزاب': 'Juz’ and hizb',
    'الأجزاء': 'Juz’',
    'الأحزاب': 'Hizb',
    'الجزء': 'Juz’',
    'الحزب': 'Hizb',
    'التقسيمات غير متاحة': 'Divisions are not available',
    '{s} | الآية {a} | {n} آية': '{s} | verse {a} | {n} verses',
    'افتح المصحف مرة واحدة ليُحسب عدد صفحاته، ثم ابدأ الختمة.': 'Open the mushaf once so its page count is measured, then start the khatma.',
    '{n} صفحة في {d}': '{n} pages over {d}',
    'أُتمّت في {d}': 'Finished on {d}',
    'تمّ ورد اليوم': 'Today’s portion is done',
    'عليك اليوم': 'Due today',
    'لا ورد اليوم': 'No portion today',
    'من صفحة {a} إلى صفحة {b}': 'From page {a} to page {b}',
    'ينتهي': 'Ends',
    'أتممت الختمة. تُحفظ في ختاماتك.': 'You finished the khatma. It is kept in your record.',
    'انتهى وقت الخطة وبقي {n} صفحة. كلها عليك اليوم.': 'The plan’s time is up and {n} pages remain. All of them are due today.',
    'أتممت ورد اليوم.': 'You finished today’s portion.',
    'قرأت اليوم {a} من {b}.': 'You read {a} of {b} today.',
    'لا شيء مستحق اليوم.': 'Nothing is due today.',
    '{n} للمراجعة.': '{n} to review.',
    'حذف النطاق': 'Delete the range',
    'هذا المدى يتقاطع مع نطاق محفوظ بالفعل': 'This range overlaps a range you already saved',
    'السورة': 'Surah',
    'من الآية': 'From verse',
    'إلى الآية': 'To verse',
    'المدى غير صحيح: من ١ إلى {n}': 'The range is not valid: from 1 to {n}',
    '{n} ذكرًا في {half}': '{n} adhkar in {half}',
    '{n} ذكرًا | {state}': '{n} adhkar | {state}',
    'لم يبدأ': 'Not started',
    '{n} مكتمل': '{n} done',
    'دائرة': 'Disc',
    'بارزة': 'Raised',
    'خرزات': 'Beads',
    'درس': 'Lesson',
    'تعذّر قراءة الآية الآن.': 'The ayah could not be read just now.',
    'اسمع وأعد': 'Listen and repeat',
    'اقرأ من حفظك': 'Recite from memory',
    'اختبر نفسك': 'Test yourself',
    'النتيجة': 'Result',
    'يقرؤها عليك كلمة كلمة': 'It recites it to you, word by word',
    'أعدت معه {n} مرة': 'You repeated with it {n} times',
    'أعد معه ثلاث مرات قبل أن تُخفى': 'Repeat with it three times before it is hidden',
    'الكلمة المظلَّلة هي التي تُقرأ الآن': 'The shaded word is the one being read now',
    'أعدت معه': 'I repeated with it',
    'أخفِ النص': 'Hide the text',
    'قارن ما قلته بما هو مكتوب، ثم اختبر نفسك.': 'Compare what you said with what is written, then test yourself.',
    'أعد الاستماع': 'Listen again',
    'النص مخفي': 'The text is hidden',
    'اقرأ الآية من حفظك، ثم أظهرها وقارن': 'Recite the ayah from memory, then reveal it and compare',
    'تلميح: تبدأ بـ «{w}»': 'Hint: it begins with "{w}"',
    'أظهر النص وقارن': 'Reveal the text and compare',
    'لم أتذكرها': 'I could not recall it',
    'ضع الكلمة في مكانها': 'Put each word in its place',
    'اضغط الكلمة ثم الفراغ، ويُحسب لك': 'Tap a word, then its gap, and it is counted for you',
    'تحقق من إجابتي': 'Check my answer',
    '{a} من {b} صحيحة': '{a} of {b} right',
    'أتممتها كلها': 'You placed them all',
    'كلمة تحتاج إعادة': 'One word needs repeating',
    'ما أخطأت فيه': 'What you missed',
    'أعد ما أخطأت فيه': 'Repeat what you missed',
    'تم، سجّل المراجعة': 'Done, record the review',

    ' | في وقته': ' | on time',
    ' | متأخر {n} ث': ' | late {n} s',
    ' | مبكر {n} ث': ' | early {n} s',
    ' | لم يُنشر: الإشعارات موقوفة للتطبيق': ' | not posted: notifications are off for the app',
    ' | لم يُنشر: قناة التنبيه موقوفة': ' | not posted: the alert channel is off',
    ' | لم يُنشر: تعذّر بدء تشغيل الصوت': ' | not posted: the sound could not start',
    ' | لم يُنشر: خطأ': ' | not posted: error',
    'تنبيه': 'Alert',
    '{head}: كان مجدولًا {armed}، أُطلق {fired}': '{head}: scheduled {armed}, fired {fired}',
    'خدمة الموقع مغلقة في الجهاز': 'Location services are off on this device',
    'الإذن مرفوض. اختر مدينتك من القائمة': 'Permission refused. Choose your city from the list',
    'تعذّر تحديد الموقع. اختر مدينتك من القائمة': 'Could not get the location. Choose your city from the list',
    'جارٍ تحديد الموقع…': 'Locating…',
    'يُستخدم لحساب المواقيت والقبلة فقط': 'Used only for the prayer times and the qibla',
    'المدن': 'Cities',
    'المعتمدة في مصر': 'Recognised in Egypt',
    'القبلة ': 'Qibla ',
    ' من الشمال': ' from north',
    'الهاتف الآن على {d} من الشمال': 'The phone is now at {d} from north',
    'حرّك الهاتف على شكل 8 في الهواء حتى تستقر البوصلة.\nيختفي هذا التنبيه وحده عندما تصحّ القراءة.': 'Move the phone in a figure 8 in the air until the compass settles.\nThis note goes away on its own when the reading is right.',
    'البوصلة غير موثوقة الآن. كيف أضبطها؟': 'The compass is not reliable right now. How do I settle it?',
    'دقة البوصلة منخفضة الآن، والاتجاه يتحسّن من نفسه.': 'The compass accuracy is low right now, and the direction improves on its own.',
    'اتجاه البوصلة مستقر الآن.': 'The compass direction is steady now.',
    'هذا الجهاز لا يهتز، فلن تشعر بالقبلة عند الدوران.': 'This device has no vibrator, so you will not feel the direction as you turn.',
    'هذا الجهاز لا يهتز، فلن تشعر بالعدّ': 'This device has no vibrator, so you will not feel the count.',
    'القبلة صارت تُهديك بالاهتزاز: كلما اقتربت من الاتجاه تسرّع الاهتزاز، وعلى الاتجاه نفسه يصير نبضة طويلة هادئة. من لا يستطيع النظر إلى الشاشة يقدر يجد القبلة باللمس وحده.':
        'The qibla now guides you by touch: the tick speeds up as you approach the direction, and on the direction itself it becomes a long calm pulse. Someone who cannot look at the screen can find the qibla by feel alone.',
    'اهتزاز القبلة لم يعد له مفتاح: هو الطريقة، لا خيار.':
        'The qibla\'s vibration is no longer a switch: it is the method, not an option.',
    'المسبحة تحتفظ باختياريها: اهتزاز أو صامت. وإن اخترت اهتزاز والجهاز لا يهتز أو النظام كاتم الصوت، السطر يقول لك أي الحالتين هي بدل أن يسكت.':
        'The counter keeps its two choices, vibrate or silent. If you choose vibrate and the phone cannot vibrate, or the system is silencing it, the line says which of the two it is instead of staying quiet.',
    'تسمية الزر صارت «اهتزاز» بدل «هزاز» في كل التطبيق: صف الصلاة، والإعدادات، والمساعدة.':
        'The control is named "اهتزاز" instead of "هزاز" everywhere: the prayer row, the settings and the help.',
    'شاشة القبلة: أزلنا زر «إعادة المعايرة» وسطر «حرّك الهاتف على شكل رقم ٨». لم يبقَ في الشاشة أي طلب منك أن تعاير البوصلة.':
        'The qibla screen: the recalibrate button and the figure-of-eight line are gone. Nothing on the screen asks you to calibrate the compass any more.',
    'اهتزاز القبلة صار أبسط: لا شيء وأنت بعيد، ثم تنبيه خفيف حين تقترب، ثم نبضة واحدة واضحة على الاتجاه تتكرر بهدوء إن بقيت عليه.':
        'The qibla\'s vibration is simpler: nothing while you are far, a gentle tick when you come close, and one clear pulse on the direction that repeats calmly if you stay on it.',
    'أي إشارة إلى شكل الرقم ٨ صارت بالرقم اللاتيني 8، لأن ٨ العربية تُقرأ V ولا تُشبه الثمانية.':
        'Every mention of the figure eight now uses the Latin 8, because the Arabic ٨ reads as a V and does not look like an eight.',
    'وفي القبلة خطأ كان يستحق التنبيه: السهم كان يشير إلى جهة والرقم المكتوب يقول جهة أخرى. الرقم كان صحيحًا والسهم هو الذي أخطأ، وقد صُحّح. الآن السهم والرقم يقولان الشيء نفسه، وإن كان الفارق ٩٠° سترى السهم ربع دورة بعيدًا، وإن كنت على القبلة تراه تحته تمامًا.':
        'And a fault on the qibla screen worth naming: the mark pointed one way while the number said another. The number was right and the mark was wrong, and it is fixed. They now say the same thing: at 90 degrees the mark is a quarter turn away, and on the qibla it sits directly under the pointer.',
    'بطاقة الأذكار في الرئيسية صار شعارها المسبحة، نفس شعار التبويب الذي تفتحه، بدل علامتي التنصيص.':
        'The adhkar card on the home screen now wears the prayer beads - the same mark as the tab it opens - instead of quotation signs.',
    'التقويم الهجري صار تقويم مصر. التطبيق كان يحسب الشهر بجدول أم القرى، وهو يخالف ما أُعلن في مصر: يوم ١٢ سبتمبر ٢٠٢٦ كان في مصر ٣٠ ربيع الأول، وكان التطبيق يقول ١ ربيع الآخر. صار الجدول المصري مضمَّنًا في التطبيق، والرئيسية والتقويم والمناسبات كلها تقرأ منه.':
        'The Hijri calendar is Egypt\'s calendar now. The app counted months by the Umm al-Qura table, which disagrees with what Egypt announced: 12 September 2026 was 30 Rabi al-Awwal in Egypt while the app said 1 Rabi al-Thani. The Egyptian table ships inside the app, and the home screen, the calendar and the holiday marks all read it.',
    'خطأ في العدّ: عدد الأيام الباقية كان ينقص يومًا كاملًا في يوم تغيير التوقيت الصيفي، لأن الفرق كان يُحسب بالساعات ثم يُقطع. صار يُحسب بالأيام.':
        'A counting fault: the days remaining dropped by a whole day on the day the clocks change, because the difference was counted in hours and then cut. It is counted in days now.',
    'وخطأ ثانٍ في التقويم: الشهر الذي أُعلن ثلاثين يومًا كان يقفز يومًا عند آخره، فيغيب يوم من الشهر. صار يعدّ الثلاثين كما أُعلنت.':
        'And a second calendar fault: a month announced as thirty days skipped a day at its end, so one day of it went missing. It counts the thirty as announced now.',
    'شاشة التقويم صارت صفحة كاملة: الشهر كله، وأعياد مصر ومناسباتها معلَّمة عليه، والقمر، والمدى الميلادي للمدة، وسهم واحد للرجوع.':
        'The calendar is a page of its own now: the whole month, Egypt\'s holidays and occasions marked on it, the moon, the Gregorian span of the period, and one chevron to go back.',
    'تاريخ الرئيسية صار كبسولة زجاجية بحرفه العريض نفسه: تقرأه بلمحة، وإن لمسته فتح التقويم. لم يصغر حرف واحد ولم يتحرك شيء عن مكانه.':
        'The date on the home screen is a glass pill in the same bold type: you read it at a glance, and touching it opens the calendar. No letter got smaller and nothing moved from its place.',
    'أذكار الصباح والمساء صارتا بطاقتين: «أذكار الصباح» و«أذكار المساء»، ولكل واحدة عدّها من الذكر. والذكر المشترك بينهما يظهر فيهما لأنه مشترك في الكتاب، والذي لا وقت له فيهما. والنصوص نفسها لم يتغير فيها حرف.':
        'The morning and evening adhkar are two cards now, "أذكار الصباح" and "أذكار المساء", each with its own count of the dhikr. A dhikr shared by the two appears in both because it is shared in the book, and one the book leaves without a time appears in both. Not a letter of the text changed.',
    'وفي صفحة المصادر والتراخيص: «وقف لله تعالى» كما يشترطه الكتاب على غلافه، وسنة النشر، والردمك، ورابط صفحة الكتاب على دار الإسلام.':
        'On the sources and licences page: "وقف لله تعالى", as the book requires on its cover, the year of publication, the ISBN, and the link to the book\'s page on IslamHouse.',
    'ونص ترخيص المصحف من تنزيل صار يظهر كاملًا كما هو، لا ملخّصًا ولا مترجمًا.':
        'The Qur\'an text licence from Tanzil is shown in full now, as it stands, neither summarised nor translated.',
    'أسماء الشهور الهجرية صارت تتبع لغة التطبيق في صفحة التقويم: كانت الصفحة تعرض الاسم العربي وحده فيقول «رجب» داخل واجهة إنجليزية، وصارت تقول Rajab كما تقولها بطاقة الرئيسية.':
        'The hijri month names follow the app\'s language on the calendar page: the page showed the Arabic name alone, so it read "رجب" inside an English interface. It now says Rajab, as the home card already did.',
    'والاسم يأتي من جدول واحد بلغتين، فلا يقول التقويم اسمًا وتقول البطاقة اسمًا آخر، ويُختبر الاثنا عشر شهرًا في اللغتين.':
        'The name comes from one table in two languages, so the calendar and the home card can never name the same month differently, and all twelve are tested in both.',
    'سنة النشر: {y}': 'Year of publication: {y}',
    'ردمك: {i}': 'ISBN: {i}',
    'لم يُفتح المتصفح. العنوان: {u}': 'The browser did not open. The address: {u}',
    'لا يوفّر هذا الجهاز مستشعر اتجاه، أو لم يُسمح به. الاتجاه من الشمال هو {d}. استخدمه بوصلةً ثابتة.': 'This device has no direction sensor, or it was not allowed. The bearing from north is {d}. Use it as a fixed compass.',
    'اضبط البطارية ثم اضغط «أعِد الجدولة».': 'Fix the battery setting, then press "Reschedule".',
    'الصلاة على النبي {n}': 'Salawat {n}',
    'رسالة اليوم {n}': 'The day’s message {n}',
    'الصلاة {n}': 'Prayer {n}',
    'لم يصل تنبيه في وقته: النظام لم يسلّم سلسلة التنبيهات. اضبط البطارية ثم اضغط «أعِد الجدولة».': 'No alert arrived on time: the system did not deliver the chain of alerts. Fix the battery setting, then press "Reschedule".',
    'فهرس المصحف غير متاح': 'The surah index is not available',
    'لم تُثبَّت بيانات المصحف على هذا الجهاز.': 'The mushaf data is not installed on this device.',
    'إعدادات العرض': 'Display settings',
    'حُذفت العلامة': 'Bookmark deleted',
    'اسم العلامة': 'Bookmark name',
    'حُفظت العلامة': 'Bookmark saved',
    'مكية': 'Meccan',
    'مدنية': 'Medinan',
    'هذه الصفحة تُمرَّر عموديًا عند هذا الحجم': 'This page scrolls vertically at this size',
    'أضف علامة': 'Add a bookmark',
    'احذف العلامة': 'Delete the bookmark',
    'تشغيل من هنا': 'Play from here',
    'الملاحظة': 'Note',
    'لا يوجد تفسير': 'No tafsir',
    'المختصر': 'Al-Mukhtasar',
    'السعدي': 'Al-Saadi',
    'لا يوجد تفسير لهذه الآية': 'There is no tafsir for this verse',
    'في هذا المصدر. جرّب مصدرًا آخر.': 'in this source. Try another source.',
    'البحث القرآني': 'Quran search',
    'ابحث عن كلمة أو عبارة': 'Search for a word or a phrase',
    'ابحث في المصحف': 'Search the mushaf',
    'يتجاهل البحث التشكيل وصور الألف.': 'The search ignores the vowel marks and the forms of alif.',
    'جرّب كلمة أخرى أو صيغة أقصر.': 'Try another word, or a shorter form.',
    'قائمة القراء غير محمّلة': 'The reciter list is not loaded',
    'لم تُقرأ قائمة التلاوات المرفقة.': 'The bundled recitation list could not be read.',
    'ابحث باسم القارئ': 'Search by reciter name',
    'مسح': 'Clear',
    'التلاوات تُبثّ من الشبكة ولا تُحفظ على الجهاز؛ تحتاج اتصالًا للاستماع.': 'The recitations are streamed and not stored on the device; listening needs a connection.',
    'لا علامات بعد': 'No bookmarks yet',
    'افتح المصحف وأضف علامة من شريط الصفحة، وسمِّها كما تشاء.': 'Open the mushaf and add a bookmark from the page bar, then name it as you like.',
    'تعديل الاسم': 'Edit the name',
    'اكتب ملاحظتك هنا': 'Write your note here',
    'لا ملاحظات بعد': 'No notes yet',
    'اضغط رقم الآية في المصحف ثم «أضف ملاحظة».': 'Tap a verse number in the mushaf, then "Add a note".',
    'تعديل': 'Edit',
    'تعذّر عرض هذه الصفحة': 'This page could not be shown',
    'لم تُقرأ بيانات المصحف. أعد المحاولة.': 'The mushaf data could not be read. Try again.',
    'لا نص لهذه الصفحة': 'No text on this page',
    'تلاوة مع توقيت الآيات. يُجلب توقيت كل سورة عند تشغيلها': 'Recitation with verse timings. Each surah’s timings are fetched when it plays',
    'تلاوة عامة. لا تظليل آية بآية لهذا القارئ': 'Plain recitation. No verse-by-verse highlight for this reciter',
    'لم تُسجّل موضعًا بعد': 'No place recorded yet',
    'الرابط جاهز للمشاركة': 'The link is ready to share',
    'تعذّرت المشاركة على هذا الجهاز': 'Sharing is not possible on this device',
    'كل محتوى في التطبيق موثّق بمصدره وترخيصه.': 'Every piece of content in the app is documented with its source and its licence.',
    'التلاوة وخريطة الوقت': 'Recitation and the timing map',
    'القرآن الكريم': 'The Quran',
    'نص المصحف، Tanzil Project': 'The mushaf text, Tanzil Project',
    'لم يُفتح المتصفح. العنوان: https://tanzil.net': 'The browser did not open. The address is https://tanzil.net',
    'التاريخ الهجري': 'The Hijri date',
    'دار الإفتاء المصرية': 'Dar al-Ifta al-Misriyyah',
    'التلاوات': 'Recitations',
    'التلاوات وخريطة وقت الآيات': 'Recitations and the verse timing map',
    'المصدر: MP3Quran.net، https://www.mp3quran.net': 'Source: MP3Quran.net, https://www.mp3quran.net',
    'الصوت يُبثّ من مضيف MP3Quran ولا يُضمَّن داخل التطبيق.': 'The audio is streamed from the MP3Quran host and is not bundled inside the app.',
    'خرائط وقت الآيات مبنية على بيانات MP3Quran ومضمّنة داخل التطبيق.': 'The verse timing maps are built from MP3Quran data and bundled inside the app.',
    'تاريخ التحقق: 25 ديسمبر 2026': 'Date checked: 25 December 2026',
    'التلاوات بأصوات قرّائها، وحقوق التسجيلات لأصحابها.': 'The recitations are in their reciters’ voices, and the rights in the recordings belong to their owners.',
    'الخطوط': 'Fonts',
    'الخط العثماني حفص، مجمع الملك فهد': 'The Uthmanic Hafs face, King Fahd Complex',
    'Iqra Naskh، رخصة OFL 1.1': 'Iqra Naskh, OFL 1.1 licence',
    'IBM Plex Sans Arabic، رخصة OFL 1.1': 'IBM Plex Sans Arabic, OFL 1.1 licence',
    'خط الواجهة، كما هو من IBM دون تعديل.': 'The interface face, as it is from IBM, unmodified.',
    'نص المصدر كما ورد:': 'The source’s own words:',
    'لا يُعرض عدد التكرار إلا حيث نصّ المصدر عليه.': 'A repeat count is shown only where the source states one.',
    'ما يُحفظ على جهازك': 'What is kept on your device',
    'موضع القراءة، إعدادات العرض، تقدم الأذكار، عدد المسبحة، وتفضيلات التنبيه، كلها محفوظة محليًا.': 'Your reading place, the display settings, the adhkar progress, the tasbih count and the alert preferences, all kept locally.',
    'ما يخرج من جهازك': 'What leaves your device',
    'لا تلاوة قيد التشغيل الآن': 'No recitation is playing now',
    'لم تُثبَّت خريطة وقت لهذه التلاوة، فلا تظليل. الصوت يعمل، والتظليل متوقف.': 'No timing map is installed for this recitation, so there is no highlight. The audio plays and the highlight stays off.',
    'نص الرخصة كاملًا': 'The full licence text',
    'تعذّر فتح نص الرخصة داخل التطبيق.': 'The licence text could not be opened inside the app.',
    'الإصدار {v}': 'Version {v}',
    'حان وقت صلاة {s}': 'It is time for the {s} prayer',
    'صلِّ على النبي': 'Send blessings on the Prophet',
    'تعذّر تشغيل التلاوة': 'The recitation could not be played',
    'الملف غير موجود.': 'The file does not exist.',
    'الملف ليس نسخة احتياطية صالحة.': 'The file is not a valid backup.',
    'هذا الملف ليس نسخة من التطبيق.': 'This file is not a backup of the app.',
    'النسخة أحدث من هذا الإصدار من التطبيق.': 'The backup is newer than this version of the app.',
    'النسخة لا تحتوي بيانات.': 'The backup holds no data.',
    'المواقيت': 'Prayer times',
    'تمّ': 'Done',
    ' | البسملة': ' | Basmala',
    ' | الآية {n}': ' | verse {n}',
    'تطبيق iqra، قرآن كريم وتلاوة وتفسير ومواقيت الصلاة والأذكار، يعمل دون اتصال': 'iqra, the Quran, recitation, tafsir, prayer times and adhkar, and it works offline',
    'iqra | تطبيق القرآن الكريم': 'iqra | the Quran app',
    'بلاغ عن مشكلة، iqra {n} ({c})': 'Problem report, iqra {n} ({c})',
    '{s} | الآية {n}': '{s} | verse {n}',
    'السهم على الشمال المغناطيسي، والرقم على الشمال الحقيقي.': 'The needle points to magnetic north; the number is true north.',
    'ابدأ': 'Start',
    'التلاوة تبدأ من الموضع الذي تقرأ فيه، لا من أول السورة.': 'The recitation starts from the place you are reading, not from the top of the surah.',
    'صفحة المصحف تُضبط لتدخل الشاشة كاملة على كل أحجام الخط.': 'The mushaf page is fitted to fill the screen at every text size.',
    'الأشرطة تختفي عند القراءة لتملأ الصفحة الشاشة.': 'The bars step away while you read so the page fills the screen.',
    'الضغط على القسم المفتوح في الشريط السفلي يعيدك إلى أول شاشته.': 'Tapping the section you are already in, in the bottom bar, takes you back to the top of its screen.',
    'خط قسم القرآن يُرسم مرة واحدة عند فتح القسم ثم يثبت.': 'The Quran section’s line is drawn once when the section opens and then stays put.',
    'نطاق الحفظ الجديد أوضح ترتيبًا، والأرقام موحّدة في الشاشات.': 'The new memorisation range is laid out more clearly, and the numbers are consistent across screens.',
    'شريط الصلوات في الرئيسية بثلاث حالات: أزرق للصلاة القادمة، وأحمر داخل وقتها، ورمادي بعدها، والجدول في تبويب الصلاة يقول الشيء نفسه بالألوان نفسها.': 'The prayer strip on the home screen has three states: blue for the next prayer, red inside its time, and grey after it, and the table on the Prayer tab says the same thing in the same colours.',
    'الصلاة على النبي: عدد المرات في اليوم والمواعيد والصوت، دون مواعيد افتراضية.': 'Salawat: how many times a day, when, and the sound, with no default times.',
    'دليل المستخدم: صفحة لكل جزء من التطبيق، من أول صف في «المزيد».': 'The user guide: a page for each part of the app, from the first row in "More".',
    '«المزيد» في مجموعات، وصفّ «ما الجديد» هذا.': '"More" in groups, and this "What’s new" row.',
    'خمسة أخطاء أبلغت عنها، وتنقيح السطر الثاني في البطاقات.': 'Five bugs you reported, and the second line on the cards tightened up.',
    'مستحق للمراجعة': 'Due for review',
    '{n} آية': '{n} verses',
    'آخر مراجعة {d}': 'Last review {d}',
    'المراجعة {d}': 'Review {d}',
    'الآيات {a}–{b}': 'Verses {a}–{b}',
    '{n} صفحة': '{n} pages',
    'صفحة واحدة': 'one page',
    'صفحتان': 'two pages',
    '{n} صفحات': '{n} pages',
    '{n}، من صفحة {a} إلى {b}': '{n}, from page {a} to {b}',
    'الجزء {j}': 'Juz {j}',
    'الجزء {a}–{b}': 'Juz {a}–{b}',
    '، من صفحة {a} إلى {b}': ', from page {a} to {b}',
    '، غير متتابعة': ', not consecutive',
    '، صفحة {a}': ', page {a}',
    '، منها {n} بلا أرقام': ', {n} of them without page numbers',
    'بقي من ورد اليوم {n} | ينتهي {d}': '{n} left today · Ends {d}',
    'الورد ما عليك اليوم: يبدأ من أول صفحة لم تقرأها وينتهي بنصيب اليوم. والجزء نحو {j} صفحة، وهو علامة تحت الورد لا حسابه.': 'Today’s portion starts at the first page you have not read and ends where the day’s share ends. A juz is about {j} pages; it marks where the portion falls, it is not the portion.',
    'إن فاتك يوم لم يُلغَ ورده: يُضاف إلى ما بعده، فيكبر ورد الغد بقدره.': 'A missed day is not dropped: its pages move to the day after it, so tomorrow’s portion grows by that much.',
    'ختمات أتممتها': 'Khatmas you finished',
    '{a} من {b}': '{a} of {b}',
    '{n} تلاوة كاملة المصحف': '{n} recitations of the whole mushaf',
    'عليك اليوم {n} صفحة | بقي {d}': 'Due today {n} pages | {d} left',
    '{k} | {n} آية': '{k} | {n} verses',
    'صفحة {n}': 'Page {n}',
    'حجم خطّ الجهاز كبير جدًا على صفحة المصحف، فلا يبقى لها موضع. صغّر حجم الخط من إعدادات العرض ثم عُد إلى هنا.': 'The device’s text size is too large for the mushaf page, so no room is left for it. Reduce the text size in Display settings, then come back.',
    'متابعة التلاوة | صفحة {n}': 'Following the recitation | page {n}',
    'متابعة التلاوة | {s} {a} | صفحة {p}': 'Following the recitation | {s} {a} | page {p}',
    'تعذّر التشغيل. التلاوة تحتاج اتصالًا بالإنترنت، والنص والتفسير والبحث تعمل بدونه.': 'It could not play. The recitation needs an internet connection; the text, the tafsir and the search work without one.',
    'هذا التفسير يغطي مقطعًا من الآية {a} إلى {b}، وليس هذه الآية وحدها.': 'This tafsir covers a passage from verse {a} to verse {b}, not this verse alone.',
    'لا قارئ بهذا الاسم. القائمة تعرض {n} قارئًا.': 'No reciter has that name. The list shows {n} reciters.',
    'تُظلَّل الآية الجارية': 'the current verse is highlighted',
    'ملاحظة على {s} | {n}': 'Note on {s} | {n}',
    'الجزء {n}': 'Juz’ {n}',
    'التاريخ الهجري المعلن. يُطلب مرة واحدة في اليوم، ويُحفظ التاريخ الذي أُعلن مع اليوم الميلادي الذي ورد فيه، ثم يُعدّ منه بقية الشهر. وإن تعذّر الطلب عُرض التاريخ المحسوب على تقويم أم القرى مع بيان ذلك. والتقويم الهجري عند أهله يقوم على رؤية الهلال لا على الحساب، فقد يختلف اليوم بين بلد وبلد بيوم، والتاريخ هنا ليس حكمًا شرعيًا.': 'The announced Hijri date. It is requested once a day; the date that was announced is kept with the Gregorian day it was announced on, and the rest of the month is counted from it. If the request fails, the date computed on the Umm al-Qura calendar is shown and marked as such. The Hijri calendar, for the people who keep it, rests on the sighting of the crescent and not on calculation, so the day may differ by one from one country to another; the date here is not a religious ruling.',
    'يُعاد نشره وفق شروط إعادة النشر المعلنة على QuranEnc.com، والنص كما هو دون تغيير | ': 'Republished under the terms of reuse published on QuranEnc.com, with the text exactly as it is, unmodified | ',
    'جُلب في': 'Retrieved',
    'بيان الحقوق كما ينشره الموقع: «جميع الحقوق متاحة للجميع، ويحق لأي زائر أو مطور استخدام أي مادة أو رابط من الموقع»': 'The rights statement as the site publishes it: "all rights are available to everyone, and any visitor or developer may use any material or link from the site"',
    'الخط العثماني حفص من إنتاج مجمع الملك فهد لطباعة المصحف الشريف، المدينة المنورة، ويُوزَّع هنا دون تعديل ودون مقابل، بموجب اتفاقية ترخيص المستخدم النهائي المنشورة بأكملها في هذا القسم.': 'The Uthmanic Hafs face is produced by the King Fahd Complex for the Printing of the Holy Quran, Madinah, and is distributed here unmodified and at no charge under the end-user licence agreement published in full in this section.',
    'نسخة معدّلة من خط Scheherazade New: اختُصر الخط لتقليل حجم التطبيق، ورخصة OFL لا تسمح لنسخة معدّلة بحمل الاسم المحفوظ، فلذلك سُمّي باسم آخر.': 'A modified copy of the Scheherazade New face: the font was trimmed to reduce the app’s size, and the OFL does not let a modified copy carry the reserved name, so it is named something else.',
    'حصن المسلم من أذكار الكتاب والسنة، تأليف د. سعيد بن علي بن وهف القحطاني.': 'Hisn al-Muslim, the adhkar of the Book and the Sunnah, by Dr Sa‘id ibn Ali ibn Wahf al-Qahtani.',
    'النص والتخريج من النسخة المنشورة على موقع دار الإسلام (IslamHouse)، وهي التي يسميها الموقع «الطبعة المعتمدة».': 'The text and the references are from the copy published on the IslamHouse site, which the site calls "the approved edition".',
    'يُعاد استخدامه كما هو دون تغيير في المحتوى، مع الإشارة إلى المؤلف وإلى المصدر، وفق شروط النشر المعلنة على الموقع.': 'It is reused as it is, with no change to the content, with the author and the source named, under the terms of publication the site states.',
    'لا ندّعي ترخيصًا من ناشر الكتاب، ولا ننسب النص إلى غير مؤلفه.': 'We claim no licence from the book’s publisher, and we do not attribute the text to anyone but its author.',
    'تطبيق للقرآن الكريم والتلاوة والتفسير ومواقيت الصلاة والأذكار، يعمل دون اتصال في وظائفه الأساسية، وبياناتك محفوظة على جهازك، ولا يخرج منه شيء إلا البلاغ الذي ترسله بنفسك.': 'An app for the Quran, recitation, tafsir, prayer times and adhkar. It works offline in its core functions, and your data stays on your device, nothing leaves it except a report you send yourself.',
    'لا يُرسل شيء عن قراءتك. التلاوات تُبثّ من MP3Quran عند التشغيل، ويُطلب توقيت الآيات من نفس الخدمة عند الحاجة. الموقع يُستخدم على الجهاز فقط.': 'Nothing about your reading is sent. The recitations are streamed from MP3Quran when they play, and the verse timings are requested from the same service when needed. The location is used on the device only.',
    'ويُطلب التاريخ الهجري مرة واحدة في اليوم من موقع دار الإفتاء المصرية (dar-alifta.org) لقراءة التاريخ المعلن. الطلب لا يحمل أي شيء عنك: لا اسم ولا موقع ولا معرّف جهاز، وإن تعذّر الطلب يعمل التطبيق كما هو بالتاريخ المحسوب.': 'The Hijri date is requested once a day from Dar al-Ifta al-Misriyyah’s site (dar-alifta.org) to read the announced date. The request carries nothing about you: no name, no location, no device identifier; and if it fails the app works as it is on the computed date.',
    'خريطة وقت الآيات مثبّتة، وطولها يطابق طول ملف التلاوة الذي يعمل الآن. التظليل يتبع التلاوة آيةً بآية.': 'The verse timing map is installed, and its length matches the audio file playing now. The highlight follows the recitation verse by verse.',
    'خريطة وقت الآيات مثبّتة، ولم يُتحقَّق منها بعد مقابل طول الملف. يُتحقَّق منها تلقائيًا بعد أن يقرأ المشغّل طول التلاوة.': 'The verse timing map is installed, and it has not yet been checked against the file’s length. It is checked automatically once the player has read the recitation’s length.',
    'خريطة الوقت تغطي أول السورة فقط، فلا تظليل بعد آخر آية فيها. الصوت يعمل إلى نهاية السورة.': 'The timing map covers only the start of the surah, so there is no highlight after its last timed verse. The audio plays to the end of the surah.',
    'خرائط وقت الآيات تأتي مع التطبيق لكل قارئ معروض. شغّل تلاوة ثم عُد إلى هنا لترى حالتها.': 'The verse timing maps ship with the app for every reciter it lists. Play a recitation, then come back here to see its state.',
    'المواقيت محسوبة على طريقة الهيئة المصرية العامة للمساحة لموقع المدينة المختارة.': 'The times are calculated by the Egyptian General Authority of Survey’s method, for the chosen city.',
    'إعادة المحاولة': 'Try again',
    'سيحلّ محتوى نسخة {w} محلّ ما على الجهاز الآن: الختمة والعلامات والملاحظات ونطاقات الحفظ والإعدادات.': 'The contents of the backup from {w} will replace what is on the device now: the khatma, the bookmarks, the notes, the memorisation ranges and the settings.',
    'جهاز غير معروف': 'Unknown device',
    'أندرويد {v} (SDK {s})': 'Android {v} (SDK {s})',
    '(لم يكتب المستخدم وصفًا)': '(the user wrote no description)',
    'الجهاز: {v}': 'Device: {v}',
    'اللغة: {v}': 'Language: {v}',
    'الشاشة: {v}': 'Screen: {v}',
    'المظهر: {v}': 'Appearance: {v}',
    'طريقة الحساب: {v}': 'Calculation method: {v}',
    'المدينة: {v}': 'City: {v}',
    'التطبيق مبني على حزم مفتوحة المصدر، ولكل حزمة ترخيصها. النصوص التالية هي تراخيصها كما تُشحن داخل التطبيق نفسه، بلا تعديل ولا اختصار. اضغط اسم الحزمة لتقرأ ترخيصها.': 'The app is built on open-source packages, and each package has its own licence. The texts below are those licences as they ship inside the app itself, unmodified and unabridged. Tap a package name to read its licence.',
    'الناشر: مركز تفسير للدراسات القرآنية، عن طريق QuranEnc.com.': 'Publisher: Tafsir Center for Quranic Studies, via QuranEnc.com.',
    'المؤلف: الشيخ عبد الرحمن بن ناصر السعدي، عن طريق QuranEnc.com.': 'Author: Sheikh Abd al-Rahman ibn Nasir al-Saadi, via QuranEnc.com.',
    'يفتح المصحف على الآية التي توقفت عندها ويظل التمييز عليها، وتعرض «متابعة القراءة» في الرئيسية الآية ورقم الصفحة.': 'The mushaf opens on the ayah you stopped at, with its highlight kept, and "Continue reading" on the home screen names the ayah and the page.',
    'تعرض بطاقة المصحف في تبويب القرآن الآية التي توقفت عندها بدل أول الصفحة.': 'The mushaf card on the Qur\'an tab shows the ayah you stopped at instead of the first page.',
    'أصبحت خلفية بطاقة الصلاة محصورة داخل حدودها.': 'The prayer card\'s background is now held inside its own edges.',
    'أصبح عنوان تبويب الأذكار كسائر التبويبات، دون إطار حوله.': 'The adhkar tab\'s title now matches the other tabs, with no frame around it.',
    'أصبح سطر التاريخ في الرئيسية أوضح.': 'The date line on the home screen is clearer.',
    'أصبح بيان حقوق النشر في صفحة المصادر على استقامة واحدة.': 'The copyright line on the sources page sits on one straight line.',
    'يمكنك حذف نسخة احتياطية صنعتها، بعد تأكيد واضح أنها تُحذف نهائيًا.': 'You can delete a backup you made, after a clear confirmation that it is gone for good.',
    'تستمر التلاوة في العمل عند الخروج من شاشة القراءة، مع زر إيقاف في الإشعار.': 'The recitation keeps playing when you leave the reading screen, with a stop button in the notification.',
    'أصبح تقليب صفحة المصحف أسرع: الصفحة التي تقرأها تبقى حيّة، واللتان حولها تُعرضان كصورة جاهزة أثناء التقليب.': 'Turning a mushaf page is faster: the page you are reading stays live, and the two around it are shown as a ready image while you turn.',
    'أصبحت شاشة «ابدأ ختمة» على شبكة واحدة واضحة.': 'The "Start a khatma" screen now sits on one clear grid.',
    'حذف النسخة': 'Delete backup',
    'ستُحذف نسخة {w} من الجهاز نهائيًا، ولا يمكن استرجاعها.': 'The backup from {w} will be deleted from this device for good, and cannot be recovered.',
    'حُذفت النسخة.': 'The backup was deleted.',
    'تعذّر حذف النسخة.': 'The backup could not be deleted.',
    'النسخة تحفظ ما لا يمكن استرجاعه بعد حذف التطبيق: الختمة، والعلامات، والملاحظات، ونطاقات الحفظ، والمسبحة، والإعدادات. التلاوة تُبثّ ولا تُحفظ على الجهاز، فليس منها شيء في النسخة. والاسترجاع يعيدها كما كانت في تاريخ النسخة، ويستبدل ما هو على الجهاز الآن.': 'A backup keeps what cannot be recovered after the app is deleted: the khatma, the marks, the notes, the memorisation ranges, the tasbih and the settings. The recitation is streamed and not stored on the device, so none of it is in the backup. Restoring puts them back as they were on the day of the backup, and replaces what is on the device now.',
    'استرجاع': 'Restore',
    'النسخة غير موجودة.': 'That backup does not exist.',
    'لم تكتمل النسخة، فحُذفت.': 'The backup did not finish, so it was deleted.',
    'افتح الورد من أول آية': 'Open the portion from its first ayah',
    'اكتب عددًا بين ١ و٣٦٥٠ يومًا.': 'Enter a number between 1 and 3650 days.',
    'الجزء {j} — من {s} {a} إلى {e} {b}': 'Juz {j} — from {s} {a} to {e} {b}',
    'الجزء {j} — من {s} {a} إلى {b}': 'Juz {j} — from {s} {a} to {b}',
    'الجزء {j} — {words}': 'Juz {j} — {words}',
    'سورة {s}، الآية {n}': 'Surah {s}, ayah {n}',
    'سورة {s}، من الآية {a} إلى {b}': 'Surah {s}, from ayah {a} to {b}',
    'سورة {s} كاملة': 'Surah {s}, complete',
    'سورة {s}، ثم {rest}': 'Surah {s}, then {rest}',
    'من {s1} {a} إلى {s2} {b}': 'From {s1} {a} to {s2} {b}',
    'عدد الأيام': 'Number of days',
    'كل يوم: {n} أجزاء': '{n} juz a day',
    'كل يوم: ثلث جزء': 'A third of a juz a day',
    'كل يوم: جزء كل {n} أيام': 'One juz every {n} days',
    'كل يوم: جزء واحد': 'One juz a day',
    'كل يوم: نصف جزء': 'Half a juz a day',
    'من صفحة {a} إلى {b}': 'From page {a} to {b}',
    'يوم': 'day',
    'المواقيت محسوبة على طريقة {m} لموقع المدينة المختارة.': 'Times are calculated by the {m} method for the chosen city.',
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
