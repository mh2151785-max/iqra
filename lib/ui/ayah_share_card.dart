// An ayah as an image, in the mushaf's own face.
//
// The picture is the page's text, not a screenshot of the app: the ayah in the
// Uthmanic face, the surah and the ayah number under it, and one quiet line
// naming the app. It is drawn in a fixed 1080x1350 box so a share looks the
// same on every phone, and it is captured from a RepaintBoundary, so what is
// shared is exactly what was drawn.
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../data/content.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/format.dart';
import '../core/strings.dart';

/// The card's layout size, 4:5 - the shape a phone screen and most timelines
/// show without cropping. It is drawn at this size and captured at three times
/// it, so the picture that leaves the phone is 1080x1350 exactly.
const Size kAyahShareSize = Size(360, 450);

/// The scale the card is captured at: 360x450 logical, 1080x1350 pixels.
const double kAyahSharePixelRatio = 3;

/// What is drawn. Kept as a widget so the same thing can be shown as a preview
/// and captured for sharing, and so a test can pump it and look at it.
class AyahShareCard extends StatelessWidget {
  const AyahShareCard({
    super.key,
    required this.text,
    required this.surahName,
    required this.ayah,
  });

  final String text;
  final String surahName;
  final int ayah;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: kAyahShareSize.width,
      height: kAyahShareSize.height,
      child: ColoredBox(
        color: const Color(0xFFF7F3EA),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Spacer(),
              // The ayah is the picture, so the type takes the middle of the
              // frame: a short verse lands as two or three generous lines, a
              // long one wraps to six without crowding the margins. Sized from
              // the verse's own length rather than scaled after the fact, so
              // the line height stays the page's and nothing is squeezed.
              Text(
                text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'UthmanicHafs',
                  fontSize: text.length <= 110
                      ? 27
                      : text.length <= 190
                      ? 22
                      : text.length <= 300
                      ? 18.5
                      : 16,
                  height: 1.9,
                  color: const Color(0xFF1B1B1F),
                ),
              ),
              const Spacer(),
              Row(
                children: <Widget>[
                  const Expanded(child: Divider(color: Color(0x33000000))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      Tr.t('سورة {s} · الآية {a}', <String, String>{
                        's': surahName,
                        'a': ar('$ayah', latin: false),
                      }),
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 12.5,
                        color: Color(0xFF6B5B45),
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: Color(0x33000000))),
                ],
              ),
              const SizedBox(height: 11),
              const Text(
                'إقرأ · تطبيق القرآن الكريم',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 9.5,
                  color: Color(0xFF9A8A72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws the card off-screen and returns its PNG bytes.
///
/// No MediaQuery, no theme and no inherited text scale: the picture must not
/// change because the reader has a large font or a dark theme. Only the fonts
/// are taken from the app, so the ayah is set in the same face as the page.
Future<Uint8List?> renderAyahImage({
  required Ayah ayah,
  required String surahName,
  double pixelRatio = 1,
}) async {
  final GlobalKey key = GlobalKey();
  final Widget card = Directionality(
    textDirection: TextDirection.rtl,
    child: MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.noScaling),
      child: Material(
        color: Colors.transparent,
        child: RepaintBoundary(
          key: key,
          child: AyahShareCard(
            text: ayah.text,
            surahName: surahName,
            ayah: ayah.ayah,
          ),
        ),
      ),
    ),
  );
  final RenderView renderView = RenderView(
    view: ui.PlatformDispatcher.instance.views.first,
    child: RenderPositionedBox(
      alignment: Alignment.topLeft,
      child: RenderRepaintBoundary(
        child: RenderPositionedBox(
          alignment: Alignment.topLeft,
          child: _renderObjectOf(card, key),
        ),
      ),
    ),
    configuration: ViewConfiguration(
      logicalConstraints: BoxConstraints.tight(kAyahShareSize),
      devicePixelRatio: pixelRatio,
    ),
  );
  final PipelineOwner owner = PipelineOwner()..rootNode = renderView;
  renderView.prepareInitialFrame();
  owner.flushLayout();
  owner.flushCompositingBits();
  owner.flushPaint();
  final RenderRepaintBoundary boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png?.buffer.asUint8List();
}

/// The card as a render object, mounted under the pipeline above.
RenderObject _renderObjectOf(Widget widget, GlobalKey key) {
  final RenderObjectToWidgetElement<RenderObject> element =
      RenderObjectToWidgetAdapter<RenderObject>(
    container: RenderViewportHolder.instance,
    child: widget,
  ).attachToRenderTree(_pipelineOwner!.buildOwner!, null as dynamic);
  return element;
}

/// Kept deliberately small: the off-screen render path above is used by the
/// share action, and by a test that writes a real PNG and looks at it.
class RenderViewportHolder {
  RenderViewportHolder._();
  static final RenderViewportHolder instance = RenderViewportHolder._();
}

PipelineOwner? _pipelineOwner;
