// Every font family the code asks for must exist in the built app.
//
// A font declared inside a package is registered only as
// `packages/<package>/<family>`. The code asks for the bare names
// (IqraFonts.ui, IqraFonts.mushaf), so when the app did not declare them
// itself those names resolved to nothing in the built APK and every span
// naming them fell back to the platform font - 1.3.2 shipped a mushaf drawn in
// Android's system Naskh with the ayah medallions as plain digits, and no test
// saw it because every harness loads the font itself under the bare name.
//
// This reads the pubspec rather than a rendered frame, so it fails on the
// machine that introduces the mistake.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

/// The `family:` names under `flutter: fonts:` in a pubspec, and the assets
/// declared under each. Line-based on purpose: a YAML dependency for two
/// levels of nesting would be a heavier thing to keep than the file it reads.
({List<String> families, List<String> assets}) parseFonts(String pubspec) {
  final List<String> families = <String>[];
  final List<String> assets = <String>[];
  bool inFonts = false;
  for (final String line in const LineSplitter().convert(pubspec)) {
    final String trimmed = line.trim();
    if (trimmed == 'fonts:') {
      inFonts = true;
      continue;
    }
    if (!inFonts) continue;
    // The fonts block ends at the next top-level key of the flutter section.
    if (line.isNotEmpty && !line.startsWith(' ') && !line.startsWith('-')) {
      inFonts = false;
      continue;
    }
    if (trimmed.startsWith('- family:')) {
      families.add(trimmed.substring('- family:'.length).trim());
    } else if (trimmed.startsWith('- asset:')) {
      assets.add(trimmed.substring('- asset:'.length).trim());
    }
  }
  return (families: families, assets: assets);
}

void main() {
  test('the app declares every family the code asks for', () {
    final File file = File('pubspec.yaml');
    expect(file.existsSync(), isTrue, reason: 'run from the project root');
    final ({List<String> families, List<String> assets}) app =
        parseFonts(file.readAsStringSync());
    for (final String family in <String>[
      IqraFonts.ui,
      IqraFonts.mushaf,
      IqraFonts.wordmark,
    ]) {
      expect(app.families, contains(family),
          reason: 'the code asks for "$family" and the app does not declare '
              'it, so it falls back to the platform font on a device');
    }
  });

  test('every declared font asset is a real file', () {
    final ({List<String> families, List<String> assets}) app =
        parseFonts(File('pubspec.yaml').readAsStringSync());
    expect(app.assets, isNotEmpty);
    for (final String asset in app.assets) {
      // Package assets are declared as packages/<pkg>/<path inside package>.
      final String path = asset.startsWith('packages/')
          ? 'packages/${asset.split('/')[1]}/${asset.split('/').skip(2).join('/')}'
          : asset;
      expect(File(path).existsSync(), isTrue,
          reason: 'declared font asset does not exist: $asset');
    }
  });
}
