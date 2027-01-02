// Help and FAQ. Every answer here describes what this build actually does; if
// a claim in here stops being true, the page is wrong, not the app.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/geomagnetic.dart';
import '../core/links.dart';
import '../core/settings.dart';
import '../core/version.dart';
import '../data/report.dart';
import 'widgets.dart';
import '../core/strings.dart';

class _Q {
  const _Q(this.q, this.a);
  final String q;
  final String a;
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  /// How many questions the page answers. The list builds lazily, so a harness
  /// that counts the cards on screen sees only the ones above the fold.
  static int get questionCount => _items.length;

  static final List<_Q> _items = <_Q>[
    _Q(
      'هل يعمل التطبيق دون اتصال؟ وما الاستثناء؟',
      'يعمل دون اتصال في كل شيء إلا التلاوة الصوتية: النص والتفسير والأذكار والمواقيت والقبلة والعلامات والملاحظات والختمة والحفظ كلها على الجهاز. التلاوة تُبثّ من الشبكة، فتحتاج اتصالًا.',
    ),
    _Q(
      'كيف أحفظ التلاوة لأسمعها دون اتصال؟',
      'لا يمكن اليوم: التلاوات تُبثّ ولا تُحفظ على الجهاز، ولهذا لا تدخل في النسخة الاحتياطية. الذي يعمل دون اتصال هو النص والتفسير وتوقيت الآيات.',
    ),
    _Q(
      'من أين يأتي النص والتفسير والتلاوات؟',
      'نص المصحف من مشروع تنزيل كما هو دون تعديل، والتفسير من QuranEnc بالنص المنشور عليه، والتلاوات من MP3Quran تُبثّ ولا تُضمَّن. صفحة المصادر والتراخيص في التطبيق تفصّل كل مصدر وترخيصه.',
    ),
    _Q(
      'كيف أبحث في القرآن أو أصل إلى سورة؟',
      'من أعلى صفحة المصحف: أيقونة البحث تبحث في نص القرآن كله وتنقلك إلى الآية، وأيقونة القائمة تفتح فهرس السور والأجزاء والأحزاب. الضغط على أي منها ينقلك إلى صفحته مباشرة.',
    ),
    _Q(
      'كيف أشارك آية؟',
      'من لوحة الآية: اضغط مطوّلًا على الآية ثم «مشاركة». يخرج منها نص الآية واسم السورة ورقم الآية، ومعها سطر التطبيق ورابط صفحته، ثم يختار نظام الجهاز إلى أين تُرسل. وإن تعذّرت المشاركة يُنسخ النص إلى الحافظة.',
    ),
    _Q(
      'على أي شيء أضع علامة؟ وكيف أكتب ملاحظة؟',
      'العلامة من أيقونة العلامة في شريط الصفحة، فتُحفظ الصفحة التي تقرأها وتجدها في تبويب القرآن، في صف العلامات والملاحظات. والملاحظة تُكتب على آية بعينها: اضغط مطوّلًا على الآية، ثم «ملاحظة»، وتُحفظ مع الآية وتظهر في الملاحظات.',
    ),
    _Q(
      'كيف أغيّر القارئ أو السورة أثناء الاستماع؟',
      'من المشغّل: قائمة القرّاء تغيّر القارئ، واختيار سورة يبدأ من أولها. واختيار سورة ينقلك إلى صفحتها الأولى ويبدأ من آيتها الأولى، ثم يتبع القارئ الصفحة آية بآية.',
    ),
    _Q(
      'لماذا لا يتحرك التظليل مع بعض السور؟',
      'كل قارئ في التطبيق يأتي معه توقيت آياته. وإن تعذّر تحميل توقيت سورة بعينها، تعمل التلاوة ويقول المشغّل إن التظليل غير متاح لهذه السورة، ولا يحرّك التظليل بتقدير.',
    ),
    _Q(
      'كيف أغيّر طريقة الحساب أو الموقع؟',
      'من إعدادات المواقيت: تختار مدينة أو تستخدم موقع الجهاز، وتختار طريقة الحساب من القائمة، ويمكنك تثبيت منطقة زمنية تُعرض بها المواقيت إن كنت تتابع مدينة من بلد آخر.',
    ),
    _Q(
      'لماذا تختلف المواقيت دقيقة أو دقيقتين عن المسجد؟',
      'المواقيت تُحسب فلكيًا من موقعك وطريقة الحساب المختارة، ولا تُؤخذ من مسجد بعينه. والاختلاف دقيقة أو دقيقتين أمر متوقع: المساجد تختلف في الطريقة، وبعضها يتبع رؤية الهلال أو إعلانًا محليًا. والذي يمكنك تغييره من إعدادات المواقيت ثلاثة، لا أكثر: المدينة أو موقع الجهاز، وطريقة الحساب، والمنطقة الزمنية. ولا يوجد تعديل يدوي بالدقائق لكل صلاة، لا في تلك الشاشة ولا في غيرها، فالتطبيق لا يدّعي مطابقة مسجد بعينه.',
    ),
    _Q(
      'لماذا يتحرك سهم القبلة؟',
      'السهم يشير إلى القبلة من الشمال الحقيقي، ويُصحَّح بانحراف الشمال المغناطيسي لموقعك وتاريخه، ولهذا يتحرك قليلًا كلما تحركت أو تغيّر التاريخ. وإن لم يستطع الجهاز إعطاء الانحراف، يقول السهم إنه على الشمال المغناطيسي ولا يدّعي غيره.',
    ),
    _Q(
      'كيف أضبط نمط التنبيه لكل صلاة؟',
      'لكل صلاة ثلاثة أنماط في صفها على صفحة الصلاة: أذان، واهتزاز، وصامت. يُحفظ النمط لكل صلاة على حدة، ويُضبط معه تنبيه الوقت، فلكل صلاة ما يناسبها.',
    ),
    _Q(
      'لماذا لا يُشغَّل الأذان عند دخول الوقت؟',
      'غالبًا لأن الإشعارات غير مسموح بها للتطبيق، أو لأن نمط الصلاة مضبوط على «صامت» أو «اهتزاز». بطاقة التنبيهات في صفحة الصلاة تقول أي الحالتين هي، وزرها يفتح الصفحة التي يُسمح منها بالإشعارات.',
    ),
    _Q(
      'لماذا يصل التنبيه متأخرًا أو لا يصل؟',
      'بعض الأنظمة تقيّد التطبيقات في الخلفية فتؤخّر الإشعار أو تمنعه، وهذا خارج ما يتحكم فيه التطبيق. صفحة الصلاة تعرض حالة الاستثناء من تحسين البطارية وحالة القيد في الخلفية كما هي على جهازك، وتفتح الشاشة التي يُضبط منها ذلك؛ وبعد ضبطها اضغط «أعِد الجدولة» ليُعاد ضبط التنبيهات.',
    ),
    _Q(
      'لماذا قد يختلف التاريخ الهجري يومًا؟',
      'التاريخ المعروض يأتي من إعلان دار الإفتاء المصرية: يُطلب مرة واحدة في اليوم ويُحفظ مع اليوم الميلادي الذي ورد فيه، ثم يُعدّ منه بقية الشهر. وإن تعذّر الطلب عُرض التاريخ المحسوب على تقويم أم القرى مع بيان أنه محسوب. ولهذا قد يختلف يومًا عن تقويم آخر أو عن بلد آخر، وكذلك عند دخول رمضان والعيدين.',
    ),
    _Q(
      'كيف تعمل خطة الختمة؟ وماذا لو تأخرت؟',
      'تختار من صفحة إلى صفحة، ثم بعدد الأيام أو بتاريخ انتهاء، فيوزّع التطبيق الصفحات على الأيام. الصفحة التي تقلبها تُحسب لك تلقائيًا، وإن تأخرت يقول كم صفحة أنت متأخر عن الخطة.',
    ),
    _Q(
      'كيف أتابع الحفظ والمراجعة؟',
      'تختار سورة ونطاق آيات، فيضع التطبيق موعد مراجعة لكل نطاق ويعرض ما استحقّ منها. تضغط «راجعته» بعد المراجعة، ويُحدَّد لك الموعد التالي.',
    ),
    _Q(
      'كيف أنشئ نسخة احتياطية وأنقلها إلى هاتف جديد؟',
      'النسخ الاحتياطي والاستعادة: «إنشاء نسخة الآن» يجمع الختمة والعلامات والملاحظات ونطاقات الحفظ والمسبحة والإعدادات في ملف، ثم تشاركه إلى مكان تحفظه فيه. وعلى الهاتف الجديد تفتح الاستعادة وتختار الملف، فيحلّ ما فيه محلّ ما على الجهاز.',
    ),
    _Q(
      'ماذا يحدث إذا حذفت التطبيق؟',
      'حذفه يمحو ما على الجهاز: العلامات والملاحظات والختمة ونطاقات الحفظ والمسبحة والإعدادات. أنشئ نسخة احتياطية قبل الحذف واستعدها بعد التثبيت من جديد، فهي الطريقة الوحيدة لاسترجاعها.',
    ),
    _Q(
      'هل يحتاج التطبيق حسابًا؟ وما الذي يخرج من الجهاز؟',
      'لا حساب ولا تسجيل. وما يخرج من الجهاز خمسة أشياء فقط: التلاوة تُبثّ من MP3Quran، وتوقيت الآيات يُطلب من الخدمة نفسها، والتاريخ الهجري يُطلب من موقع دار الإفتاء مرة في اليوم، والتطبيق يسأل GitHub كل ربع ساعة هل صدر إصدار أحدث ولا يرسل مع السؤال شيئًا عنك، والبلاغ لا يُرسل إلا حين تضغط إرسال. لا يُرسل شيء عن قراءتك، ولا معرّف جهاز.',
    ),
    _Q(
      'كيف أبلّغ عن مشكلة؟ وماذا يحمل البلاغ؟',
      'من هذه الصفحة: تكتب ما حدث وتضغط «إرسال»، فيُرسل البلاغ مرة واحدة إلى عنوان واحد. ويحمل مع كلامك الإصدار والجهاز وطريقة الحساب والمدينة وحجم الشاشة والمظهر. لا يُرسل شيء قبل أن تضغط إرسال، وإن تعذّر الإرسال يُنسخ النص إلى الحافظة كي لا يضيع.',
    ),
  ];

