// The daily message, opened: the text, where it comes from, what it means, and
// what can be done with it.
//
// The text is shown exactly as the source has it. The explanation under it is
// the bundled tafsir, named, never a line written for this screen: a reader has
// to be able to tell which words are the scripture and which are commentary,
// and who said the commentary.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/strings.dart';
import '../data/content.dart';
import '../data/daily_message.dart';
import '../data/saved_messages.dart';
import 'quran_page.dart' show shareAyah, openReader, TafsirPage;
import 'widgets.dart';
import '../core/clock.dart';

class DailyMessagePage extends StatefulWidget {
  const DailyMessagePage({
    super.key,
    required this.message,
    required this.text,
    required this.reference,
    required this.surahName,
    this.ayah,
  });

  final DailyMessage message;

  /// The verse, as the source has it.
  final String text;

  /// The citation line: «البقرة | الآية ١٥٢».
  final String reference;
  final String surahName;

  /// Set when the message is an ayah, so the screen can open it in the mushaf
  /// and show its tafsir.
  final Ayah? ayah;

  @override
  State<DailyMessagePage> createState() => _DailyMessagePageState();
}

class _DailyMessagePageState extends State<DailyMessagePage> {
  TafsirEntry? _tafsir;
  bool _loadingTafsir = false;

  @override
  void initState() {
    super.initState();
    if (widget.ayah != null) _loadTafsir();
  }

  Future<void> _loadTafsir() async {
    setState(() => _loadingTafsir = true);
    final TafsirEntry? e = await Content.instance.tafsir(widget.ayah!.number);
    if (!mounted) return;
    setState(() {
      _tafsir = e;
      _loadingTafsir = false;
    });
  }

  SavedMessage get _saved => SavedMessage(
        surah: widget.ayah?.surah ?? 0,
        ayah: widget.ayah?.ayah ?? 0,
        savedAt: appNow(),
      );

  Future<void> _toggleSave() async {
    final bool nowSaved = await SavedMessages.instance.toggle(_saved);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(nowSaved ? Tr.t('حُفظت الرسالة') : Tr.t('أُزيلت من المحفوظ')),
    ));
  }

  Future<void> _share() async {
    if (widget.ayah != null) {
      await shareAyah(widget.ayah!);
      return;
    }
    final String text = '${widget.text}\n\n${widget.reference}';
    try {
      await const MethodChannel('app.iqra/notifications')
          .invokeMethod<bool>('share', <String, String>{'text': text});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final bool isAyah = widget.ayah != null;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t(slotTitle(widget.message.slot)))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          IqraSpace.s5,
          IqraSpace.s4,
          IqraSpace.s5,
          IqraSpace.s7,
        ),
        children: <Widget>[
          IqraCard(
            child: Column(
              children: <Widget>[
                Text(
                  widget.text,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: isAyah
                      ? IqraMushafText.l.copyWith(color: p.ink, height: 1.9)
                      : t.bodyLarge?.copyWith(color: p.ink, height: 1.9),
                ),
                const SizedBox(height: IqraSpace.s4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(width: 18, height: 1, color: p.hairline),
                    const SizedBox(width: IqraSpace.s2),
                    Text(
                      widget.ayah != null
                          ? ayahReference(
                              widget.surahName,
                              widget.ayah!.ayah,
                              surah: widget.ayah!.surah,
                            )
                          : widget.reference,
                      style: t.labelSmall?.copyWith(color: p.inkTertiary),
                    ),
                    const SizedBox(width: IqraSpace.s2),
                    Container(width: 18, height: 1, color: p.hairline),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s5),
          if (isAyah) ...<Widget>[
            SectionHeader(Tr.t('من التفسير')),
            const SizedBox(height: IqraSpace.s2),
            IqraCard(
              child: _loadingTafsir
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: IqraSpace.s4),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _tafsir == null
                      ? Text(
                          Tr.t('لا تفسير متاح لهذه الآية على هذا الجهاز.'),
                          style: t.bodySmall?.copyWith(color: p.inkTertiary),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _tafsir!.text,
                              style: t.bodyMedium?.copyWith(height: 1.9),
                            ),
                            const SizedBox(height: IqraSpace.s3),
                            // The source is part of the answer, not a footnote:
                            // commentary without its name is an opinion dressed
                            // as fact.
                            Text(
                              Tr.t('المصدر: {s}', <String, String>{
                                's': _tafsir!.sourceName,
                              }),
                              style: t.labelSmall?.copyWith(color: p.inkTertiary),
                            ),
                          ],
                        ),
            ),
          ],
          const SizedBox(height: IqraSpace.s5),
          // One primary action, and it is the one his brief asks for: the
          // verse in the mushaf. The tafsir button opens the full tafsir, not
          // the excerpt already printed above it, so it stays but as a
          // secondary.
          Row(
            children: <Widget>[
              if (isAyah)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => openReader(
                      context,
                      page: widget.ayah!.page,
                      surah: widget.ayah!.surah,
                      ayah: widget.ayah!.ayah,
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(Tr.t('افتح في المصحف')),
                  ),
                ),
              if (isAyah) const SizedBox(width: IqraSpace.s3),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: Text(Tr.t('مشاركة')),
                ),
              ),
            ],
          ),
          const SizedBox(height: IqraSpace.s3),
          Row(
            children: <Widget>[
              if (isAyah)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TafsirPage(ayah: widget.ayah!),
                      ),
                    ),
                    icon: const Icon(Icons.auto_stories_outlined, size: 18),
                    label: Text(Tr.t('التفسير')),
                  ),
                ),
              if (isAyah) const SizedBox(width: IqraSpace.s3),
              Expanded(
                child: AnimatedBuilder(
                  animation: SavedMessages.instance,
                  builder: (BuildContext context, _) {
                    final bool saved = SavedMessages.instance.contains(_saved.key);
                    return OutlinedButton.icon(
                      onPressed: _toggleSave,
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                        size: 18,
                      ),
                      label: Text(saved ? Tr.t('محفوظة') : Tr.t('حفظ')),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
