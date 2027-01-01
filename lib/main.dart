import 'dart:async';
// The app's bootstrap: settings, the theme, the launch gate.
//
// Arabic only, RTL throughout, Material 3 with the Midad theme.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:audio_service/audio_service.dart' as audio;
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:hijri/hijri_calendar.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'core/clock.dart';
import 'core/launch_state.dart';
import 'core/settings.dart';
import 'core/strings.dart';
import 'data/audio.dart';
import 'data/bookmarks.dart';
import 'data/content.dart';
import 'data/khatma.dart';
import 'data/notifications.dart';
import 'data/notes.dart';
import 'data/params_doc.dart';
import 'data/prayer.dart';
import 'ui/home_page.dart';
import 'data/update_check.dart';
import 'ui/entries.dart';
import 'ui/shell.dart';
import 'ui/splash_page.dart';
import 'ui/welcome_page.dart';
import 'ui/mushaf_pagination.dart';
import 'ui/quran_page.dart' show cacheSurahNames;
import 'core/time_zone.dart';
import 'data/hijri_date.dart';
import 'data/hijri_table.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web harness only: `?now=HH:MM` pins the app's clock to that minute of
  // today before anything reads it, so every screen can be photographed at a
  // chosen moment. The shipped app never carries this parameter.
  if (kIsWeb) {
    final String? nowParam = Uri.base.queryParameters['now'];
    final List<String> hm = nowParam?.split(':') ?? const <String>[];
    if (hm.length == 2) {
      final DateTime d = DateTime.now();
      pinAppClock(DateTime(d.year, d.month, d.day,
          int.tryParse(hm[0]) ?? 0, int.tryParse(hm[1]) ?? 0));
    }
  }
  SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  // One question, asked before anything else runs: did the last run end with the
  // task taken out of the recents? The launch gate needs the answer on its first
  // build, and the platform has it - it is the side that saw the removal.
  await LaunchState.load();

  if (HijriCalendar.supportedLocales.contains('ar')) {
    HijriCalendar.setLocal('ar');
  }
  try {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    // A call, another app taking the audio, or the headphones coming out: the
    // recitation pauses instead of playing on into nothing. Nothing was
    // listening to these two streams, so the player kept running through a
    // phone call (owner, 31 December).
    bool wasPlayingBeforeInterruption = false;
    session.interruptionEventStream.listen((AudioInterruptionEvent event) async {
      if (event.begin) {
        wasPlayingBeforeInterruption = AudioService.instance.isPlaying;
        if (wasPlayingBeforeInterruption) {
          await AudioService.instance.player.pause();
        }
        return;
      }
      // The interruption is over. Resume only the kind that was meant to be
      // temporary, and only if it was playing when it started: a permanent
      // loss of focus (another app took the audio for good) must not start
      // the recitation back up behind his back.
      final bool transient = event.type == AudioInterruptionType.pause ||
          event.type == AudioInterruptionType.duck;
      if (transient && wasPlayingBeforeInterruption) {
        // Through the player, not through the reader's own start path: the
        // recitation resumes exactly where it stopped.
        unawaited(AudioService.instance.player.play());
      }
      wasPlayingBeforeInterruption = false;
    });
    session.becomingNoisyEventStream.listen((_) {
      // Headphones unplugged: the sound must not move to the phone's speaker.
      if (AudioService.instance.isPlaying) {
        unawaited(AudioService.instance.player.pause());
      }
    });
    // The notification's logo has to exist as a file before the first
    // MediaItem is built, or the media card has no large icon at all.
    await prepareNotificationArt();
    final handler = await audio.AudioService.init(
      builder: IqraAudioHandler.new,
      config: const audio.AudioServiceConfig(
        androidNotificationChannelId: 'app.iqra.playback',
        androidNotificationChannelName: 'تلاوة',
        androidNotificationIcon: 'drawable/ic_notification',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
    AudioService.instance.bind(handler);
  } catch (e) {
    // Without the platform service the app still plays, but nothing shows the
    // recitation outside the app and there is no way to stop it from the shade.
    // Swallowing this is why a phone could play with no notification and
    // nothing to read about it.
    AudioService.instance.backgroundError = '$e';
  }
  // On a desktop build the mobile sqflite plugin does not exist; the same
  // databases open over FFI so the app runs there for real. On the web there
  // is no dart:io at all - touching Platform there throws before the first
  // frame - and sqflite has no implementation, so the same databases open over
  // IndexedDB through sqflite_common_ffi_web.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWebNoWebWorker;
  } else if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  initTimeZones();
  // Nothing here may hold the launch screen. Each step is awaited because the
  // screens read what it prepares, but a step that throws is caught and the app
  // still opens: a failure inside preparation used to leave the splash up for
  // ever, which is indistinguishable from a crash and gives the man nothing to
  // press.
  try {
    await Settings.instance.init();
  // The daily message's per-day cap is gone; a value stored by an earlier build
  // is dropped here so nothing downstream can read a setting the screen no
  // longer offers.
  await Settings.instance.dropDailyMessageCap();
  // The four windows became one switch; an install that had any of them on
  // keeps the verse on, and the old key goes away.
  await Settings.instance.migrateDailyMessageWindows();
    await HijriTable.instance.init();
    await HijriService.instance.init();
    // one request a day, off the main thread, silent on failure
    unawaited(HijriService.instance.refreshIfStale());
    await Content.instance.init();
    // The launch screen's verse is read from the mushaf database, so it is
    // fetched here, before the first frame, rather than typed into the screen.
    await SplashStyle.loadVerse();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await Khatma.instance.init();
    // A plan saved before the page range came from the printed mushaf is
    // repaired once, here, before any screen reads it.
    await Khatma.instance.migrateToPrintedBasis();
    // Once, after the page basis is settled: the plan is named in ajza from
    // where he stands, with his pages and dates left alone.
    await Khatma.instance.migrateToAjza();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    // A saved reciter that the catalogue no longer offers (88 recitations are
    // incomplete and hidden) falls back to an offered one, so a stored code can
    // never point at something the list does not show. The reading position is
    // untouched.
    final String? saved = Settings.instance.reciterCode;
    final String? resolved = RecitationCatalogue.instance.resolveSavedCode(
      saved,
    );
    if (resolved != saved) Settings.instance.reciterCode = resolved;
    await loadSurahNames();
    // the calculation parameters ship with the app; a newer document, if one is
    // ever hosted, replaces them. With no URL this is a no-op and silent.
    await ParamsService.instance.load();
    unawaited(ParamsService.instance.refresh());
    PrayerService.instance.start();

    // prayer alerts: real system alarms, re-scheduled every launch because the
    // times move day by day
    try {
      await PrayerNotifications.instance.init();
      // Ask once, on the first launch, because a permission nobody requested is
      // the same as a permission that was refused: nothing is ever scheduled
      // and the app can only report that it is not connected.
      // Ask whenever the permission is missing, not once in the app's life.
      // It was asked once and marked as asked, so a man who dismissed the
      // dialog - or installed before Android 13 and then upgraded - was never
      // asked again and had no route to the grant except the system settings.
      // Android itself stops showing the dialog after two refusals and answers
      // denied from then on, so this cannot nag: it either asks or is told no.
      if (!PrayerNotifications.instance.notificationsAllowed) {
        if (!Settings.instance.alertsAsked) {
          await Settings.instance.setAlertsAsked();
        }
        await PrayerNotifications.instance.requestPermissions();
        await PrayerNotifications.instance.refreshPermissions();
      }
      // Repair rather than replace: arm the window if the system holds less
      // than the app wrote down. This is what makes an update, a force-stop or
      // an OEM cleaner self-healing instead of silently fatal.
      await PrayerNotifications.instance.ensureArmed();
    } catch (_) {
      // without notification permission the app still shows the times
    }
  } catch (e, st) {
    // Record it where the diagnostics can show it, and open anyway.
    Content.instance.initError ??= 'startup: $e';
    debugPrint('iqra startup: $e\n$st');
  }

  runApp(const IqraApp());
  // The printed page index loads after the first frame: three queries and no
  // text measurement, but nothing that prepares the app may stand in front of
  // the launch screen.
  unawaited(_loadPageIndex());
}

