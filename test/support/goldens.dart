// A gate for the frames that are captured by hand.
//
// These harnesses cannot use matchesGoldenFile: the golden matcher and
// runAsync deadlock each other on this box, and the database-backed screens
// need runAsync to settle. So they capture the pixels themselves through a
// RepaintBoundary - which used to mean they wrote the golden and could never
// fail, so a stale or wrong frame stayed green. This compares the captured
// bytes against the stored file and fails on any diff.
//
// To rewrite a frame on purpose, look at it first, then rerun with
//   GOLDEN_UPDATE=1 flutter test test/<file>.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

String _sha(Uint8List bytes) => sha256.convert(bytes).toString();

/// Compares [bytes] with `test/goldens/[name].png`, or rewrites it when
/// GOLDEN_UPDATE=1. A missing golden fails: a deleted frame must not silently
/// come back.
///
/// The comparison is over decoded pixels, not file bytes: the same frame
/// encoded twice does not always produce the same PNG (two runs of the font
/// study wrote identical pixels as two different files), and a gate that
/// failed on the encoder would be worse than no gate.
Future<void> expectGolden(String name, Uint8List bytes) async {
  final File file = File('test/goldens/$name.png');
  if (Platform.environment['GOLDEN_UPDATE'] == '1') {
    file.writeAsBytesSync(bytes);
    return;
  }
  if (!file.existsSync()) {
    fail('golden $name.png is missing: look at the frame, then rerun with '
        'GOLDEN_UPDATE=1 to create it');
  }
  final Uint8List captured = await _pixels(bytes);
  final Uint8List stored = await _pixels(file.readAsBytesSync());
  expect(_sha(captured), _sha(stored),
      reason: 'golden $name.png changed: captured ${_sha(bytes)}, '
          'stored ${_sha(stored)}. Open both frames; if the new one is right, '
          'rerun with GOLDEN_UPDATE=1.');
}

Future<Uint8List> _pixels(Uint8List png) async {
  final ui.Codec codec = await ui.instantiateImageCodec(png);
  final ui.FrameInfo frame = await codec.getNextFrame();
  final ByteData? data =
      await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return data!.buffer.asUint8List();
}
