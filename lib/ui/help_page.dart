// Help and FAQ. Every answer here describes what this build actually does; if
// a claim in here stops being true, the page is wrong, not the app.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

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

  static final List<_Q> _items = <_Q>[
    _Q(
      'هل يعمل التطبيق دون اتصال؟',
      'نعم لما هو محفوظ على الجهاز: نص المصحف وتفسيره والأذكار ومواقيت الصلاة والقبلة '
          'والعلامات والملاحظات والختمة والحفظ. التلاوة الصوتية تُبثّ من الشبكة ولا تُحفظ على '
          'الجهاز، فتحتاج اتصالًا.',
    ),
    _Q(
      'من أين يأتي نص القرآن؟',
      'من قاعدة بيانات مدمجة في التطبيق، تُقرأ منها السورة والآية برقمهما. النص لا يُعاد '
          'كتابته ولا يُعدَّل ليلائم التنسيق، والبسملة تُؤخذ من نص الآية نفسها لا من قاعدة عامة.',
    ),
    _Q(
      'لماذا لا يُظلَّل النص مع بعض القرّاء؟',
      'التظليل يحتاج بيانات توقيت لكل آية. حين لا تتوفر لراوٍ معيّن يعمل المشغّل ويُعلن أن '
          'التظليل غير متاح، ولا يحرّك التظليل بتقدير.',
    ),
    _Q(
      'لماذا تختلف المواقيت دقيقة أو دقيقتين عن المسجد؟',
      'المواقيت تُحسب فلكيًا من موقعك وطريقة الحساب المختارة، ولا تُؤخذ من مسجد بعينه. '
          'والاختلاف دقيقة أو دقيقتين أمر متوقع: المساجد تختلف في الطريقة، وبعضها يتبع رؤية '
          'الهلال أو إعلانًا محليًا. والذي يمكنك تغييره ثلاثة: الموقع (مدينة تختارها أو موقع '
          'جهازك)، وطريقة الحساب، والمنطقة الزمنية التي تُعرض بها المواقيت. ولا يوجد تعديل يدوي '
          'بالدقائق لكل صلاة، فالتطبيق لا يدّعي مطابقة مسجد بعينه.',
    ),
    _Q(
      'لماذا قد يختلف التاريخ الهجري يومًا؟',
      'التاريخ المعروض يأتي من إعلان دار الإفتاء المصرية: يُطلب مرة واحدة في اليوم ويُحفظ مع '
          'اليوم الميلادي الذي ورد فيه، ثم يُعدّ منه بقية الشهر. وإن تعذّر الطلب عُرض التاريخ '
          'المحسوب على تقويم أم القرى مع بيان أنه محسوب. ولهذا قد يختلف يومًا عن تقويم آخر أو '
          'عن بلد آخر، وكذلك عند دخول رمضان والعيدين.',
    ),
    _Q(
      'كيف تُحسب القبلة؟',
      'الاتجاه المعروض هو اتجاه القبلة من الشمال الحقيقي، ويُصحَّح سهم البوصلة بانحراف الشمال '
          'المغناطيسي لموقعك وتاريخه. وإن لم يستطع الجهاز إعطاء الانحراف، يقول السهم إنه على '
          'الشمال المغناطيسي ولا يدّعي غير ذلك.',
    ),
    _Q(
      'هل تُرسل بياناتي إلى أحد؟',
      'لا يوجد حساب ولا خادم لبياناتك: العلامات والملاحظات والختمة والحفظ والإعدادات محفوظة '
          'على جهازك وحده. والذي يخرج من الجهاز محدود ومعروف: التلاوة تُبثّ من MP3Quran، وتوقيت '
          'الآيات يُطلب من الخدمة نفسها، والتاريخ الهجري يُطلب من موقع دار الإفتاء مرة في اليوم، '
          'والبلاغ لا يُرسل إلا حين تضغط إرسال. لا يُرسل شيء عن قراءتك، ولا معرّف جهاز.',
    ),
    _Q(
      'كيف أنقل بياناتي أو أستعيدها؟',
      'من المزيد ← البيانات ← النسخ الاحتياطي والاستعادة. النسخة تحفظ الختمة والعلامات '
          'والملاحظات ونطاقات الحفظ والمسبحة والإعدادات.',
    ),
    _Q(
      'كيف أبلّغ عن مشكلة؟',
      'اضغط الزر أدناه واكتب ما حدث ثم أرسل: يُرسل البلاغ مرة واحدة إلى عنوان واحد، وفيه '
          'الإصدار والجهاز وطريقة الحساب والمدينة مع كلامك. لا يُرسل شيء قبل أن تضغط إرسال، '
          'وإن تعذّر الإرسال يُنسخ النص كي لا يضيع.',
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
        title: const Text('الإبلاغ عن مشكلة'),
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
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(typed.text),
            child: const Text('إرسال'),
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
    );
    final ReportOutcome outcome = await sendReport(
      subject: 'بلاغ عن مشكلة — اقرأ ${AppVersion.name} (${AppVersion.code})',
      body: body,
    );
    if (!context.mounted) return;

    switch (outcome) {
      case ReportOutcome.sent:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('وصل البلاغ. شكرًا لك.')));
      case ReportOutcome.notConfigured:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('إرسال البلاغ غير مُهيّأ في هذه النسخة بعد.'),
          ),
        );
      case ReportOutcome.rejected:
        await Clipboard.setData(ClipboardData(text: body));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('رفض الخادم البلاغ. نُسخ النص إلى الحافظة.'),
          ),
        );
      case ReportOutcome.failed:
        await Clipboard.setData(ClipboardData(text: body));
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

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والأسئلة الشائعة')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
        children: <Widget>[
          const SizedBox(height: IqraSpace.s3),
          IqraCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (final _Q item in _items)
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      title: Text(item.q, style: t.bodyLarge),
                      iconColor: p.inkSecondary,
                      collapsedIconColor: p.inkSecondary,
                      childrenPadding: const EdgeInsets.fromLTRB(
                        IqraSpace.s5,
                        IqraSpace.s0,
                        IqraSpace.s5,
                        IqraSpace.s3,
                      ),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(item.a, style: t.bodySmall?.copyWith(height: 1.7)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s5),
          FilledButton.icon(
            onPressed: () => _report(context),
            icon: const Icon(Icons.bug_report_outlined, size: 18),
            label: const Text('الإبلاغ عن مشكلة'),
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
