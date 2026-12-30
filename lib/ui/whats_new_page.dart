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
    // The build this copy ships as: pubspec.yaml's version is 1.3.24+37, and
    // the number here is the only place a version is typed into the source.
    // A page headed with a number the package does not carry is the defect he
    // reads first after every update (30 December).
    ReleaseNote('1.3.24', <String>[
      'الواجهة الإنجليزية كاملة: كل نص في التطبيق له ترجمة إنجليزية.',
      'الشريطان يصيران طبقة فوق الصفحة، ويختفيان معًا بمسّة واحدة على الصفحة.',
      'شريط التشغيل يقول السورة والآية التي تُتلى، ولا يتحرك عندما يتغيّر الرقم.',
      'الزخرفة فوق اسم السورة ثابتة في مكانها، ولا تختفي مع الشريطين.',
      'اسم السورة في الواجهة الإنجليزية يُكتب بالإنجليزية، والصفحة تبقى عربية.',
      'الضغط على آية يظلّل الآية الجارية وحدها، فلا تُعاد الصفحة كلها.',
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