/// Loads the printed mushaf's page index off the launch path.
Future<void> _loadPageIndex() async {
  try {
    await MushafLayout.instance.load();
  } catch (_) {
    // The reader loads it itself if this did not.
  }
}

class IqraApp extends StatefulWidget {
  const IqraApp({super.key});

  @override
  State<IqraApp> createState() => _IqraAppState();
}

class _IqraAppState extends State<IqraApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The first look at a new release happens when the app is opened, not only
    // when it comes back from the background (owner, 30 December: the card did
    // not appear quickly after 1.3.24 shipped). It runs after the first frame
    // so nothing on the launch path waits for a network answer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(UpdateCheck.instance.maybeCheck());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is the one moment we know the phone is in his
    // hand and the platform will answer: repair the chain here as well as at
    // launch, so a set the system cleared while the app was closed is restored
    // the next time he looks at it.
    // The place he stopped is written on a debounce so a page turn costs no
    // disk write; leaving the app is when that debt has to be paid, because a
    // frozen process never fires the timer.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(Settings.instance.flushPosition());
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(PrayerNotifications.instance.ensureArmed());
      // The check itself is throttled (a quarter of an hour for a good answer,
      // five minutes after a failure), so coming back to the app is the natural
      // moment to look again - and the moment the owner is looking at the
      // screen.
      unawaited(UpdateCheck.instance.maybeCheck());
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = Settings.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          title: Tr.t('iqra'),
          debugShowCheckedModeBanner: false,
          // The qibla screen turns its sensor off when a screen is pushed over
          // it; that is seen here, on the navigator the reader is pushed onto.
          navigatorObservers: <NavigatorObserver>[PlaceRoutes.root],
          theme: IqraTheme.light(tone: IqraPageTone.byName(settings.pageTone)),
          darkTheme: IqraTheme.dark(
            tone: IqraPageTone.byName(settings.pageTone),
          ),
          themeMode: settings.themeMode,
          // The app's locale, not the phone's. The strings table followed the
          // choice while the framework kept the device's locale, so anything
          // the framework formats itself - a numeric field's digits, a picker's
          // month, a selection menu - stayed Arabic on an English screen.
          locale: Locale(settings.language),
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // The chrome's direction follows the chosen language; the mushaf and
          // the adhkar put their own right-to-left direction around their text.
          builder: (context, child) => Directionality(
            textDirection: Tr.dir,
            child: child ?? const SizedBox.shrink(),
          ),
          // The gate that owns the launch screen. It used to be a private copy
          // here that went straight to the shell, so the splash the app draws
          // was never on screen: the owner opened the rebuilt build and the
          // launch screen simply was not there.
          home: const LaunchGate(),
        );
      },
    );
  }
}

