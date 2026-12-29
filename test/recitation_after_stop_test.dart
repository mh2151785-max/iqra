// The player went silent-looking after the reader had been left once.
//
// `_playing` reads `_debugPlaying ?? player.playing`. `stopAndClear` used to
// write `_debugPlaying = false`, which is a harness override, not a report -
// so from the first time the reader was left, every later recitation read
// "not playing" whatever the player did. The ayah index is computed only while
// `_playing` is true, so nothing was lit and the bar never moved: the transport
// answered the tap and the player sat still.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('leaving the reader leaves the real player as the source of truth',
      () async {
    final AudioService a = AudioService.instance;
    a.debugSetPlaying(true);
    expect(a.debugPlayingPin, isTrue, reason: 'the harness pinned the state');

    await a.stopAndClear();

    expect(a.debugPlayingPin, isNull,
        reason: 'the override is dropped, not written false: a false here is '
            'sticky for the rest of the process and no later recitation ever '
            'computes an ayah again');
    expect(a.isPlaying, isFalse, reason: 'the bar must come back stopped');
  });

  test('a second recitation lights its ayahs again', () async {
    final AudioService a = AudioService.instance;
    const Recitation rec = Recitation(
        id: 4, name: 'أبو بكر الشاطري', style: 'مرتل', base: 'test');
    a.debugInstallTimings(
      rec: rec,
      surahNo: 1,
      name: 'الفاتحة',
      parsed: const <AyahTiming>[
        AyahTiming(1, 0, 4000),
        AyahTiming(2, 4000, 9000),
        AyahTiming(3, 9000, 14000),
      ],
    );
    a.debugSetPlaying(true);
    a.debugPosition(const Duration(milliseconds: 1000));
    expect(a.currentAyah, 1);

    await a.stopAndClear();
    expect(a.currentAyah, isNull, reason: 'the stop clears the index');

    // The same recitation started again after the stop: the index has to move.
    a.debugInstallTimings(
      rec: rec,
      surahNo: 1,
      name: 'الفاتحة',
      parsed: const <AyahTiming>[
        AyahTiming(1, 0, 4000),
        AyahTiming(2, 4000, 9000),
        AyahTiming(3, 9000, 14000),
      ],
    );
    a.debugSetPlaying(true);
    a.debugPosition(const Duration(milliseconds: 6000));
    expect(a.currentAyah, 2,
        reason: 'the highlight must follow the position after a stop');
    a.debugPosition(const Duration(milliseconds: 12000));
    expect(a.currentAyah, 3);
  });
}
