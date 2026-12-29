// The user guide: one page per part of the app, written against what the app
// actually does.
//
// The owner asked for a guide that makes a user familiar with the whole
// program («دليل المستخدم»), and the rule for it is his: a guide that describes
// something the app does not do teaches the reader to distrust the app. So every
// paragraph here is checked against the code as it is written, and a page that
// cannot be written truthfully does not go in.
//
// It is not a second door beside the FAQ: the help page opens on this index and
// the questions sit under it, because a reader who cannot work out where a
// setting lives does not know whether that is a guide question or a question.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';

/// One guide page: a title, and the paragraphs under it.
class GuideSection {
  const GuideSection(this.title, this.body);
  final String title;
  final List<String> body;
}

/// The guide's index, in the order a new reader meets the app.
final List<GuideSection> kGuide = <GuideSection>[
  GuideSection('كيف تقرأ المصحف', <String>[
    'من تبويب «القرآن» افتح بطاقة «المصحف» لتبدأ من الصفحة التي وقفت عندها، أو من الفهرس لتختار سورة.',
    'الصفحة صفحة مصحف مطبوعة: لا تُمرَّر إلا إذا كبّرت الخط فوق حجم الصفحة. المس الشاشة مرة ليظهر شريط الصفحة، ومسّة أخرى ليختفي.',
    'المس آية مسًّا مطوّلًا لتفتح لوحة الآية: التفسير، والنسخ، والمشاركة، والملاحظة، والانتقال إلى الصفحة.',
  ]),
  GuideSection('الصلاة والمواقيت والقبلة', <String>[
    'تبويب «الصلاة» يعرض المواقيت الخمسة والوقت الباقي للصلاة القادمة، ولكل صلاة نمط تنبيه: أذان، أو هزاز، أو صامت.',
    'من زرّ الترس تضبط المدينة أو موقع الجهاز، وطريقة الحساب، والمنطقة الزمنية. ولا يوجد تعديل يدوي بالدقائق لأي صلاة.',
    'القبلة بوصلة تعمل بحسّاس الجهاز؛ وإن كان الحسّاس غير دقيق يقول التطبيق ذلك ولا يدّعي دقة لا يملكها.',
  ]),
  GuideSection('التلاوة والتظليل', <String>[
    'من بطاقة «القراء» في تبويب «القرآن» تختار القارئ، ثم السورة، فيُفتح المصحف على أولها ويبدأ التشغيل.',
    'أثناء التلاوة تُظلَّل الآية التي تُقرأ، ويظهر شريط التشغيل أسفل الصفحة. المسّة الواحدة تُظهر الشريط، والمسّ المطوّل يفتح لوحة الآية.',
    'التلاوة تُبثّ من الشبكة ولا تُحمَّل مع التطبيق، فتحتاج اتصالًا. أما النص والتفسير والأذكار فتعمل دون اتصال.',
  ]),
  GuideSection('الأذكار والمسبحة', <String>[
    'تبويب «الأذكار» يجمع أذكار الصباح والمساء والنوم وغيرها، ولكل ذكر عدّاده.',
    'المسبحة في تبويب «الرئيسية» تعدّ ما تُسبّح به، وتُصفَّر بضغطة واحدة بلا سؤال.',
  ]),
  GuideSection('الختمة والحفظ', <String>[
    'الختمة خطة تقسم المصحف على أيام، وتُظهر في الرئيسية ما عليك اليوم وما فاتك.',
    'الحفظ والمراجعة: تحدّد المقدار الذي تحفظه، ويراجعك التطبيق عليه، ويسألك سؤال اليوم مرة واحدة.',
  ]),
  GuideSection('العلامات والملاحظات', <String>[
    'العلامة تُحفظ من أيقونة العلامة في شريط الصفحة، وتجدها في تبويب «القرآن» ثم «العلامات».',
    'الملاحظة تُكتب على آية بعينها: مسّ مطوّل على الآية ثم «ملاحظة»، وتظهر في «الملاحظات».',
  ]),
  GuideSection('التنبيهات والأذان', <String>[
    'من «المزيد» ثم «التنبيهات والأذان» تختار لكل صلاة نمطها، وتضبط نافذة الرسالة اليومية.',
    'إن لم يصل تنبيه، فالبطاقة في صفحة الصلاة تقول السبب: الإشعارات غير مسموح بها، أو القناة موقوفة في إعدادات أندرويد، وزرّها يفتح الصفحة التي تُضبط منها.',
  ]),
  GuideSection('آية الصلاة', <String>[
    'آية الصلاة: آية لكل صلاة من الصلوات الخمس، تتغيّر بعد الأذان بعشر دقائق، وتحملها البطاقة في الرئيسية والإشعار معًا.',
    'الإشعار وحده يُشغَّل ويُوقَف من «التنبيهات والأذان» بمفتاح «إظهار آية الصلاة في الإشعارات»، وهو إشعار صامت؛ أما البطاقة في الرئيسية فتعرض الآية دائمًا.',
  ]),
  GuideSection('الصلاة على النبي', <String>[
    'قسم «الصلاة على النبي» في صفحة التنبيهات يُفعّل تذكيرًا بها: عدد المرات في اليوم من واحدة إلى خمس، والمواعيد التي تضيفها أنت؛ ولا مواعيد افتراضية.',
  ]),
  GuideSection('العرض واللغة', <String>[
    'من «المزيد» ثم «المظهر وحجم الخط» تختار لون الصفحة وحجم خط المصحف، وأحجام الخط كلها معروضة بآية حقيقية لتراها قبل الاختيار.',
    'اللغة تُغيَّر من صفّ «اللغة» في «المزيد»: العربية أو الإنجليزية. المصحف والأذكار يبقيان عربيين في اللغتين.',
  ]),
  GuideSection('النسخ الاحتياطي والاستعادة', <String>[
    'النسخ يحفظ علاماتك وملاحظاتك ومواضع قراءتك وخطتك في ملف، والاستعادة تُعيدها.',
    'الاستعادة تكتب فوق ما في الجهاز، ولهذا هي آخر صفّ في «المزيد».',
  ]),
];

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('دليل المستخدم'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: IqraSpace.s6,
          vertical: IqraSpace.s4,
        ),
        children: <Widget>[
          for (final GuideSection s in kGuide)
            Padding(
              padding: const EdgeInsets.only(bottom: IqraSpace.s5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(Tr.t(s.title), style: t.titleMedium),
                  const SizedBox(height: IqraSpace.s2),
                  for (final String line in s.body)
                    Padding(
                      padding: const EdgeInsets.only(bottom: IqraSpace.s2),
                      child: Text(
                        Tr.t(line),
                        style: t.bodyMedium?.copyWith(color: p.inkSecondary),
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
