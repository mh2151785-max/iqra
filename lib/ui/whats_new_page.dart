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
  const ReleaseNote(this.lines);

  /// What changed, newest first inside the release.
  ///
  /// The release's number is deliberately NOT here. It is read from the
  /// package the build ships as ([AppVersion]), so a page headed with a
  /// version the app does not carry is impossible rather than merely
  /// corrected - which is what happened to 1.3.29, whose page still said
  /// 1.3.27 because the number was typed into this list by hand (audit,
  /// 31 December).
  final List<String> lines;
}

class WhatsNewPage extends StatefulWidget {
  const WhatsNewPage({super.key});

  /// The current release only. The page answers «ما الجديد في هذا الإصدار» -
  /// this release - so a past version's lines are history, not news, and he
  /// read them as two releases offered side by side (30 December). The older
  /// entry stays in git history, not on the page.
  static const List<ReleaseNote> notes = <ReleaseNote>[
    ReleaseNote(<String>[
      'يفتح المصحف على الآية التي توقفت عندها ويظل التمييز عليها، وتعرض «متابعة القراءة» في الرئيسية الآية ورقم الصفحة.',
      'تعرض بطاقة المصحف في تبويب القرآن الآية التي توقفت عندها بدل أول الصفحة.',
      'أصبحت خلفية بطاقة الصلاة محصورة داخل حدودها.',
      'أصبح عنوان تبويب الأذكار كسائر التبويبات، دون إطار حوله.',
      'أصبح سطر التاريخ في الرئيسية أوضح.',
      'أصبح بيان حقوق النشر في صفحة المصادر على استقامة واحدة.',
      'يمكنك حذف نسخة احتياطية صنعتها، بعد تأكيد واضح أنها تُحذف نهائيًا.',
      'تستمر التلاوة في العمل عند الخروج من شاشة القراءة، مع زر إيقاف في الإشعار.',
      'أصبح تقليب صفحة المصحف أسرع: الصفحة التي تقرأها تبقى حيّة، واللتان حولها تُعرضان كصورة جاهزة أثناء التقليب.',
      'أصبحت شاشة «ابدأ ختمة» على شبكة واحدة واضحة.',
    ]),
  ];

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

@override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('ما الجديد في هذا الإصدار'))),
      body: ListView(
        padding: const EdgeInsets.all(IqraSpace.s5),
        children: <Widget>[
          for (final ReleaseNote n in WhatsNewPage.notes) ...<Widget>[
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (_version.isNotEmpty)
                    Text(_version, style: t.labelLarge),
                  const SizedBox(height: IqraSpace.s2),
                  for (final String line in n.lines)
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
            const SizedBox(height: IqraSpace.s3),
          ],
        ],
      ),
    );
  }
}
