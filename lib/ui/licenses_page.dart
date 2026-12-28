// The open-source licences the app is built on, reachable by a person.
//
// Flutter collects every package's licence into NOTICES.Z inside the APK, and
// Apache 2.0 and the BSD and MIT licences all expect that notice to be given to
// whoever receives the app. A file buried in the APK is not a notice a person
// can read, and both app stores expect a screen. This is that screen: the same
// entries Flutter bundles, in the app's own chrome rather than the stock page,
// with the package names in Latin because that is what they are.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import 'widgets.dart';

/// Pushes the licence screen.
Future<void> openLicences(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LicencesPage()),
    );

class LicencesPage extends StatelessWidget {
  const LicencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('تراخيص البرمجيات المفتوحة'))),
      body: StreamBuilder<LicenseEntry>(
        stream: LicenseRegistry.licenses,
        builder: (BuildContext context, AsyncSnapshot<LicenseEntry> snap) {
          final List<LicenseEntry> entries = <LicenseEntry>[];
          // The stream has no end, so the list fills as entries arrive; the
          // first frame carries nothing and is not a loading state worth a
          // spinner, because the header below is already the answer.
          if (snap.hasData && snap.data != null) entries.add(snap.data!);
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              IqraSpace.s4,
              IqraSpace.s3,
              IqraSpace.s4,
              IqraSpace.s6,
            ),
            children: <Widget>[
              IqraCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(Tr.t('ما في هذه الشاشة'), style: t.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      Tr.t(
                        'التطبيق مبني على حزم مفتوحة المصدر، ولكل حزمة ترخيصها. '
                        'النصوص التالية هي تراخيصها كما تُشحن داخل التطبيق نفسه، '
                        'بلا تعديل ولا اختصار. اضغط اسم الحزمة لتقرأ ترخيصها.',
                      ),
                      style: t.bodySmall?.copyWith(height: 1.6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IqraSpace.s3),
              _LicenceList(prefix: entries),
            ],
          );
        },
      ),
    );
  }
}

/// The list itself: every entry the registry emits, newest state included.
class _LicenceList extends StatefulWidget {
  const _LicenceList({required this.prefix});

  final List<LicenseEntry> prefix;

  @override
  State<_LicenceList> createState() => _LicenceListState();
}

class _LicenceListState extends State<_LicenceList> {
  final List<LicenseEntry> _entries = <LicenseEntry>[];

  @override
  void initState() {
    super.initState();
    _entries.addAll(widget.prefix);
    LicenseRegistry.licenses.listen((LicenseEntry e) {
      if (!mounted) return;
      setState(() => _entries.add(e));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        for (final LicenseEntry e in _entries)
          Theme(
            // The stock divider between tiles is the one piece of the default
            // look that fights this page's cards.
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: Container(
              margin: const EdgeInsets.only(bottom: IqraSpace.s2),
              decoration: BoxDecoration(
                border: Border.all(color: context.midad.hairline),
                borderRadius: BorderRadius.circular(IqraRadius.rSm),
              ),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: IqraSpace.s3,
                  vertical: 0,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(
                  IqraSpace.s3,
                  0,
                  IqraSpace.s3,
                  IqraSpace.s3,
                ),
                title: Text(
                  e.packages.join(' · '),
                  // Package names are Latin identifiers, not Arabic words.
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: t.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                children: <Widget>[
                  for (final LicenseParagraph p in e.paragraphs)
                    Padding(
                      padding: EdgeInsets.only(
                        top: 4,
                        right: p.indent < 0
                            ? 0
                            : 10.0 * p.indent,
                      ),
                      child: Text(
                        p.text,
                        // Licence text is English prose with its own line
                        // structure; it reads left to right whatever the app's
                        // language is.
                        textDirection: TextDirection.ltr,
                        textAlign: p.indent < 0
                            ? TextAlign.center
                            : TextAlign.left,
                        style: t.bodySmall?.copyWith(height: 1.5),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
