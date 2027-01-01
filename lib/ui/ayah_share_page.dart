// The share preview: the ayah as it will look, and one button that hands the
// picture to another app.
//
// A preview rather than a silent share: the picture leaves the phone with the
// app's name on it, so the person sending it should see it once before it goes.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import '../core/surah_names_en.dart';
import '../data/content.dart';
import 'ayah_share_card.dart';

class AyahSharePage extends StatefulWidget {
  const AyahSharePage({super.key, required this.ayah, required this.surahName});

  final Ayah ayah;
  final String surahName;

  @override
  State<AyahSharePage> createState() => _AyahSharePageState();
}

class _AyahSharePageState extends State<AyahSharePage> {
  final GlobalKey _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final Uint8List? png = await capturePng(
        _boundary,
        pixelRatio: kAyahSharePixelRatio,
      );
      if (png == null) return;
      // The cache's own share folder: the FileProvider is told about this
      // folder and nothing else, so no other file in the cache is reachable.
      final Directory dir = Directory('${Directory.systemTemp.path}/share');
      await dir.create(recursive: true);
      final File f = File(
        '${dir.path}/ayah-${widget.ayah.surah}-${widget.ayah.ayah}.png',
      );
      await f.writeAsBytes(png, flush: true);
      const MethodChannel channel = MethodChannel('app.iqra/notifications');
      await channel.invokeMethod<bool>('share', <String, String>{
        'path': f.path,
        'text': Tr.t('{s} | الآية {a}', <String, String>{
          's': shareSurahName(widget.ayah.surah),
          'a': '${widget.ayah.ayah}',
        }),
      });
    } catch (_) {
      // A share that cannot happen says nothing rather than a false success.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('مشاركة الآية'))),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(IqraSpace.s4),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _boundary,
                    child: AyahShareCard(
                      text: widget.ayah.text,
                      surahName: shareSurahName(widget.ayah.surah),
                      ayah: widget.ayah.ayah,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IqraSpace.s4,
              0,
              IqraSpace.s4,
              IqraSpace.s5,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.ios_share, size: 18),
                label: Text(Tr.t('مشاركة الصورة')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The surah's name as the app prints it, for the share card.
///
/// The verse in the picture stays Arabic - that is the page, not the interface.
/// The name under it is a label, so it follows the language: «Al-Baqarah» for
/// the reader who chose English, the mushaf's Arabic otherwise.
String shareSurahName(int surah) {
  if (Tr.isEnglish) {
    final String en = surahNameEn(surah);
    if (en.isNotEmpty) return en;
  }
  return Content.instance.surahNameOf(surah);
}
