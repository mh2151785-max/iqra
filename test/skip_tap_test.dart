// The compact bar's two skip controls, proved by tapping them rather than by
// looking at the glyph: in RTL the control on the left must move the recitation
// forward and the one on the right must move it back. The glyphs are drawn from
// one family and a mirrored icon is easy to get wrong silently; a tap that
// lands on the wrong callback is the defect that matters.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/player_page.dart';

/// A player that records seeks instead of talking to a platform channel: the
/// test is about which callback the tap reaches, not about playback.
class _RecordingPlayer extends AudioPlayer {
  final List<Duration> seeks = <Duration>[];
  @override
  Future<void> seek(Duration? position, {int? index}) async {
    seeks.add(position ?? Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  const List<int> starts = <int>[
    0, 10000, 20000, 30000, 40000, 50000, 60000, 70000, 80000,
  ];

  Future<void> pumpBar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 200 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final AudioService a = AudioService.instance;
    a.player = _RecordingPlayer();
    a.recitation = const Recitation(
        id: 1, name: 'اختبار', style: 'مرتل', base: 'test');
    a.surah = 2;
    a.surahName = 'البقرة';
    a.timings = <AyahTiming>[
      for (int i = 0; i < starts.length; i++)
        AyahTiming(251 + i, starts[i], starts[i] + 10000),
    ];
    a.currentAyah = null;
    // The highlight only moves while the player is playing, so the bar must
    // be in the playing state for a skip tap to have anywhere to go.
    a.debugSetPlaying(true);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF2F3F8),
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: MiniPlayer(onTap: () {}),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    // After the first pump: a real player's stream emits its initial zero when
    // the service is built, and that would move the highlight to the surah's
    // first ayah. Set the position once the widget tree exists.
    a.debugPosition(const Duration(milliseconds: 45000)); // inside 255
    await tester.pump(const Duration(milliseconds: 50));
    expect(a.currentAyah, 255,
        reason: 'the bar starts on the ayah the position is in');
  }

  /// The skip controls in screen order, left first. Found by geometry, not by
  /// glyph, so the test cannot pass by agreeing with the icon.
  List<IconButton> skipsLeftToRight(WidgetTester tester) {
    // The two skip controls are the compact ones; the play/pause is the 34 dp
    // square. Chosen by the widget's own density, never by its icon.
    final List<IconButton> all =
        tester.widgetList<IconButton>(find.byType(IconButton)).toList();
    final List<IconButton> enabled = all
        .where((IconButton b) =>
            b.onPressed != null && b.visualDensity == VisualDensity.compact)
        .toList();
    enabled.sort((IconButton x, IconButton y) {
      final double dx = tester.getCenter(find.byWidget(x)).dx;
      final double dy = tester.getCenter(find.byWidget(y)).dx;
      return dx.compareTo(dy);
    });
    return enabled;
  }

  testWidgets('the left control moves forward and the right control moves back',
      (WidgetTester tester) async {
    await pumpBar(tester);
    final AudioService a = AudioService.instance;
    final List<IconButton> skips = skipsLeftToRight(tester);
    expect(skips.length, greaterThanOrEqualTo(2));

    await tester.tap(find.byWidget(skips.first));
    await tester.pump(const Duration(milliseconds: 50));
    expect(a.currentAyah, 256,
        reason: 'in RTL the control at the left is the forward one');

    await pumpBar(tester);
    final List<IconButton> again = skipsLeftToRight(tester);
    await tester.tap(find.byWidget(again.last));
    await tester.pump(const Duration(milliseconds: 50));
    expect(a.currentAyah, 254,
        reason: 'in RTL the control at the right is the back one');
  });

  testWidgets('each tap asks the player to seek to that ayah',
      (WidgetTester tester) async {
    await pumpBar(tester);
    final _RecordingPlayer p = AudioService.instance.player as _RecordingPlayer;
    final List<IconButton> skips = skipsLeftToRight(tester);
    await tester.tap(find.byWidget(skips.first));
    await tester.pump(const Duration(milliseconds: 50));
    expect(p.seeks, isNotEmpty);
    expect(p.seeks.last, const Duration(milliseconds: 50000),
        reason: 'forward one ayah from 255 is 256, which starts at 50 s');
  });
}
