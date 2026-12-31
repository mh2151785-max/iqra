// Recitation: the MP3Quran catalogue, per-surah audio, and ayah timings.
//
// Rules this file enforces:
//  * the catalogue flag decides the highlight: no timings -> the player works,
//    the highlight is off, and the UI says why;
//  * timings are fetched per surah on demand and cached;
//  * a cached timing set is checked against the audio the player actually
//    loaded (last ayah end vs the real duration). A set that does not fit is
//    discarded rather than used to drive a highlight that has drifted.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import '../core/strings.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:audio_service/audio_service.dart' as audio;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../core/settings.dart';
import 'content.dart';
import '../ui/mushaf_pagination.dart' show MushafLayout;

/// The app's own logo, as a file the platform notification can read.
///
/// The media card's large icon is built from the MediaItem's artUri, and the
/// audio_service plugin reads that as a real file (`BitmapFactory.decodeFile`)
/// or through the content resolver - an `asset://` URI is not readable there,
/// so the bundled PNG is copied into the app's own storage once, at startup,
/// before the first MediaItem is built.
///
/// Null when the copy could not be made. A notification with no logo is still
/// a notification: nothing else on it depends on this.
Uri? notificationArtUri;

/// Copies `assets/brand/app_icon.png` where the notification service can read
/// it. Idempotent: a second call with the same bytes writes nothing.
Future<void> prepareNotificationArt() async {
  try {
    final Directory dir = await getApplicationSupportDirectory();
    final File file = File('${dir.path}/notification-art.png');
    final ByteData data = await rootBundle.load('assets/brand/app_icon.png');
    final Uint8List bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (!file.existsSync() || file.lengthSync() != bytes.length) {
      await file.writeAsBytes(bytes, flush: true);
    }
    notificationArtUri = Uri.file(file.path);
  } catch (_) {
    notificationArtUri = null;
  }
}

/// One recitation offered by the reader. Every entry comes from the host that
/// publishes the audio and its per-verse timings together, so there is no
/// second audio source and no reciter that plays without a highlight.
class Recitation {
  const Recitation({
    required this.id,
    required this.name,
    required this.style,
    required this.base,
    this.filePattern = '{surah:03d}.mp3',
    this.hostCode = '',
  });

  /// The app's own catalogue id, which is also the name of the bundled timing
  /// map (`assets/timings/{id}.json`). It is deliberately not the host's id:
  /// the codes the app already stores are these, so a saved recitation choice
  /// survives a change of provider without a migration.
  final int id;
  final String name;
  final String style;

  /// The host folder its surah files live in.
  final String base;

  /// How a surah number becomes a file name: `{surah:03d}.mp3` means `001.mp3`.
  final String filePattern;

  /// The host's own name for this recitation, `reciter/riwayah`. The API host
  /// in [base] answers every request with a 301 to the CDN path built from it,
  /// so the player asks the CDN directly and no redirect has to be trusted:
  /// a client that does not follow redirects would otherwise play silence for
  /// every surah and say nothing about it. Verified 25 Dec 2026: 301 from
  /// server7/11/12 to `cdn.mp3quran.net/audio/<hostCode>/001.mp3`, and the CDN
  /// answers 200 `audio/mpeg`.
  final String hostCode;

  /// The CDN folder, when the catalogue names one. Empty means [base] is used
  /// as it stands.
  String get _cdnBase =>
      hostCode.isEmpty ? '' : 'https://cdn.mp3quran.net/audio/$hostCode/';

  String urlFor(int surah) {
    final String name = filePattern.replaceFirst(
      '{surah:03d}',
      surah.toString().padLeft(3, '0'),
    );
    final String root = _cdnBase.isEmpty ? base : _cdnBase;
    return '$root$name';
  }

  String get code => 'qc-$id';

  /// True for every offered recitation: the timings ship with the app.
  bool get highlightAvailable => true;

  String get label => style.isEmpty ? name : '$name | $style';
}

class AyahTiming {
  const AyahTiming(this.ayah, this.startMs, this.endMs);
  final int ayah;
  final int startMs;
  final int endMs;
}

class RecitationCatalogue {
  RecitationCatalogue._();
  static final RecitationCatalogue instance = RecitationCatalogue._();
  List<Recitation> all = const [];

