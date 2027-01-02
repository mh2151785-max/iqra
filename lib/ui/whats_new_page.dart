// What's new: the release notes, in the app's own chrome.
//
// The frame has this row at the top of «عن التطبيق», so the screen has to open
// something true. The notes live here in the code, newest first, and the top
// entry is the build this copy ships as. Nothing is fetched: an update list
// from a network call is a list that can be empty or wrong at the moment the
// person opens it.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/version.dart';
import '../core/strings.dart';
import 'widgets.dart';

/// One release: the version it shipped in and what changed in it.
class ReleaseNote {
  const ReleaseNote(this.version, this.lines);

  /// The version this entry belongs to, as the package spells it.
  ///
  /// The key is the fix for a real defect. This list used to carry no versions
  /// at all while the page printed the *installed* version above it, so every
  /// release re-labelled the same old lines as new: on 1.3.38 the page told him
  /// the mushaf turned pages faster, which was a feature reverted in 1.3.34. The
  /// page now shows the entry whose version is the one the package reports, and
  /// nothing else.
  final String version;

  /// What changed in that release, newest first inside the release.
  final List<String> lines;
}

class WhatsNewPage extends StatefulWidget {
  const WhatsNewPage({super.key});

  /// Every release the app carries notes for, newest first.
  ///
  /// One entry per release, keyed by its own number. The newest entry must be
  /// the version in pubspec.yaml - test/whats_new_test.dart reads the file and
  /// fails the build if it is not, so a release cannot ship without saying what
  /// changed in it, and an old list cannot be re-labelled as new.
  static const List<ReleaseNote> notes = <ReleaseNote>[
    ReleaseNote('1.3.51', <String>[
      'درس الحفظ صار معلمًا: تقول الآية من حفظك على لوحة المفاتيح بعد أن تسمعها وتقرأها، وتأتيك أول كلمتين هدية، والتلاوة الحقيقية تعمل داخل الدرس. ثم نتيجتك بعدد الكلمات الصحيحة، وبالمساعدة، وبالخطأ، ثم إعادة لما أخطأت فيه وحده.',
      'والختمة تقول ما عليك اليوم بالاسم: من أول صفحة لم تقرأها إلى نصيب اليوم، لا الجزء. الخطط الأربع - ٣٠ و٦٠ و٩٠ و١٨٠ يومًا - صارت تعطي أربعة أوراد مختلفة، والجزء سطر تحت الورد لا فوقه، وسجل كل يوم يقول عدده ومداه.',
      'وسطر الصلاة لا يقول «انتهى» قبل أن ينتهي وقتها: ينتهي بانتهاء الوقت، لا بعد ساعة من الأذان. وسطر الحفظ في المساعدة يقول مواعيد المراجعة الحقيقية (١ ثم ٣ ثم ٧ ثم ١٤ ثم ٣٠)، والمساعدة تدل على مكان العلامات الصحيح، وصفحة الخصوصية تذكر سؤال التحديث.',
      'والبسملة فوق سورة التين وسورة القدر تُرسم كما في بقية السور، والواجهة الإنجليزية أُكملت: عناوين الصفحات وأزرار الحوارات والنسخ الاحتياطي والملاحظات صارت إنجليزية فعلًا.',
    ]),
    ReleaseNote('1.3.50', <String>[
      'سهم الرجوع في الدرس يشير إلى جهة القراءة: يمينًا في العربية ويسارًا في الإنجليزية، كان في الإنجليزية يشير إلى الأمام.',
      'وسطر مدى الآيات في نطاق الحفظ يقول ما هو: «أرقام الآيات في هذه السورة من ١ إلى ٧» بدل أن يكرر ما في الحقلين.',
    ]),
    ReleaseNote('1.3.49', <String>[
      'شاشة الحفظ صارت تقول أين أنت: كل نطاق في القائمة يحمل تحته الآية التي وصلت إليها، وموعد عودته، وما جاءت به آخر مرة - بلا أن تفتحه. وسهم على البطاقة يقول إنها تُفتح.',
      'و«المستحق اليوم» إن لم يكن شيء مستحقًا صار سطرًا لا بطاقة، وشرح الحفظ صار رابطًا يُفتح عند الطلب بدل أن يجلس فوق عملك، واسم السورة واحد في القائمة وفي الاختيار (بلا حركات)، وعدد آيات السورة صار مدى الحقلين وخطأهما بدل سطر منفصل، وأي إدخال يُراجع أثناء الكتابة، وحالة المفتاح مشروحة في الحالين.',
      'وفي الدرس: سطر يقول إنه ست خطوات، وزر تلميح واحد يعدّ ما أعطاه، وتعليم الأخطاء صار اختياريًا والنتيجة تقول إنها من تعليمك أنت، وطريق إلى القائمة بلا تسجيل، وإعادة تقول ما تريده وتصحّح نفسها وتتيح محاولة أخرى قبل أن تسجّل.',
    ]),
    ReleaseNote('1.3.48', <String>[
      'الواجهة الإنجليزية صارت إنجليزية فعلًا. كان التطبيق يبدّل الكلمات ويترك لغة النظام كما هي على الهاتف، فكان الحقل الرقمي يعيد كتابة ما تكتبه بالأرقام العربية، وكانت شاشة الحفظ تقول «قيد الحفظ» و«محفوظ» بالعربية. صار للتطبيق لغة خاصة به تُعلن للنظام، والأرقام والقوائم والاختيارات كلها تتبعها.',
      'وأسماء السور في قائمة اختيار السورة وفي سطر الملخّص صارت Al-Baqarah في الواجهة الإنجليزية، والأرقام التي تكتبها في الحقول تبقى كما كتبتها: 8 تبقى 8، وفي العربية تبقى ٨.',
      'واختبار جديد يمشي على كل شاشة بالإنجليزية وينظر إلى ما رُسم عليها، ويفشل على أي حرف عربي أو رقم عربي في الواجهة - إلا نص القرآن والذكر. فما حدث في شاشة الحفظ لا يمرّ في شاشة لم ننظر إليها.',
    ]),
    ReleaseNote('1.3.47', <String>[
      'عند أول تشغيل يسألك التطبيق بأي لغة تقرأ، قبل الشرح: العربية أو الإنجليزية. ومن اختار الإنجليزية لا يقرأ صفحات عربية ليجد المفتاح، وزر المتابعة يجيبه باللغة التي اختارها قبل أن يضغطه.',
      'والشرح والمساعدة والنسخ الاحتياطي صارت تتكلم اللغة المختارة، وكل رقم في كل شاشة يتبعها، وأسماء السور تُكتب Al-Baqarah في الواجهة الإنجليزية. والمصحف ونصه يبقيان عربيًا في اللغتين، وكذلك كل مدينة وكل دولة في القائمة لها اسمها بالإنجليزية.',
      'أسماء الشهور الهجرية في صفحة التقويم تتبع لغة التطبيق: كانت الصفحة تعرض «رجب» داخل واجهة إنجليزية، وصارت تقول Rajab كما تقولها بطاقة الرئيسية، من جدول واحد بلغتين.',
      'ودرس الحفظ صار معلمًا: عمل اليوم في ثلاث مسارات، ثم حلقة تسمع فيها الآية كلمة كلمة وتعيدها ثلاث مرات بسرعة ٠٫٧٥، ثم تقولها من حفظك ويأتيك التلميح كلمة ثم كلمتين ثم الآية، ثم اختبار بأول الكلام والباقي من حفظك، ثم نتيجتك وفيها ما أخطأت فيه ولكل كلمة «ليست غلطة»، ثم تعيد ما أخطأت فيه وحده. والمراجعة تجيء غدًا ثم بعد ٣ و٧ و١٤ و٣٠ يومًا.',
    ]),
    ReleaseNote('1.3.46', <String>[
      'أسماء الشهور الهجرية صارت تتبع لغة التطبيق في صفحة التقويم: كانت الصفحة تعرض الاسم العربي وحده فيقول «رجب» داخل واجهة إنجليزية، وصارت تقول Rajab كما تقولها بطاقة الرئيسية.',
      'والاسم يأتي من جدول واحد بلغتين، فلا يقول التقويم اسمًا وتقول البطاقة اسمًا آخر، ويُختبر الاثنا عشر شهرًا في اللغتين.',
    ]),
    ReleaseNote('1.3.45', <String>[
      'أذكار الصباح والمساء صارتا بطاقتين: «أذكار الصباح» و«أذكار المساء»، ولكل واحدة عدّها من الذكر. والذكر المشترك بينهما يظهر فيهما لأنه مشترك في الكتاب، والذي لا وقت له فيهما. والنصوص نفسها لم يتغير فيها حرف.',
      'وفي صفحة المصادر والتراخيص: «وقف لله تعالى» كما يشترطه الكتاب على غلافه، وسنة النشر، والردمك، ورابط صفحة الكتاب على دار الإسلام.',
      'ونص ترخيص المصحف من تنزيل صار يظهر كاملًا كما هو، لا ملخّصًا ولا مترجمًا.',
    ]),
    ReleaseNote('1.3.44', <String>[
      'التقويم الهجري صار تقويم مصر. التطبيق كان يحسب الشهر بجدول أم القرى، وهو يخالف ما أُعلن في مصر: يوم ١٢ سبتمبر ٢٠٢٦ كان في مصر ٣٠ ربيع الأول، وكان التطبيق يقول ١ ربيع الآخر. صار الجدول المصري مضمَّنًا في التطبيق، والرئيسية والتقويم والمناسبات كلها تقرأ منه.',
      'خطأ في العدّ: عدد الأيام الباقية كان ينقص يومًا كاملًا في يوم تغيير التوقيت الصيفي، لأن الفرق كان يُحسب بالساعات ثم يُقطع. صار يُحسب بالأيام.',
      'وخطأ ثانٍ في التقويم: الشهر الذي أُعلن ثلاثين يومًا كان يقفز يومًا عند آخره، فيغيب يوم من الشهر. صار يعدّ الثلاثين كما أُعلنت.',
      'شاشة التقويم صارت صفحة كاملة: الشهر كله، وأعياد مصر ومناسباتها معلَّمة عليه، والقمر، والمدى الميلادي للمدة، وسهم واحد للرجوع.',
      'تاريخ الرئيسية صار كبسولة زجاجية بحرفه العريض نفسه: تقرأه بلمحة، وإن لمسته فتح التقويم. لم يصغر حرف واحد ولم يتحرك شيء عن مكانه.',
    ]),
    ReleaseNote('1.3.43', <String>[
      'شاشة القبلة: أزلنا زر «إعادة المعايرة» وسطر «حرّك الهاتف على شكل رقم ٨». لم يبقَ في الشاشة أي طلب منك أن تعاير البوصلة.',
      'اهتزاز القبلة صار أبسط: لا شيء وأنت بعيد، ثم تنبيه خفيف حين تقترب، ثم نبضة واحدة واضحة على الاتجاه تتكرر بهدوء إن بقيت عليه.',
      'أي إشارة إلى شكل الرقم ٨ صارت بالرقم اللاتيني 8، لأن ٨ العربية تُقرأ V ولا تُشبه الثمانية.',
      'وفي القبلة خطأ كان يستحق التنبيه: السهم كان يشير إلى جهة والرقم المكتوب يقول جهة أخرى. الرقم كان صحيحًا والسهم هو الذي أخطأ، وقد صُحّح. الآن السهم والرقم يقولان الشيء نفسه، وإن كان الفارق ٩٠° سترى السهم ربع دورة بعيدًا، وإن كنت على القبلة تراه تحته تمامًا.',
      'بطاقة الأذكار في الرئيسية صار شعارها المسبحة، نفس شعار التبويب الذي تفتحه، بدل علامتي التنصيص.',
    ]),
    ReleaseNote('1.3.42', <String>[
      'القبلة صارت تُهديك بالاهتزاز: كلما اقتربت من الاتجاه تسرّع الاهتزاز، وعلى الاتجاه نفسه يصير نبضة طويلة هادئة. من لا يستطيع النظر إلى الشاشة يقدر يجد القبلة باللمس وحده.',
      'اهتزاز القبلة لم يعد له مفتاح: هو الطريقة، لا خيار.',
      'المسبحة تحتفظ باختياريها: اهتزاز أو صامت. وإن اخترت اهتزاز والجهاز لا يهتز أو النظام كاتم الصوت، السطر يقول لك أي الحالتين هي بدل أن يسكت.',
      'تسمية الزر صارت «اهتزاز» بدل «هزاز» في كل التطبيق: صف الصلاة، والإعدادات، والمساعدة.',
    ]),
    ReleaseNote('1.3.41', <String>[
      'الأذكار: أضفنا أربع بطاقات جديدة — الهم والحزن، والسفر، والطعام والشراب، والمنزل والمسجد — صارت كلها تُفتح من الشاشة مباشرة.',
      'بطاقة النوم صارت «النوم والاستيقاظ» وتضم أذكار الاستيقاظ.',
      'هذا الإصدار يغيّر البطاقات لا النصوص: النصوص نفسها كانت موجودة، ولم يُضَف ذكر واحد ولم يُحذف.',
      'لأن الذكر الواحد يظهر في أكثر من بطاقة، صارت أعداد البطاقات تتقاطع ولا تجمع إلى ٢٧١.',
    ]),
    ReleaseNote('1.3.40', <String>[
      'البوصلة: كانت تعرض سطر «الاتجاه غير موثوق» في غرفة عادية، فصار السطر للحالة السيئة وحدها. أما «متوسطة» فهي حالة عادية ولا تُقال.',
      'البوصلة: لم تعد تطلب منك معايرة. الاتجاه يتحسّن من نفسه، وإن كان ضعيفًا تقول الشاشة ذلك بهدوء.',
      'الاهتزاز: صار يعمل فعلًا على المسبحة والذكر والقبلة، وإن كان الجهاز لا يهتز يعرض السبب بدل أن يسكت.',
      'الفاصل بين اسم السورة والآية صار خطًا واضحًا بدل النقطة الصغيرة.',
      'في المصحف: رقم الصفحة صار فوق في البانر جمب اسم السورة.',
      'بطاقة «متابعة القراءة» في الرئيسية كانت تبقى على مكانك القديم بعد القراءة؛ صارت تُحدَّث عند الرجوع من المصحف.',
      'عنوان «لكل الصلوات» في شاشة الصلاة صار سطرًا مستقلًا فوق الأزرار، والمسافة تحته أوسع.',
    ]),
    ReleaseNote('1.3.39', <String>[
      'أوقات الصلاة كانت تُحسب للقاهرة افتراضيًا إذا لم يكن موقعك محفوظًا. صارت تُحسب من موقعك، والقبلة كذلك.',
      'القبلة تسأل عن موقعك عند فتحها، فإن رفضتَ تقول الشاشة لأي مكان تُحسب بدل أن تعرض رقمًا صامتًا.',
      'نافذة «نطاق حفظ جديد» أوسع: كل حقل في سطره، والملخّص وحده في سطر، والزرّان أسفلها.',
      'شاشة «ما الجديد» تعرض ما تغيّر في هذا الإصدار وحده، لا ما تغيّر في إصدارات سابقة.',
    ]),
  ];

