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
              // The bundled faces are not Flutter packages, so the registry
              // never emits them - and they are the one part of the app a
              // person sees before anything else. The wordmark on the launch
              // screen is set in Cormorant, which is under the SIL Open Font
              // License, and that licence has to travel with the app.
              const _BundledFontLicence(),
              const SizedBox(height: IqraSpace.s2),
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

/// The wordmark font's licence, written out here because it is bundled with
/// the app rather than pulled in as a package: the registry that lists every
/// dependency has nothing to say about a font placed in assets by hand, and
/// the SIL Open Font License asks for its notice to be given.
class _BundledFontLicence extends StatelessWidget {
  const _BundledFontLicence();

  static const String _ofl = '''SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007

Cormorant
Copyright (c) 2015, Christian Thalmann (Catharsis Fonts)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership with
others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The fonts,
including any derivative works, can be bundled, embedded, redistributed
and/or sold with any software provided that any reserved names are not used by
derivative works. The fonts and derivatives, however, cannot be released under
any other type of license. The requirement for fonts to remain under this
license does not apply to any document created using the fonts or their
derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may include
source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting, or
substituting - in part or in whole - any of the components of the Original
Version, by changing formats or by porting the Font Software to a new
environment.

"Author" refers to any designer, engineer, programmer, technical writer or
other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining a copy of
the Font Software, to use, study, copy, merge, embed, modify, redistribute,
and sell modified and unmodified copies of the Font Software, subject to the
following conditions:

1) Neither the Font Software nor any of its individual components, in Original
or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy contains
the above copyright notice and this license. These can be included either as
stand-alone text files, human-readable headers or in the appropriate
machine-readable metadata fields within text or binary files as long as those
fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font Name(s)
unless explicit written permission is granted by the corresponding Copyright
Holder. This restriction only applies to the primary font name as presented to
the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font Software
shall not be used to promote, endorse or advertise any Modified Version, except
to acknowledge the contribution(s) of the Copyright Holder(s) and the Author(s)
or with their explicit written permission.

5) The Font Software, modified or unmodified, in part or in whole, must be
distributed entirely under this license, and must not be distributed under any
other license. The requirement for fonts to remain under this license does not
apply to any document created using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF COPYRIGHT, PATENT,
TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE COPYRIGHT HOLDER BE LIABLE FOR
ANY CLAIM, DAMAGES OR OTHER LIABILITY, INCLUDING ANY GENERAL, SPECIAL,
INDIRECT, INCIDENTAL, OR CONSEQUENTIAL DAMAGES, WHETHER IN AN ACTION OF
CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF THE USE OR INABILITY TO USE
THE FONT SOFTWARE OR FROM OTHER DEALINGS IN THE FONT SOFTWARE.''';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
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
            Tr.t('خط اسم التطبيق على شاشة الإطلاق'),
            style: t.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          children: <Widget>[
            Text(
              _ofl,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              style: t.bodySmall?.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