  /// The report: what the user saw, plus what the app can measure about the
  /// device it happened on, handed to their mail client. No server, no share
  /// sheet, and no silent failure.
  Future<void> _report(BuildContext context) async {
    final Settings s = Settings.instance;
    final TextEditingController typed = TextEditingController();
    final String? written = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(Tr.t('الإبلاغ عن مشكلة')),
        content: TextField(
          controller: typed,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: 'ما الذي حدث؟ وماذا كنت تفعل قبله؟',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(Tr.t('إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(typed.text),
            child: Text(Tr.t('إرسال')),
          ),
        ],
      ),
    );
    typed.dispose();
    if (written == null || !context.mounted) return;

    final MediaQueryData mq = MediaQuery.of(context);
    final DeviceInfo device = await readDeviceInfo();
    await AppVersion.ensure();
    final String body = composeReport(
      userText: written,
      device: device,
      appVersion: AppVersion.name,
      appBuild: AppVersion.code,
      locale: Localizations.localeOf(context).toString(),
      screen:
          '${mq.size.width.round()}×${mq.size.height.round()} @${mq.devicePixelRatio.toStringAsFixed(1)}',
      theme: Theme.of(context).brightness == Brightness.dark ? 'داكن' : 'فاتح',
      method: kMethods[s.method] ?? s.method,
      city: s.cityName,
      compass: lastCompassAccuracy < 0
          ? null
          : <String>[
              Tr.t('غير موثوقة'),
              Tr.t('منخفضة'),
              Tr.t('متوسطة'),
              Tr.t('عالية'),
            ][lastCompassAccuracy.clamp(0, 3)],
    );
    final String subject =
        Tr.t('بلاغ عن مشكلة، iqra {n} ({c})', <String, String>{
        'n': AppVersion.name,
        'c': AppVersion.code,
      });
    final ReportOutcome outcome = await sendReport(
      subject: subject,
      body: body,
    );
    if (!context.mounted) return;

