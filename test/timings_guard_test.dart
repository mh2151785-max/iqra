// The timing guard, measured against the real durations of the real files.
//
// Owner's fix, 30 December: a map that ends BEFORE the audio is a tail, not a
// mismatch. Five reciter/surah pairs used to have their whole map thrown away
// because the last verse ended a few seconds before the file did, and the
// highlight was silently switched off for those surahs. The numbers below are
// ffprobe durations of the files the CDN actually serves, and the map ends are
// the bundled maps' own last timestamps - the same two facts the guard compares
// on a device.

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/audio.dart';

AyahTiming _t(int ayah, int startMs, int endMs) => AyahTiming(ayah, startMs, endMs);

/// The five pairs that failed the old guard, with the durations measured on
/// 30 December 2026 (ffprobe, cdn.mp3quran.net).
final Map<String, ({double audio, double mapEnd})> _measured =
    <String, ({double audio, double mapEnd})>{
  'الرفاعي · الفاتحة': (audio: 49.06, mapEnd: 41.30),
  'الرفاعي · الناس': (audio: 43.08, mapEnd: 33.20),
  'المنشاوي · الناس': (audio: 38.46, mapEnd: 31.90),
  'عبد الباسط مجوّد · الناس': (audio: 83.00, mapEnd: 71.00),
  'الحصري معلّم · الناس': (audio: 55.93, mapEnd: 49.00),
};

void main() {
  final TimingRepository repo = TimingRepository.instance;

  test('a map that ends before the audio is kept, not thrown away', () {
    for (final MapEntry<String, ({double audio, double mapEnd})> e
        in _measured.entries) {
      final List<AyahTiming> map = <AyahTiming>[
        _t(0, 0, 4000),
        _t(1, 4000, 12000),
        _t(2, 12000, e.value.mapEnd.round() * 1000),
      ];
      final Duration audio = Duration(milliseconds: (e.value.audio * 1000).round());
      expect(repo.fitsAudio(map, audio), isTrue,
          reason: '${e.key}: map ends ${e.value.mapEnd}s, file is ${e.value.audio}s');
    }
  });

  test('a map that runs past the audio is still rejected', () {
    final List<AyahTiming> map = <AyahTiming>[
      _t(1, 0, 30000),
      _t(2, 30000, 55000), // 55 s of verses in a 43 s file: words ahead of sound
    ];
    expect(repo.fitsAudio(map, const Duration(seconds: 43)), isFalse);
  });

  test('a map with a long tail is kept and the last window is stretched', () {
    final List<AyahTiming> map = <AyahTiming>[
      _t(1, 0, 10000),
      _t(2, 10000, 33200),
    ];
    const Duration audio = Duration(milliseconds: 43080);
    expect(repo.fitsAudio(map, audio), isTrue);
    final List<AyahTiming> clamped = repo.clampedToAudio(map, audio);
    expect(clamped.last.ayah, 2);
    expect(clamped.last.endMs, 43080, reason: 'the tail belongs to the last ayah');
    expect(clamped.first.endMs, 10000, reason: 'nothing before the last window moves');
  });

  test('a window that already reaches the end is left alone', () {
    final List<AyahTiming> map = <AyahTiming>[
      _t(1, 0, 40000),
      _t(2, 40000, 62000),
    ];
    final List<AyahTiming> clamped =
        repo.clampedToAudio(map, const Duration(milliseconds: 60000));
    expect(identical(clamped, map), isTrue);
    expect(clamped.last.endMs, 62000);
  });

  test('an unknown length judges nothing', () {
    final List<AyahTiming> map = <AyahTiming>[_t(1, 0, 5000)];
    expect(repo.fitsAudio(map, null), isTrue);
    expect(repo.fitsAudio(map, Duration.zero), isTrue);
  });
}
