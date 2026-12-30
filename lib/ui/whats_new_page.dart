// What's new: the release notes, in the app's own chrome.
//
// The frame has this row at the top of «عن التطبيق», so the screen has to open
// something true. The notes live here in the code, newest first, and the top
// entry is the build this copy ships as. Nothing is fetched: an update list
// from a network call is a list that can be empty or wrong at the moment the
// person opens it.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import 'widgets.dart';

/// One release: the version it shipped in and what changed in it.
class ReleaseNote {
  const ReleaseNote(this.version, this.lines);

  final String version;
  final List<String> lines;
}

class WhatsNewPage extends StatelessWidget {
  const WhatsNewPage({super.key});

  /// The current release only. The page answers «ما الجديد في هذا الإصدار» -
  /// this release - so a past version's lines are history, not news, and he
  /// read them as two releases offered side by side (30 December). The older
  /// entry stays in git history, not on the page.
  static const List<ReleaseNote> notes = <ReleaseNote>[
    ReleaseNote('1.3.23', <String>[
      'التلاوة تبدأ من الموضع الذي تقرأ فيه، لا من أول السورة.',
      'صفحة المصحف تُضبط لتدخل الشاشة كاملة على كل أحجام الخط.',
      'الأشرطة تختفي عند القراءة لتملأ الصفحة الشاشة.',
      'الضغط على القسم المفتوح في الشريط السفلي يعيدك إلى أول شاشته.',
      'خط قسم القرآن يُرسم مرة واحدة عند فتح القسم ثم يثبت.',
      'نطاق الحفظ الجديد أوضح ترتيبًا، والأرقام موحّدة في الشاشات.',
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('ما الجديد في هذا الإصدار'))),
      body: ListView(
        padding: const EdgeInsets.all(IqraSpace.s5),
        children: <Widget>[
          for (final ReleaseNote n in notes) ...<Widget>[
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(n.version, style: t.labelLarge),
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