  Future<void> load() async {
    final raw = await rootBundle.loadString('assets/recitations.json');
    final doc = jsonDecode(raw) as Map<String, dynamic>;
    final list = (doc['recitations'] ?? const <dynamic>[]) as List<dynamic>;
    all = list
        .map((e) {
          final m = e as Map<String, dynamic>;
          return Recitation(
            id: (m['id'] as num).toInt(),
            name: (m['name'] ?? '') as String,
            style: (m['style'] ?? '') as String,
            base: (m['audio_base'] ?? m['base'] ?? '') as String,
            filePattern: (m['audio_files'] ?? '{surah:03d}.mp3') as String,
            hostCode: (m['code'] ?? '') as String,
          );
        })
        .toList(growable: false);
  }

  /// Every recitation is offered: the list is exactly the set the timing host
  /// publishes, so there is no second tier to hide.
  List<Recitation> get complete => all;

  Recitation? byId(int id) {
    for (final Recitation r in all) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// The saved reciter if it is still offered, else the first one. A stored
  /// code can never point at a recitation the list no longer shows.
  String? resolveSavedCode(String? saved) {
    if (all.isEmpty) return null;
    for (final Recitation r in all) {
      if (r.code == saved) return saved;
    }
    return all.first.code;
  }

  Recitation? byCode(String? code) {
    if (code == null) return null;
    for (final Recitation r in all) {
      if (r.code == code) return r;
    }
    return null;
  }
}

/// Where a surah's audio comes from, and the timings that belong to it.
///
/// The two must come from the same host: a timing map applied to a different
/// file drifts against the words, which is worse than no highlight at all. For
/// a mapped reciter this is quran.com's chapter recitation, which publishes the
/// file and its per-verse timestamps together. For every other reciter it is
/// mp3quran's audio and no timings.
class SurahSource {
  const SurahSource(this.url, this.timings);
  final String url;
  final List<AyahTiming>? timings;
}

/// Reads the timing map that ships with the app.
///
/// Nothing is fetched at play time. A highlight that depends on a request
/// succeeding when a man presses play is a highlight that fails on a train, and
/// a failure that was cached for the rest of the session besides. The map is
/// the host's own timestamps for the host's own file, bundled per recitation.
class TimingRepository {
  TimingRepository._();
  static final TimingRepository instance = TimingRepository._();

  final Map<String, List<AyahTiming>?> _memory = {};

  Future<SurahSource> sourceFor(Recitation rec, int surah) async {
    final String key = '${rec.id}:$surah';
    final List<AyahTiming>? cached = _memory[key];
    if (cached != null) return SurahSource(rec.urlFor(surah), cached);
    try {
      final String raw = await rootBundle.loadString(
        'assets/timings/${rec.id}.json',
      );
      final Map<String, dynamic> doc = jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, dynamic> surahs =
          (doc['surahs'] ?? const <String, dynamic>{}) as Map<String, dynamic>;
      final List<dynamic>? rows = surahs['$surah'] as List<dynamic>?;
      if (rows == null || rows.isEmpty)
        return SurahSource(rec.urlFor(surah), null);
      // Each row names its own ayah: [ayah, start_ms, end_ms]. Never the
      // entry's position - the maps carry an ayah 0 for the basmalah on most
      // surahs (and on far fewer for some recitations), and a handful repeat
      // an ayah, so position and ayah number are two different things and the
      // drift differs per recitation. A row outside the surah is dropped and
      // a repeated ayah is kept: the highlight follows the ayah number.
      //
      // Ayah 0 is kept, not dropped (owner's fix, 30 December): it is the
      // basmala the file actually plays before ayah 1, and dropping it left
      // that stretch of audio playing with nothing highlighted. It is a
      // timing window like any other; the reader lights the basmala line for
      // it and ayah 1 takes over when its own window starts.
      final int ayahCount = await _ayahCountOf(surah);
      final List<AyahTiming> out = <AyahTiming>[];
      for (int i = 0; i < rows.length; i++) {
        final List<dynamic> row = rows[i] as List<dynamic>;
        if (row.length < 3) continue;
        final int ayah = (row[0] as num).toInt();
        if (ayah < 0 || (ayahCount > 0 && ayah > ayahCount)) continue;
        out.add(
          AyahTiming(ayah, (row[1] as num).toInt(), (row[2] as num).toInt()),
        );
      }
      // The highlight scan walks the list in order and takes the first window
      // that holds the position, so the list has to be in time order: a map
      // that lists an ayah out of place would otherwise light the wrong words.
      out.sort((AyahTiming a, AyahTiming b) => a.startMs.compareTo(b.startMs));
      if (out.isEmpty) return SurahSource(rec.urlFor(surah), null);
      _memory[key] = out;
      return SurahSource(rec.urlFor(surah), out);
    } catch (_) {
      // No bundled map for this recitation and surah: the audio still plays,
      // and the reader says so rather than pretending.
      return SurahSource(rec.urlFor(surah), null);
    }
  }

