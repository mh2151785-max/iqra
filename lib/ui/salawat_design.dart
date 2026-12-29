// The salawat reminder: the card on the alerts screen and its own screen.
//
// The owner asked to see the shape, the place and the system before any of it
// was built - «محمد عايز يشوف الشكل والمكان والنظام قبل التنفيذ» - and then
// chose option A from the frames: its own section, with its own header, under
// the daily message. On 27 December he read the first build of it and said the
// two cards looked alike and the screen was not clear, so the card now says its
// state in its own colours and the screen is four cards, one subject each.
//
// The wording is the owner's: «صلِّ على النبي» over «اللهم صل على محمد وعلى آل
// محمد» in the notification, the Bukhari form on the screen, and the recording
// plays the bundled recording.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import '../data/notifications.dart';
import 'adhkar_page.dart' show dhikrSpan;
import 'widgets.dart';
import '../core/clock.dart';

/// The full form the owner named: the Bukhari wording, and its source under it.
const String kSalawatFull =
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ، وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى '
    'إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ '
    'بَارِكْ عَلَى مُحَمَّدٍ، وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى '
    'إِبْرَاهِيمَ، وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ';
const String kSalawatShort = 'اللهم صل على محمد وعلى آل محمد';
const String kSalawatSource = 'رواه البخاري ٣٣٧٠ ومسلم ٤٠٦';

/// One switch, one write, one reschedule: the schedule call replaces the whole
/// stored set, so the prayer alarms and the daily message have to be written
/// again with it or they are lost.
Future<void> applySalawat() async {
  await PrayerNotifications.instance.reschedule();
  await PrayerNotifications.instance.refreshArmed();
}

/// The next moment a reminder is due, from the times he set.
String? nextSalawatTime(Settings s, DateTime now) {
  final List<int> times = s.salawatTimes;
  if (times.isEmpty) return null;
  final int minute = now.hour * 60 + now.minute;
  for (final int t in times) {
    if (t > minute) return _clock(s, t);
  }
  return _clock(s, times.first);
}

String _clock(Settings s, int minutes) => fmtTime(
      DateTime(2026, 1, 1).add(Duration(minutes: minutes)),
      latin: s.latinDigits,
    );

/// The card: a name, its state, the switch, and one line of the form.
///
/// The two states are told apart by the card itself, not by the switch alone:
/// switched off, the name and the form are in the faint inks and there is no
/// status line at all - a faded card says "off" before the eye reaches the
/// switch. Switched on, the inks are full and the state line carries the facts:
/// how many times, and when the next one is.
class SalawatCard extends StatelessWidget {
  const SalawatCard({super.key, this.showPreview = false});

  /// Whether the card carries the recording's own play button. The alerts page
  /// shows it, because that is where the reminder is switched on and where the
  /// owner asked to hear the sound; the settings page has its own button.
  final bool showPreview;

  @override
  Widget build(BuildContext context) {
    // The card listens to the settings itself: the switch writes and notifies,
    // and a card that only read the value at build time kept showing the state
    // it was first drawn with.
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (BuildContext context, Widget? _) => _card(context),
    );
  }

  Widget _card(BuildContext context) {
    final IqraPalette p = context.midad;
    final Settings s = Settings.instance;
    final bool on = s.salawatEnabled;
    final int set = s.salawatTimes.length;
    final String? next = nextSalawatTime(s, appNow());
    return IqraCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SalawatSettingsPage()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      Tr.t('الصلاة على النبي'),
                      style: IqraPair.title(context)?.copyWith(
                        color: on ? p.ink : p.inkTertiary,
                      ),
                    ),
                    if (on) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        set == 0
                            ? Tr.t('مُفعَّلة · لم تُحدَّد المواعيد')
                            : Tr.t('مُفعَّلة · {n} مواعيد', <String, String>{
                                'n': s.n(set),
                              }),
                        style: IqraPair.line(
                          context,
                          set == 0 ? p.warning : p.inkSecondary,
                        ),
                      ),
                      if (next != null)
                        Text(
                          Tr.t('التالي: {t}', <String, String>{'t': next}),
                          style: IqraPair.line(context, p.inkTertiary),
                        ),
                    ],
                  ],
                ),
              ),
              if (showPreview)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: SalawatPreviewButton(),
                ),
              Switch.adaptive(
                value: on,
                onChanged: (bool v) async {
                  await s.setSalawatEnabled(v);
                  await applySalawat();
                },
              ),
            ],
          ),
          const SizedBox(height: IqraSpace.s2),
          Text(
            kSalawatShort,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: 19,
              height: 1.9,
              color: on ? p.inkSecondary : p.inkTertiary,
            ),
          ),
          // The way in, said in words. The whole card opens the same screen,
          // but a card that only looks like a card hides its own door - the
          // original build prints the door, and he found it there.
          const SizedBox(height: IqraSpace.s2),
          Text(
            Tr.t('المواعيد والإعدادات'),
            style: IqraPair.line(context, p.accent),
          ),
        ],
      ),
    );
  }
}