  /// The entry for one version, or null when this build carries none.
  static ReleaseNote? entryFor(String version) {
    for (final ReleaseNote n in notes) {
      if (n.version == version) return n;
    }
    return null;
  }

  @override
  State<WhatsNewPage> createState() => _WhatsNewPageState();
}

class _WhatsNewPageState extends State<WhatsNewPage> {
  /// The version the app actually ships as, read from the platform. Empty
  /// until it arrives; the page prints no number rather than a wrong one.
  String _version = AppVersion.name;

  @override
  void initState() {
    super.initState();
    if (_version.isEmpty) {
      AppVersion.ensure().then((_) {
        if (mounted) setState(() => _version = AppVersion.name);
      });
    }
  }

  /// The release this build is, and nothing else.
  ///
  /// While the platform has not answered yet the newest entry is shown, because
  /// by the guard above the newest entry *is* this build. Once the number is
  /// known it must match: a build with no entry of its own says so rather than
  /// borrowing an older release's news.
  ReleaseNote? get _entry => _version.isEmpty
      ? WhatsNewPage.notes.first
      : WhatsNewPage.entryFor(_version);

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final ReleaseNote? entry = _entry;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('ما الجديد في هذا الإصدار'))),
      body: ListView(
        padding: const EdgeInsets.all(IqraSpace.s5),
        children: <Widget>[
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_version.isNotEmpty) Text(_version, style: t.labelLarge),
                const SizedBox(height: IqraSpace.s2),
                if (entry == null)
                  Text(
                    Tr.t('لا توجد ملاحظات لهذا الإصدار.'),
                    style: t.bodyMedium,
                  )
                else
                  for (final String line in entry.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('• ', style: t.bodyMedium),
                          Expanded(
                            child: Text(Tr.t(line), style: t.bodyMedium),
                          ),
                        ],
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