  /// How many ayahs a surah has, from the bundled mushaf database.
  ///
  /// It comes from the text, not from the timing map: a map that names an ayah
  /// the surah does not have is the thing being filtered out, so it cannot be
  /// the thing that decides the range.
  Map<int, int>? _ayahCounts;
  Future<int> _ayahCountOf(int surah) async {
    if (_ayahCounts == null) {
      try {
        final List<Surah> rows = await Content.instance.surahs();
        _ayahCounts = <int, int>{
          for (final Surah s in rows) s.number: s.ayahCount,
        };
      } catch (_) {
        _ayahCounts = <int, int>{};
      }
    }
    return _ayahCounts![surah] ?? 0;
  }

  /// The surahs whose timings ship with the app for this recitation.
  Future<Set<int>> bundledSurahs(int id) async {
    try {
      final String raw = await rootBundle.loadString('assets/timings/$id.json');
      final Map<String, dynamic> doc = jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, dynamic> surahs =
          (doc['surahs'] ?? const <String, dynamic>{}) as Map<String, dynamic>;
      return surahs.keys.map(int.parse).toSet();
    } catch (_) {
      return <int>{};
    }
  }

  /// True when the map plausibly belongs to this audio file.
  ///
  /// A map that ends BEFORE the file is a tail - a closing du'a, a silence, the
  /// publisher's own outro - not a mismatch: the words are all in the right
  /// place and only the last window needs stretching. The owner's fix of
  /// 30 December: those maps used to be thrown away, so five reciter/surah
  /// pairs played with no highlight at all and said nothing about why. Only a
  /// map that runs meaningfully PAST the audio is wrong, because then the words
  /// themselves are ahead of the sound.
  bool fitsAudio(List<AyahTiming> timings, Duration? duration) {
    if (duration == null || duration == Duration.zero) return true;
    if (timings.isEmpty) return true;
    final last = _lastEndMs(timings) / 1000.0;
    final real = duration.inMilliseconds / 1000.0;
    final tolerance = real * 0.02 + 3;
    return last - real <= tolerance;
  }

  /// The end of the last window in the map, whichever row carries it.
  static int _lastEndMs(List<AyahTiming> timings) {
    int end = 0;
    for (final AyahTiming t in timings) {
      if (t.endMs > end) end = t.endMs;
    }
    return end;
  }

  /// Stretches the final window to the real length of the file.
  ///
  /// The tail after the last verse is part of the recitation's own file: with
  /// the map kept, the highlight would sit on the last ayah anyway, but the
  /// bar's own progress would stop dead at the map's end. Stretching the last
  /// window keeps the highlight on the final ayah and the bar moving through
  /// the tail. Only ever lengthens, and only when the file is longer than the
  /// map.
  List<AyahTiming> clampedToAudio(List<AyahTiming> timings, Duration duration) {
    if (timings.isEmpty) return timings;
    final int real = duration.inMilliseconds;
    if (real <= 0) return timings;
    int idx = 0;
    for (int i = 0; i < timings.length; i++) {
      if (timings[i].endMs > timings[idx].endMs) idx = i;
    }
    if (timings[idx].endMs >= real) return timings;
    final List<AyahTiming> out = List<AyahTiming>.of(timings);
    out[idx] = AyahTiming(
      timings[idx].ayah,
      timings[idx].startMs,
      real,
    );
    return out;
  }

  void forget(Recitation rec, int surah) => _memory.remove('${rec.id}:$surah');

  /// The surahs whose timings ship with this recitation. All 114 for every
  /// offered recitation, so the app can say so before anything plays.
  Future<Set<int>> cachedSurahs(String code) async {
    final Recitation? rec = RecitationCatalogue.instance.byCode(code);
    if (rec == null) return <int>{};
    return bundledSurahs(rec.id);
  }

  /// The bundled map for one recitation and surah, for tests.
  @visibleForTesting
  List<AyahTiming>? debugTimings(Recitation rec, int surah) =>
      _memory['${rec.id}:$surah'];
}

class AudioService extends ChangeNotifier {
  AudioService._() {
    _listen();
  }
  static final AudioService instance = AudioService._();

  /// The surah a reader has just chosen in the recitation flow and has not
  /// opened yet. The picker sets it and the reader takes it, once: the flow
  /// ends on the page that holds the surah's first ayah, so choosing a surah
  /// never leaves him hunting for it while the recitation runs ahead.
  final ValueNotifier<int?> followRequest = ValueNotifier<int?>(null);