/// The section: its own header, under the daily message.
class SalawatSection extends StatelessWidget {
  const SalawatSection({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(Tr.t('الصلاة على النبي')),
          // No play button on the card. He circled it on 29 December: «المشغل
          // يجب أن يكون بداخل إعداد هذه البطاقة كما هو بالداخل وليس بالخارج»
          // - the control lives inside the card's own settings screen, which
          // is where the recording is chosen and heard; on the alerts page the
          // card carries the switch and the door, as the shipped app has it.
          const SalawatCard(),
        ],
      );
}

/// The screen: four cards, one subject each - the count, the times, the sound,
/// and the form with its source.
class SalawatSettingsPage extends StatefulWidget {
  const SalawatSettingsPage({super.key});

  @override
  State<SalawatSettingsPage> createState() => _SalawatSettingsPageState();
}

class _SalawatSettingsPageState extends State<SalawatSettingsPage> {
  /// Whether the preview is sounding right now. The button used to be a
  /// one-way play: it started the recording and there was no way to stop it
  /// except pulling the shade down and killing the notification, which is how
  /// he found it. The platform already knows - `adhanPlaying` is the same state
  /// the adhan preview row reads - so this mirrors it while the sound is on.
  bool _previewing = false;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _togglePreview() async {
    const MethodChannel ch = MethodChannel('app.iqra/notifications');
    if (_previewing) {
      _poll?.cancel();
      setState(() => _previewing = false);
      try {
        await ch.invokeMethod<void>('stopAdhan');
      } catch (_) {}
      return;
    }
    setState(() => _previewing = true);
    try {
      await ch.invokeMethod<void>('previewSalawat');
    } catch (_) {
      // A device that cannot play it still keeps the switch: the reminder is
      // the notification, the sound is extra.
      if (mounted) setState(() => _previewing = false);
      return;
    }
    // The recording ends on its own; ask the platform rather than guessing a
    // length, so the button goes back to «اسمع الصوت» when the sound stops.
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 400), (Timer t) async {
      bool playing = false;
      try {
        playing = (await ch.invokeMethod<bool>('adhanPlaying')) ?? false;
      } catch (_) {}
      if (!playing) {
        t.cancel();
        if (mounted) setState(() => _previewing = false);
      }
    });
  }

  Future<void> _pick() async {
    final Settings s = Settings.instance;
    final TimeOfDay? t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (t == null) return;
    await s.addSalawatTime(t.hour * 60 + t.minute);
    await applySalawat();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final IqraPalette p = context.midad;
    final Settings s = Settings.instance;
    final List<int> times = s.salawatTimes;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('الصلاة على النبي'))),
      body: ListView(
        padding: const EdgeInsets.all(IqraSpace.s5),
        children: <Widget>[
          // 1. how many times a day
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  Tr.t('عدد المرات في اليوم'),
                  style: IqraPair.title(context),
                ),
                const SizedBox(height: IqraSpace.s3),
                Row(
                  children: <Widget>[
                    for (int i = 1; i <= 5; i++) ...<Widget>[
                      if (i > 1) const SizedBox(width: IqraSpace.s2),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            await s.setSalawatPerDay(i);
                            if (mounted) setState(() {});
                          },
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: i == s.salawatPerDay
                                  ? p.accent
                                  : p.surfaceSunken,
                              borderRadius:
                                  BorderRadius.circular(IqraRadius.rSm),
                            ),
                            child: Text(
                              s.n(i),
                              style: tabular(
                                t.titleMedium!.copyWith(
                                  color: i == s.salawatPerDay
                                      ? p.onAccentContainer
                                      : p.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s3),
          // 2. the times
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(Tr.t('المواعيد'), style: IqraPair.title(context)),
                if (times.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      Tr.t('لم تُحدَّد المواعيد بعد'),
                      style: IqraPair.line(context, p.inkSecondary),
                    ),
                  ),
                for (int i = 0; i < times.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: IqraSpace.s2),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _clock(s, times[i]),
                            style: tabular(t.titleMedium!),
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            await s.removeSalawatTime(i);
                            await applySalawat();
                            if (mounted) setState(() {});
                          },
                          tooltip: Tr.t('احذف الموعد'),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: IqraSpace.s2),
                OutlinedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(Tr.t('حدِّد موعدًا')),
                ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s3),
          // 3. the sound
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(Tr.t('الصوت'), style: IqraPair.title(context)),
                const SizedBox(height: IqraSpace.s2),
                OutlinedButton.icon(
                  onPressed: _togglePreview,
                  icon: Icon(_previewing ? Icons.stop : Icons.play_arrow,
                      size: 18),
                  label: Text(
                      _previewing ? Tr.t('أوقف الصوت') : Tr.t('اسمع الصوت')),
                ),
                const SizedBox(height: IqraSpace.s2),
                Text(
                  Tr.t('أثناء أي مكالمة لا صوت، بل اهتزاز وإشعار.'),
                  style: IqraPair.line(context, p.inkSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s3),
          // 4. the form and its source
          IqraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  Tr.t('نص الصلاة على النبي'),
                  style: IqraPair.title(context),
                ),
                const SizedBox(height: IqraSpace.s3),
                // The commas are set in the interface face: the Hafs face draws
                // them as an ornate rosette, which reads as a dark disc in the
                // middle of the form.
                Text.rich(
                  dhikrSpan(
                    kSalawatFull,
                    TextStyle(
                      fontFamily: IqraFonts.mushaf,
                      fontSize: 21,
                      height: 2.0,
                      color: p.ink,
                    ),
                    punctuationStyle: TextStyle(
                      fontFamily: IqraFonts.ui,
                      fontSize: 21 * 0.66,
                      height: 3.0,
                      color: p.ink,
                    ),
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: IqraSpace.s3),
                Text(
                  kSalawatSource,
                  style: t.bodySmall?.copyWith(color: p.inkTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// The reminder's recording, heard from the card that switches it on. One
/// player: a second tap stops it, and a tap while the first is still in flight
/// does nothing rather than starting a second recording.
class SalawatPreviewButton extends StatefulWidget {
  const SalawatPreviewButton({super.key});

  @override
  State<SalawatPreviewButton> createState() => _SalawatPreviewButtonState();
}

class _SalawatPreviewButtonState extends State<SalawatPreviewButton> {
  static const MethodChannel _ch = MethodChannel('app.iqra/notifications');
  bool _playing = false;
  bool _starting = false;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      _poll?.cancel();
      setState(() => _playing = false);
      try {
        await _ch.invokeMethod<void>('stopAdhan');
      } catch (_) {}
      return;
    }
    if (_starting) return;
    _starting = true;
    setState(() => _playing = true);
    try {
      await _ch.invokeMethod<void>('previewSalawat');
    } catch (_) {
      _starting = false;
      if (mounted) setState(() => _playing = false);
      return;
    }
    _starting = false;
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 400), (Timer t) async {
      bool playing = false;
      try {
        playing = (await _ch.invokeMethod<bool>('adhanPlaying')) ?? false;
      } catch (_) {}
      if (!playing) {
        t.cancel();
        if (mounted) setState(() => _playing = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    return IconButton(
      tooltip: Tr.t(_playing ? 'إيقاف' : 'اسمع'),
      onPressed: _toggle,
      iconSize: 32,
      // A 56 dp target with the glyph at 32: the first one read as too small
      // and too close to the switch to look like a button.
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
      icon: Icon(
        _playing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
        color: _playing ? p.accent : p.inkTertiary,
      ),
    );
  }
}