    switch (outcome) {
      case ReportOutcome.sent:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Tr.t('وصل البلاغ. شكرًا لك.'))));
      case ReportOutcome.notConfigured:
        // The endpoint is not set up yet, so the report leaves by the one route
        // that needs no server: the reader's own mail app, addressed, written
        // and signed. He asked for a real email on 25 December - a copy to the
        // clipboard is not one, and a snackbar saying "not configured" tells
        // him to do the work himself.
        await _openReportMail(context, subject, body);
        if (!context.mounted) return;
      case ReportOutcome.rejected:
        await Clipboard.setData(ClipboardData(text: body));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(Tr.t('رفض الخادم البلاغ. نُسخ النص إلى الحافظة.')),
          ),
        );
      case ReportOutcome.failed:
        await Clipboard.setData(ClipboardData(text: body));
        await _openReportMail(context, subject, body);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              Tr.t('تعذّر إرسال البلاغ. نُسخ النص إلى الحافظة، ويمكنك إرساله إلى {e}.',
                  <String, String>{'e': kReportEmail}),
            ),
          ),
        );
    }
  }

  /// Opens the reader's mail app with the report already written, addressed
  /// to the owner's address. Returns whether a mail app took it.
  Future<bool> _openReportMail(
      BuildContext context, String subject, String body) async {
    final String url = 'mailto:$kReportEmail'
        '?subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}';
    final bool opened = await openLink(url);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Tr.t(
              'تعذّر فتح البريد. النص منسوخ، وأرسله إلى {e}.',
              <String, String>{'e': kReportEmail})),
        ),
      );
    }
    return opened;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      // Same rule as the reader and the counter: a field written in a dialog
      // over this screen must not resize the screen behind it. The dialog
      // carries its own inset.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(Tr.t('المساعدة والأسئلة الشائعة'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
        children: <Widget>[
          const SizedBox(height: IqraSpace.s3),
          // One lavender card per question, the answer behind a tap - the same
          // shape as the guide, as the owner asked: «نفس المعالجة بالكروت +
          // الضغط للشرح تنطبق على صفحة المساعدة وصفحة الأسئلة الشائعة».
          // The list holds the Arabic keys and the card asks for the language:
          // this page was the one screen where choosing English changed
          // nothing at all.
          for (final _Q item in _items)
            HelpCard(
              title: Tr.t(item.q),
              preview: Tr.t(item.a),
              body: <String>[Tr.t(item.a)],
            ),
          const SizedBox(height: IqraSpace.s5),
          FilledButton.icon(
            onPressed: () => _report(context),
            icon: const Icon(Icons.bug_report_outlined, size: 18),
            label: Text(Tr.t('الإبلاغ عن مشكلة')),
          ),
          const SizedBox(height: IqraSpace.s5),
          Text(
            Tr.t('هذه الصفحة تصف ما يفعله التطبيق فعلًا. إن وجدت جملة هنا لا تطابق ما تراه، فالمشكلة في الجملة، وأبلغ عنها.'),
            style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
          ),
          const SizedBox(height: IqraSpace.s7),
        ],
      ),
    );
  }
}