  AudioPlayer player = AudioPlayer();

  /// The highlight is driven from this stream, so it is subscribed from the
  /// start rather than only from [bind]: when the background audio service
  /// fails to start, bind never runs and the recitation still plays, and the
  /// highlight used to freeze because nothing was listening to the position.
  void _listen() {
    _posSub?.cancel();
    _posSub = player.positionStream.listen(_onPosition);
    // The length of the file is a fact the bar needs on its own: without this
    // the total only ever refreshed if a timing map happened to be verified.
    _lenSub?.cancel();
    _lenSub = player.durationStream.listen((_) => notifyListeners());
    // The player's own state, not the last command we sent it. The play/pause
    // control reads `isPlaying`, and a control that shows what we asked for
    // rather than what the player is doing hangs on the old glyph while the
    // sound has already changed - which is what the owner saw on the phone.
    // Subscribed here rather than in bind(): bind only runs when the
    // background service starts, and the control has to be right even when it
    // does not.
    _stateSub?.cancel();
    _stateSub = player.playerStateStream.listen((PlayerState st) {
      if (st.playing) {
        _startTicker();
      } else {
        _stopTicker();
      }
      if (st.playing && loading) loading = false;
      // The player has caught up with the tap: the intent has done its job and
      // the control goes back to reporting the player's own state.
      if (_intent != null && st.playing == _intent) _intent = null;
      notifyListeners();
    });
  }

  /// Why the background service is not running, when it is not. Empty when it
  /// started.
  String backgroundError = '';

  Recitation? recitation;
  int? surah;
  String surahName = '';
  List<AyahTiming>? timings;
  bool timingsFailed = false;
  int? currentAyah;
  bool loading = false;
  String? error;
  bool repeatAyah = false;

  /// True when the timing map in hand has been checked against the real length
  /// of the file that is playing. False means "installed, not yet verified" -
  /// the map is in use, but the guard that stops a map being applied to the
  /// wrong file has not had a length to check it against yet.
  bool _timingsVerified = false;
  bool get timingsVerified => _timingsVerified;

  /// Where the highlight stands for the recitation playing now, in the three
  /// states the sources page shows.
  String get timingsState {
    if (timings == null || timings!.isEmpty)
      return timingsFailed ? 'failed' : 'none';
    // A map that stops before the surah does is a partial map, and saying
    // "verified" about it would claim the last ayahs highlight when they
    // cannot. The count is the map's own last ayah against the surah's length.
    if (_coverageAyah != null &&
        _surahAyahs != null &&
        _coverageAyah! < _surahAyahs!) {
      return 'partial';
    }
    return _timingsVerified ? 'verified' : 'unverified';
  }

  /// The last ayah the installed map covers, and the surah's own length, so the
  /// page can say "partial" instead of implying the whole surah highlights.
  int? _coverageAyah;
  int? _surahAyahs;

  void noteCoverage({required int lastAyah, required int surahAyahs}) {
    _coverageAyah = lastAyah;
    _surahAyahs = surahAyahs;
  }

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  /// Length reports from the player. Separate from [_durSub], which the
  /// timing guard owns and cancels as soon as it has judged a map.
  StreamSubscription<Duration?>? _lenSub;
  StreamSubscription<PlayerState>? _stateSub;
  /// The last position the UI was told about, so the elapsed label and the
  /// slider repaint a few times a second instead of never.
  Duration _lastNotified = Duration.zero;
  IqraAudioHandler? handler;

  /// Take the player the background handler owns, so the notification and the
  /// in-app controls drive one instance.
  void bind(IqraAudioHandler h) {
    handler = h;
    player = h.player;
    _listen();
    player.playerStateStream.listen((_) => notifyListeners());
  }

  AudioService() {
    _posSub = player.positionStream.listen(_onPosition);
    player.playerStateStream.listen((_) => notifyListeners());
  }

  /// What the last tap asked for, held until the player reports back. The
  /// control reads this first, so the icon flips in the frame of the tap rather
  /// than whenever the platform gets round to answering - which is what made
  /// the buttons read as وهمي: pressed and nothing moved for a beat.
  bool? _intent;
  Timer? _intentGuard;

  bool get isPlaying => _intent ?? _playing;

  /// Test-only override of [isPlaying]. The highlight and the reader-follow
  /// rule both key off the player's real state, and there is no platform player
  /// in a headless test - so a test that needs the playing case sets it here
  /// rather than the guard being weakened for everyone. Production reads
  /// `player.playing`, always.
  bool? _debugPlaying;
  bool get _playing => _debugPlaying ?? player.playing;

  /// The harness's pinned state, or null when the real player is the source.
  /// Production must leave this null: see [stopAndClear].
  @visibleForTesting
  bool? get debugPlayingPin => _debugPlaying;

  @visibleForTesting
  void debugSetPlaying(bool? v) {
    _debugPlaying = v;
    // The intent is what the surfaces read first (isPlaying => _intent ??
    // _playing), so a harness that only sets the debug flag reports "paused"
    // to the page and the band and the bar both hide. Set both: this hook
    // exists to put the player in the state a real play would.
    _intent = v;
    notifyListeners();
  }
  /// Set only by [debugPosition]: a headless test has no stream to play, and
  /// the compact bar's elapsed/total readout reads this.
  Duration? _debugPosition;
  Duration get position => _debugPosition ?? player.position;
  Duration? get duration => player.duration;
  bool get hasHighlight => timings != null && timings!.isNotEmpty;

  /// Resolves a surah's timing map before anyone taps play, so the first tap
  /// does not pay for it. Measured on this box: the first resolve in a process
  /// costs 48 ms, the next surah 12 ms, the one after 1 ms, and a warm resolve
  /// 70 microseconds - so this moves the only UI-isolate cost off the tap.
  /// It touches nothing on the player: no stream, no session, no bytes.
  Future<void> warm(Recitation rec, int surahNo) async {
    try {
      await TimingRepository.instance.sourceFor(rec, surahNo);
    } catch (_) {
      // Warming is an optimisation: a failure here must not surface anywhere.
    }
  }

  Future<void> play({
    required Recitation rec,
    required int surahNo,
    required String name,
    required int ayahCount,
    int startAyah = 1,
  }) async {
    loading = true;
    error = null;
    timingsFailed = false;
    notifyListeners();
    try {
      recitation = rec;
      surah = surahNo;
      surahName = name;
      final SurahSource source = await TimingRepository.instance.sourceFor(
        rec,
        surahNo,
      );
      timings = source.timings;
      timingsFailed =
          rec.highlightAvailable && (timings == null || timings!.isEmpty);
      // What the map covers against what the surah actually has, so the
      // sources page can say "partial" instead of promising a highlight on
      // ayahs the map never reaches.
      noteCoverage(
        lastAyah: timings == null || timings!.isEmpty ? 0 : timings!.last.ayah,
        surahAyahs: ayahCount,
      );

      await player.setUrl(source.url);
      _timingsVerified = false;
      _checkTimings(rec, surahNo);
      if (hasHighlight) {
        // Where the recitation enters the surah:
        // - from the surah's first ayah: at the surah's OWN basmala window
        //   (ayah 0 in this reciter's map), so the basmala is heard and it is
        //   this surah's, never another one's;
        // - from anywhere else: at that ayah, with no basmala at all;
        // - a map with no ayah 0: the file's own opening, which is the
        //   basmala when the reciter recorded one.
        final int want = startAyah <= 1 ? 0 : startAyah;
        final AyahTiming? t = timings!.cast<AyahTiming?>().firstWhere(
              (AyahTiming? e) => e!.ayah == want,
              orElse: () => startAyah <= 1 ? null : timings!.first,
            );
        if (t != null) {
          await player.seek(Duration(milliseconds: t.startMs));
        }
      }
      await player.setSpeed(Settings_speed);
      // Not awaited: just_audio's play() future completes when playback ENDS,
      // so awaiting it kept `loading` true for the whole surah - a spinner
      // that never resolved - and held the notification until the end.
      unawaited(player.play());
      loading = false;
      notifyListeners();
      handler?.nowPlaying(surah: surahName, reciter: rec.name);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Verifies the map against the file's real length. setUrl returns before the
  /// stream has reported that length, so the first check usually has nothing to
  /// judge with: the map is kept and marked unverified, and the check runs again
  /// when the player reports a length. A map that then disagrees is dropped -
  /// that is the case this guard exists for, and it is not skipped.
  void _checkTimings(
    Recitation rec,
    int surahNo, {
    Duration? durationOverride,
  }) {
    final List<AyahTiming>? map = timings;
    if (map == null || map.isEmpty) return;
    final Duration? d = durationOverride ?? player.duration;
    if (d == null || d == Duration.zero) {
      _durSub?.cancel();
      _durSub = player.durationStream.listen((Duration? later) {
        if (later == null || later == Duration.zero) return;
        _durSub?.cancel();
        if (timings == null) return;
        if (TimingRepository.instance.fitsAudio(timings!, later)) {
          timings = TimingRepository.instance.clampedToAudio(timings!, later);
          _timingsVerified = true;
        } else {
          TimingRepository.instance.forget(rec, surahNo);
          timings = null;
          timingsFailed = true;
          _timingsVerified = false;
        }
        notifyListeners();
      });
      return;
    }
    if (TimingRepository.instance.fitsAudio(map, d)) {
      timings = TimingRepository.instance.clampedToAudio(map, d);
      _timingsVerified = true;
    } else {
      TimingRepository.instance.forget(rec, surahNo);
      timings = null;
      timingsFailed = true;
      _timingsVerified = false;
    }
  }

  /// Runs the guard with a length supplied by the test, because the real player
  /// has no platform here to report one.
  @visibleForTesting
  void debugCheckTimings(Recitation rec, int surahNo, Duration? d) =>
      _checkTimings(rec, surahNo, durationOverride: d);

  double Settings_speed = 1.0;

  /// The playback speed in use, for the bar to show.
  double get speed => Settings_speed;

  Future<void> toggle() async {
    final bool want = !isPlaying;
    // Flip first, reconcile behind: the tap changes the icon in its own frame.
    _intent = want;
    error = null;
    notifyListeners();
    try {
      if (want) {
        // Not awaited: just_audio's play() completes when playback ends.
        unawaited(player.play());
        // And a guard behind it: if the player never reports back, the icon
        // must not stay pressed on something that never started. Two seconds
        // is longer than any real start and short enough that he is not left
        // looking at a lie.
        _intentGuard?.cancel();
        _intentGuard = Timer(const Duration(seconds: 2), () {
          if (_intent == true && !player.playing) {
            _intent = null;
            error = Tr.t('تعذّر تشغيل التلاوة');
            notifyListeners();
          }
        });
      } else {
        await player.pause();
      }
    } catch (e) {
      // The call failed, so the icon goes back rather than staying pressed on
      // something that never started, and the failure is stated.
      _intent = null;
      error = 'تعذّر تشغيل التلاوة';
      notifyListeners();
    }
  }

  Future<void> stop() async {
    // The state goes first and the platform call after: the bar drops the ayah
    // the moment he taps stop instead of when the player answers, and a
    // harness with no platform player behind it can still see a stop happen.
    _intent = false;
    _durSub?.cancel();
    currentAyah = null;
    notifyListeners();
    await player.stop();
  }

  /// Stops and forgets: the recitation goes with the screen that started it.
  ///
  /// He left the reader and the recitation kept playing, with the bar on the
  /// Qur'an tab the only way to reach it - «بيفضل شغال وبفضل ادور هو فين».
  /// Playback belongs to the reader, so leaving it clears the state as well as
  /// stopping the player: a bar that says something is playing when the screen
  /// that owns it is gone is the other half of the same defect.
  Future<void> stopAndClear() async {
    // The state is cleared before the platform call, not after it: the stop is
    // awaited, and anything that opened the reader and started playing during
    // that await would otherwise have its new state wiped by this method
    // returning late. Clear first, then stop.
    // No opinion, not "stopped": the intent is what the surfaces read first
    // (isPlaying => _intent ?? _playing), and a hard false here would tell a
    // player that has been started again since - by the next open of the
    // reader, or by a headless harness - that nothing is playing.
    _intent = null;
    // The harness's own override is DROPPED, not set to false.
    //
    // This line used to write `_debugPlaying = false`, and `_playing` reads
    // `_debugPlaying ?? player.playing` - so once the reader had been left
    // once, this field was non-null for the rest of the process and every
    // later recitation read "not playing" no matter what the player did. The
    // ayah index is computed only while `_playing` is true, so the second
    // recitation of a session never lit an ayah and never moved the bar: the
    // transport answered the tap and the player sat still. His words on 29
    // December: «المشغل يستجيب ولكن المشغل شبه معلق» and «الآيات لا تظلل».
    // Dropping the override leaves production reading the real player - which
    // `stop()` has just stopped, so the bar still comes back not playing - and
    // leaves a harness free to pin the state again for the next case.
    _debugPlaying = null;
    _durSub?.cancel();
    currentAyah = null;
    recitation = null;
    surah = null;
    surahName = '';
    timings = null;
    notifyListeners();
    try {
      await player.stop();
    } catch (_) {
      // No platform (a test host): the state above is still the answer.
    }
  }

  Future<void> seekToAyah(int ayah) async {
    if (!hasHighlight) return;
    final t = timings!.firstWhere(
      (e) => e.ayah == ayah,
      orElse: () => timings!.first,
    );
    await player.seek(Duration(milliseconds: t.startMs));
    currentAyah = ayah;
    notifyListeners();
  }

  /// Where the recitation is inside the ayah it is on: elapsed and total, or
  /// null when there is no timing map to read either from. The compact bar
  /// shows this and nothing else in its free space - information, not another
  /// control - and shows nothing at all rather than a zero or a placeholder
  /// while the map is still loading.
  ({Duration elapsed, Duration total})? get ayahProgress {
    final int? a = currentAyah;
    final List<AyahTiming>? ts = timings;
    if (a == null || ts == null) return null;
    final int i = ts.indexWhere((AyahTiming e) => e.ayah == a);
    if (i < 0) return null;
    // The map carries the ayah's own end. Reading the next entry's start
    // instead gave a zero-length ayah wherever the next entry overlapped it -
    // the bar read «0:49 / 0:00» on page 42.
    final int start = ts[i].startMs;
    final int end = ts[i].endMs;
    if (end <= start) return null;
    final int pos = position.inMilliseconds;
    // A window the recitation has already left is not a clock: it printed
    // «0:06 / 0:06» for a surah the audio had moved past.
    if (pos >= end) return null;
    final int elapsed = (pos - start).clamp(0, end - start);
    return (
      elapsed: Duration(milliseconds: elapsed),
      total: Duration(milliseconds: end - start),
    );
  }

  Future<void> nextAyah() async {
    final a = currentAyah;
    if (a == null || !hasHighlight) return;
    final i = timings!.indexWhere((e) => e.ayah == a);
    if (i >= 0 && i + 1 < timings!.length)
      await seekToAyah(timings![i + 1].ayah);
  }

  Future<void> prevAyah() async {
    final a = currentAyah;
    if (a == null || !hasHighlight) return;
    final i = timings!.indexWhere((e) => e.ayah == a);
    if (i > 0) await seekToAyah(timings![i - 1].ayah);
  }

  Future<void> setSpeed(double v) async {
    Settings_speed = v;
    await player.setSpeed(v);
    notifyListeners();
  }

  /// A second look at the position while the file plays.
  ///
  /// The platform player reports its position about every 200 ms, so the mark
  /// could sit up to a fifth of a second behind the voice, and worse when a
  /// report landed against the bar's own throttle. The owner hears that as the
  /// mark not landing on the page exactly («الصوت مش بينزل على الصفحة
  /// بالظبط»). Nothing here changes what the mark is computed from - the
  /// player's own position against the per-ayah timings - it just asks more
  /// often. Four times a second is below what the eye catches on a page.
  ///
  /// Idempotent: [_applyAyah] only moves the mark when the ayah it computes
  /// differs from the one on screen, so a tick that changes nothing costs a
  /// walk over the timing map and no rebuild.
  Timer? _ticker;

  void _startTicker() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (Timer _) {
      if (!_playing || !hasHighlight) return;
      _applyAyah(position);
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onPosition(Duration pos) {
    // The bar and the elapsed label read the position, not the ayah, so they
    // are told about it whether or not there is a timing map to highlight
    // with. Throttled, because the player reports four times a second and a
    // whole page rebuild for each of them is waste.
    if ((pos - _lastNotified).abs() >= const Duration(milliseconds: 200) ||
        pos < _lastNotified) {
      _lastNotified = pos;
      notifyListeners();
    }
    // A stopped or paused player reports a position that is not a place in the
    // recitation: on stop it reports zero, which the index computation would
    // read as the surah's first ayah and re-light it. The highlight only moves
    // while the player is playing.
    _applyAyah(pos);
  }

  /// The ayah the given position falls in, applied to the highlight.
  ///
  /// Split out of [_onPosition] so the ticker above can ask the same question
  /// between the player's own reports without duplicating the index
  /// computation - one rule, one place, whether the position came from the
  /// stream or from the ticker.
  void _applyAyah(Duration pos) {
    if (!hasHighlight || !_playing) return;
    final ms = pos.inMilliseconds;
    int? found;
    for (final t in timings!) {
      if (ms >= t.startMs && ms < t.endMs) {
        found = t.ayah;
        break;
      }
    }
    if (found != null && found != currentAyah) {
      final previous = currentAyah;
      currentAyah = found;
      // ayah repeat: when the window rolls over, come back
      if (repeatAyah && previous != null) {
        final t = timings!.firstWhere(
          (e) => e.ayah == previous,
          orElse: () => timings!.first,
        );
        player.seek(Duration(milliseconds: t.startMs));
        currentAyah = previous;
      }
      // The verse the recitation has reached is the verse he stopped at, and
      // the recitation now outlives the reader screen: the position is saved
      // here, where the ayah changes, so the home card and the next open are
      // right even if he never opens the reader again during this recitation.
      _saveRecitationPosition(found);
      notifyListeners();
    }
  }

  /// Saves the ayah the recitation is on, and the page that holds it.
  void _saveRecitationPosition(int ayah) {
    final int? s = surah;
    // Ayah 0 is the basmala window; saving it wrote ayah 0 into the reading
    // position and resumed the reader at the surah's first page.
    if (s == null || ayah < 1) return;
    final int page = MushafLayout.instance.ready
        ? MushafLayout.instance.pageOfAyah(s, ayah)
        : Settings.instance.lastPage;
    unawaited(Settings.instance.setReadingPosition(page, s, ayah));
  }

  void setRepeatAyah(bool v) {
    repeatAyah = v;
    notifyListeners();
  }

  // --- test hooks ---------------------------------------------------------
  // These exist so a headless test can exercise the real index computation and
  // the real highlight, which no player can be started for on this machine.
  // They install a timing set exactly as a fetch would, and feed a position
  // exactly as the player's position stream does.

  @visibleForTesting
  void debugInstallTimings({
    required Recitation rec,
    required int surahNo,
    required String name,
    required List<AyahTiming> parsed,
  }) {
    recitation = rec;
    surah = surahNo;
    surahName = name;
    timings = parsed;
    timingsFailed = false;
    _coverageAyah = parsed.isEmpty ? null : parsed.last.ayah;
    _surahAyahs = null;
    currentAyah = null;
    notifyListeners();
  }

  @visibleForTesting
  void debugPosition(Duration pos) {
    _debugPosition = pos;
    _onPosition(pos);
  }
}

// ---------------------------------------------------------------------------
// Background playback.
//
// The handler owns the single AudioPlayer; the in-app controls use the same
// instance through AudioService.instance.player, so the media notification,
// the lock screen and the app can never disagree about what is playing.
// Ayah skip buttons appear only when this recitation actually has timings;
// without timings there is nothing to skip to, and a dead button is worse
// than no button.
class IqraAudioHandler extends audio.BaseAudioHandler with audio.SeekHandler {
  IqraAudioHandler() {
    player.playbackEventStream.map(_state).pipe(playbackState);
  }

  final AudioPlayer player = AudioPlayer();

  audio.PlaybackState _state(PlaybackEvent event) => _stateNow();

  /// What the notification shows right now, read from the player itself.
  audio.PlaybackState _stateNow() {
    final hasAyahs = AudioService.instance.hasHighlight;
    final controls = <audio.MediaControl>[
      if (hasAyahs) audio.MediaControl.skipToPrevious,
      player.playing ? audio.MediaControl.pause : audio.MediaControl.play,
      if (hasAyahs) audio.MediaControl.skipToNext,
      // A stop he can reach without opening the app: the recitation now lives
      // past the reader screen, so the notification has to be able to end it
      // (owner, 31 December).
      audio.MediaControl.stop,
    ];
    return audio.PlaybackState(
      controls: controls,
      systemActions: const <audio.MediaAction>{audio.MediaAction.seek},
      androidCompactActionIndices: List<int>.generate(
        controls.length,
        (int i) => i,
      ),
      processingState: const <ProcessingState, audio.AudioProcessingState>{
        ProcessingState.idle: audio.AudioProcessingState.idle,
        ProcessingState.loading: audio.AudioProcessingState.loading,
        ProcessingState.buffering: audio.AudioProcessingState.buffering,
        ProcessingState.ready: audio.AudioProcessingState.ready,
        ProcessingState.completed: audio.AudioProcessingState.completed,
      }[player.processingState]!,
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
    );
  }

  /// The state the notification would show, for a headless test.
  @visibleForTesting
  audio.PlaybackState debugStateForTest() => _stateNow();

  void nowPlaying({required String surah, required String reciter}) {
    mediaItem.add(
      audio.MediaItem(
        id: surah,
        title: surah,
        artist: reciter,
        // The app's own name, on its own line under the surah and the reciter:
        // the media card's second line is the item's description, and it was
        // empty, so the card carried neither the app's name nor its logo.
        album: 'iqra',
        displayTitle: surah,
        displaySubtitle: 'iqra',
        displayDescription: reciter,
        // The large icon. Null when the copy failed, which leaves the card
        // exactly as it is today rather than breaking it.
        artUri: notificationArtUri,
        duration: player.duration,
      ),
    );
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() => AudioService.instance.nextAyah();

  @override
  Future<void> skipToPrevious() => AudioService.instance.prevAyah();

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }
}
