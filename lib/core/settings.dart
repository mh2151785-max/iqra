// Persisted user settings. Everything here survives a restart; nothing here
// leaves the device.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'format.dart';
import 'strings.dart';
import 'time_zone.dart';
import 'dart:async';

class City {
  const City(this.name, this.country, this.lat, this.lng, this.method);
  final String name;
  final String country;
  final double lat;
  final double lng;
  final String method;
  /// The label a picker shows. Display only: [name] and [country] stay the
  /// stored key, so a saved city keeps resolving to the same coordinates and
  /// the same calculation method when the interface is English. A city added
  /// by hand has no English entry and is shown exactly as it was typed.
  String get label => Tr.isEnglish
      ? '${_cityEn[name] ?? name}, ${_countryEn[country] ?? country}'
      : '$name، $country';
}

/// The preloaded cities, in English. A pair, not a derivation: «الدار البيضاء»
/// is Casablanca and «إستانبول» is Istanbul, and no rule turns one into the
/// other.
const Map<String, String> _cityEn = <String, String>{
  'القاهرة': 'Cairo',
  'الإسكندرية': 'Alexandria',
  'مكة المكرمة': 'Makkah',
  'المدينة المنورة': 'Madinah',
  'الرياض': 'Riyadh',
  'دبي': 'Dubai',
  'الدوحة': 'Doha',
  'الكويت': 'Kuwait City',
  'عمّان': 'Amman',
  'بيروت': 'Beirut',
  'بغداد': 'Baghdad',
  'الخرطوم': 'Khartoum',
  'الدار البيضاء': 'Casablanca',
  'تونس': 'Tunis',
  'الجزائر': 'Algiers',
  'إستانبول': 'Istanbul',
  'لندن': 'London',
  'نيويورك': 'New York',
};

const Map<String, String> _countryEn = <String, String>{
  'مصر': 'Egypt',
  'السعودية': 'Saudi Arabia',
  'الإمارات': 'United Arab Emirates',
  'قطر': 'Qatar',
  'الكويت': 'Kuwait',
  'الأردن': 'Jordan',
  'لبنان': 'Lebanon',
  'العراق': 'Iraq',
  'السودان': 'Sudan',
  'المغرب': 'Morocco',
  'تونس': 'Tunisia',
  'الجزائر': 'Algeria',
  'تركيا': 'Türkiye',
  'بريطانيا': 'United Kingdom',
  'أمريكا': 'United States',
};

const kCities = <City>[
  City('القاهرة', 'مصر', 30.0444, 31.2357, 'egyptian'),
  City('الإسكندرية', 'مصر', 31.2001, 29.9187, 'egyptian'),
  City('مكة المكرمة', 'السعودية', 21.4225, 39.8262, 'ummAlQura'),
  City('المدينة المنورة', 'السعودية', 24.4672, 39.6111, 'ummAlQura'),
  City('الرياض', 'السعودية', 24.7136, 46.6753, 'ummAlQura'),
  City('دبي', 'الإمارات', 25.2048, 55.2708, 'dubai'),
  City('الدوحة', 'قطر', 25.2854, 51.5310, 'qatar'),
  City('الكويت', 'الكويت', 29.3759, 47.9774, 'kuwait'),
  City('عمّان', 'الأردن', 31.9539, 35.9106, 'muslimWorldLeague'),
  City('بيروت', 'لبنان', 33.8938, 35.5018, 'muslimWorldLeague'),
  City('بغداد', 'العراق', 33.3152, 44.3661, 'muslimWorldLeague'),
  City('الخرطوم', 'السودان', 15.5007, 32.5599, 'egyptian'),
  City('الدار البيضاء', 'المغرب', 33.5731, -7.5898, 'muslimWorldLeague'),
  City('تونس', 'تونس', 36.8065, 10.1815, 'muslimWorldLeague'),
  City('الجزائر', 'الجزائر', 36.7538, 3.0588, 'muslimWorldLeague'),
  City('إستانبول', 'تركيا', 41.0082, 28.9784, 'turkey'),
  City('لندن', 'بريطانيا', 51.5074, -0.1278, 'muslimWorldLeague'),
  City('نيويورك', 'أمريكا', 40.7128, -74.0060, 'northAmerica'),
];

/// How a prayer announces itself. Silence is a mode of its own rather than a
/// switched-off alert, so a silent notification still appears.
enum AdhanMode { silent, vibrate, adhan }

/// Calculation methods, by the identifier adhan uses.
const kMethods = <String, String>{
  'egyptian': 'الهيئة المصرية العامة للمساحة',
  'ummAlQura': 'أم القرى، مكة المكرمة',
  'muslimWorldLeague': 'رابطة العالم الإسلامي',
  'karachi': 'جامعة العلوم الإسلامية، كراتشي',
  'dubai': 'دائرة الشؤون الإسلامية، دبي',
  'qatar': 'التقويم القطري',
  'kuwait': 'التقويم الكويتي',
  'turkey': 'رئاسة الشؤون الدينية، تركيا',
  'northAmerica': 'الجمعية الإسلامية لأمريكا الشمالية',
};

/// The default for the daily message's notification, for an install that has
/// never set it. Off: a reminder nobody asked for is the annoyance the feature
/// exists to avoid, and the card on home shows the message regardless.
const bool kDailyMessageNotifyDefault = false;

class Settings extends ChangeNotifier {
  Settings._();
  static final Settings instance = Settings._();

  late SharedPreferences _p;
  bool ready = false;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    // A count still in memory is his, and the store is about to be read again:
    // write it first, or a reload would drop the taps of the last half second.
    await flushTasbih();
    _tasbihCountMem = null;
    await _migrateMushafSteps();
    ready = true;
    notifyListeners();
  }

  /// The size steps were 15, 17.5, 19, 21, 23 and are now 15, 17, 19, 21, 23:
  /// the half step was the only numeral in the row with four glyphs, so it was
  /// the only one drawn smaller than its neighbours.
  ///
  /// The setting stores an INDEX, not a size, so a stored 3 used to mean 17.5
  /// and now means 21. Without this, anyone who chose the half step would jump
  /// a whole step and a half. A stored 3 is mapped to 1 (17) - the nearest
  /// step, rounding down, because the smaller size keeps the page fitting
  /// rather than making him scroll. A marker records that the mapping ran, so
  /// it never runs twice.
  static const String _kStepsMigrated = 'mushafStepsEven';
  Future<void> _migrateMushafSteps() async {
    if (_p.getBool(_kStepsMigrated) != true) {
      final int? old = _p.getInt('mushafStep');
      const List<int> map = <int>[0, 1, 2, 1, 4];
      if (old != null && old >= 0 && old < map.length && map[old] != old) {
        await _p.setInt('mushafStep', map[old]);
      }
      await _p.setBool(_kStepsMigrated, true);
    }
  }


  // ---- appearance
  ThemeMode get themeMode {
    switch (_p.getString('themeMode')) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  set themeMode(ThemeMode m) => _put('themeMode', m.name);

  /// The app's own language. 'ar' unless the person chose English, and the
  /// chrome and its direction follow it. Content does not: the mushaf and the
  /// adhkar stay Arabic in both.
  String get language {
    try {
      return _p.getString('language') ?? 'ar';
    } catch (_) {
      // A unit test can format text before settings are loaded. Arabic is the
      // default and the only answer that is not a guess.
      return 'ar';
    }
  }
  set language(String v) => _put('language', v);

  /// Switching the interface language. The choice is stored and the chrome is
  /// told, because direction and every label hang off it; the mushaf and the
  /// adhkar do not change, since their text is Arabic in both.
  /// The default face measured for a box, kept across launches.
  ///
  /// The size is a function of the box, and finding it costs a few frames of
  /// offscreen measuring. Once found it is remembered by box, so the very first
  /// frame of the next launch is already the right size and nobody ever sees
  /// the page settle again.
  static const String _kFaceBox = 'mushafFaceBox';
  static const String _kFaceSize = 'mushafFaceSize';

  String get mushafFaceBox => _p.getString(_kFaceBox) ?? '';
  double? get mushafFaceSize => _p.getDouble(_kFaceSize);

  Future<void> setMushafFace(String box, double face) async {
    await _p.setString(_kFaceBox, box);
    await _p.setDouble(_kFaceSize, face);
  }

  Future<void> setLanguage(String v) async {
    await _p.setString('language', v);
    notifyListeners();
  }

  // English chrome counts in Latin digits whatever the Arabic setting says:
  // an English screen that prints «٣٣» is half a translation.
  bool get latinDigits => language == 'en' || (_p.getBool('latinDigits') ?? false);
  set latinDigits(bool v) => _putBool('latinDigits', v);

  String get pageTone => _p.getString('pageTone') ?? 'paper';
  set pageTone(String v) => _put('pageTone', v);

  int get mushafStep =>
      _p.getInt('mushafStep') ??
      0; // index into IqraMushafText.steps; 0 = the measured page size
  set mushafStep(int v) => _putInt('mushafStep', v);

  bool get showAyahNumbers => _p.getBool('showAyahNumbers') ?? true;
  set showAyahNumbers(bool v) => _putBool('showAyahNumbers', v);

  bool get haptics => _p.getBool('haptics') ?? true;
  set haptics(bool v) => _putBool('haptics', v);

  // ---- location & prayer
  String get cityName => _p.getString('city') ?? 'القاهرة';
  String get cityCountry => _p.getString('country') ?? 'مصر';

  /// The place, named in the language the app is in. The city list is Arabic
  /// because the shipped app's is; a person reading English should not have to
  /// read «القاهرة، مصر» to know where the times are for. A city with no entry
  /// keeps its own name, which is better than a wrong one.
  static const Map<String, String> kCitiesEn = <String, String>{
    'القاهرة': 'Cairo',
    'الدار البيضاء': 'Casablanca',
    'الإسكندرية': 'Alexandria',
    'الجيزة': 'Giza',
    'شبرا الخيمة': 'Shubra El Kheima',
    'بورسعيد': 'Port Said',
    'السويس': 'Suez',
    'المنصورة': 'Mansoura',
    'طنطا': 'Tanta',
    'أسيوط': 'Asyut',
    'الفيوم': 'Fayoum',
    'الزقازيق': 'Zagazig',
    'الإسماعيلية': 'Ismailia',
    'أسوان': 'Aswan',
    'دمياط': 'Damietta',
    'الأقصر': 'Luxor',
    'المنيا': 'Minya',
    'سوهاج': 'Sohag',
    'بني سويف': 'Beni Suef',
    'قنا': 'Qena',
    'شرم الشيخ': 'Sharm El Sheikh',
    'الغردقة': 'Hurghada',
    'مرسى مطروح': 'Marsa Matruh',
    'مكة المكرمة': 'Makkah',
    'المدينة المنورة': 'Madinah',
    'الرياض': 'Riyadh',
    'جدة': 'Jeddah',
    'دبي': 'Dubai',
    'أبو ظبي': 'Abu Dhabi',
    'الدوحة': 'Doha',
    'الكويت': 'Kuwait City',
    'المنامة': 'Manama',
    'مسقط': 'Muscat',
    'عمّان': 'Amman',
    'بيروت': 'Beirut',
    'بغداد': 'Baghdad',
    'الخرطوم': 'Khartoum',
    'تونس': 'Tunis',
    'الجزائر': 'Algiers',
    'الرباط': 'Rabat',
    'طرابلس': 'Tripoli',
    'إستانبول': 'Istanbul',
    'لندن': 'London',
    'باريس': 'Paris',
    'برلين': 'Berlin',
    'نيويورك': 'New York',
    'تورونتو': 'Toronto',
  };

  static const Map<String, String> kCountriesEn = <String, String>{
    'مصر': 'Egypt',
    'السعودية': 'Saudi Arabia',
    'الإمارات': 'United Arab Emirates',
    'قطر': 'Qatar',
    'الكويت': 'Kuwait',
    'البحرين': 'Bahrain',
    'عمان': 'Oman',
    'الأردن': 'Jordan',
    'لبنان': 'Lebanon',
    'العراق': 'Iraq',
    'السودان': 'Sudan',
    'تونس': 'Tunisia',
    'الجزائر': 'Algeria',
    'المغرب': 'Morocco',
    'ليبيا': 'Libya',
    'تركيا': 'Turkey',
    'المملكة المتحدة': 'United Kingdom',
    'فرنسا': 'France',
    'ألمانيا': 'Germany',
    'الولايات المتحدة': 'United States',
    'أمريكا': 'United States',
    'بريطانيا': 'United Kingdom',
    'كندا': 'Canada',
  };

  /// The city in the app's language.
  String get cityNameLocalized {
    if (!Tr.isEnglish) return cityName;
    return kCitiesEn[cityName] ?? cityName;
  }

  String get cityCountryLocalized {
    if (!Tr.isEnglish) return cityCountry;
    return kCountriesEn[cityCountry] ?? cityCountry;
  }
  double get lat => _p.getDouble('lat') ?? 30.0444;
  double get lng => _p.getDouble('lng') ?? 31.2357;
  String get method => _p.getString('method') ?? 'egyptian';
  bool get locationFromGps => _p.getBool('locGps') ?? false;

  /// Whether he has ever chosen a place himself - a city from the list, or a
  /// GPS fix he asked for. False on an install that never did, where the
  /// coordinates are still the Cairo default and nothing has said so.
  bool get locationEverChosen => _p.getString('city') != null || locationFromGps;

  /// The zone the prayer times are shown in. Empty means "the device's own
  /// zone"; the settings page can pin a zone instead, which is what a traveller
  /// or someone watching a city from abroad needs.
  String get timeZoneId => _p.getString('timeZone') ?? '';
  String get effectiveTimeZone =>
      timeZoneId.isEmpty ? guessDeviceZone() : timeZoneId;
  Future<void> setTimeZone(String id) async {
    await _p.setString('timeZone', id);
    notifyListeners();
  }

  Future<void> setCity(City c) async {
    await _p.setString('city', c.name);
    await _p.setString('country', c.country);
    await _p.setDouble('lat', c.lat);
    await _p.setDouble('lng', c.lng);
    await _p.setString('method', c.method);
    await _p.setBool('locGps', false);
    notifyListeners();
  }

  Future<void> setGpsLocation(double lat, double lng) async {
    await _p.setDouble('lat', lat);
    await _p.setDouble('lng', lng);
    await _p.setBool('locGps', true);
    notifyListeners();
  }

  set methodId(String v) => _put('method', v);

  Map<String, bool> get alerts {
    final raw = _p.getString('alerts') ?? '';
    final base = {
      'fajr': true,
      'dhuhr': true,
      'asr': true,
      'maghrib': true,
      'isha': true,
    };
    if (raw.isEmpty) return base;
    for (final pair in raw.split(',')) {
      if (pair.contains(':'))
        base[pair.split(':')[0]] = pair.split(':')[1] == '1';
    }
    return base;
  }

  Future<void> setAlert(String prayer, bool on) async {
    final a = alerts;
    a[prayer] = on;
    await _p.setString(
      'alerts',
      a.entries.map((e) => '${e.key}:${e.value ? 1 : 0}').join(','),
    );
    notifyListeners();
  }

  /// How each prayer announces itself. Three modes and no fourth: a silent
  /// notification, vibration only, or the adhan recording.
  Map<String, AdhanMode> get adhanModes {
    final raw = _p.getString('adhan_modes') ?? '';
    final base = <String, AdhanMode>{
      for (final k in <String>['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
        k: AdhanMode.vibrate,
    };
    if (raw.isEmpty) {
      // A fresh install: the adhan we ship, for every prayer. Read as the
      // default and never written down, so nothing is decided for the person
      // until they choose - and an install that has already chosen, in either
      // key, never comes through here.
      final String alertsRaw = _p.getString('alerts') ?? '';
      if (alertsRaw.isEmpty) {
        for (final k in base.keys) {
          base[k] = AdhanMode.adhan;
        }
        return base;
      }
      // An install from before the modes: an alert that was on becomes
      // vibration, one that was off becomes silent. Nothing is invented, and
      // nobody's existing choice is overwritten with the new default.
      final old = alerts;
      for (final k in base.keys) {
        base[k] = (old[k] ?? true) ? AdhanMode.vibrate : AdhanMode.silent;
      }
      return base;
    }
    for (final pair in raw.split(',')) {
      final i = pair.indexOf(':');
      if (i <= 0) continue;
      final key = pair.substring(0, i);
      final value = pair.substring(i + 1);
      // 'takbir' is what a build before the adhan called this mode; the
      // choice carries over rather than resetting to the default.
      final name = value == 'takbir' ? 'adhan' : value;
      final mode = AdhanMode.values.where((AdhanMode m) => m.name == name);
      if (mode.isNotEmpty) base[key] = mode.first;
    }
    return base;
  }

  /// Which bundled adhan recording the أذان mode plays, as an index into the
  /// recordings the build ships. One recording means this never leaves 0; the
  /// picker appears only when a build carries more than one.
  int get adhanRecording => _p.getInt('adhan_recording') ?? 2;

  /// True once the app has asked for the notification permission. Asked once,
  /// so a refusal is respected and the user is not prompted on every launch.
  bool get alertsAsked => _p.getBool('alerts_asked') ?? false;

  Future<void> setAlertsAsked() async => _p.setBool('alerts_asked', true);

  Future<void> setAdhanRecording(int index) async {
    await _p.setInt('adhan_recording', index);
    notifyListeners();
  }

  /// Every prayer at one mode, in one write: five calls would persist and
  /// notify five times for one decision.
  Future<void> setAllAdhanModes(AdhanMode mode) async {
    final m = adhanModes;
    for (final String k in m.keys.toList()) {
      m[k] = mode;
    }
    await _p.setString(
      'adhan_modes',
      m.entries.map((e) => '${e.key}:${e.value.name}').join(','),
    );
    notifyListeners();
  }

  Future<void> setAdhanMode(String prayer, AdhanMode mode) async {
    final m = adhanModes;
    m[prayer] = mode;
    await _p.setString(
      'adhan_modes',
      m.entries.map((e) => '${e.key}:${e.value.name}').join(','),
    );
    notifyListeners();
  }

  /// Whether he has read the one-time card that explains how memorisation
  /// works on this screen. It is written when he taps «فهمت» and never read
  /// again for anything else.
  bool get hifzIntroSeen => _p.getBool('hifz_intro_seen') ?? false;

  Future<void> setHifzIntroSeen(bool seen) async {
    await _p.setBool('hifz_intro_seen', seen);
    notifyListeners();
  }

  // ---- the lesson's sound
  //
  // One switch for the whole lesson, on by default, remembered: a switch that
  // has to be found again every sitting is not a choice. The three knobs beside
  // it are the loop's own - how many times it repeats, the speed - and they are
  // stored the same way so the lesson opens where he left it.

  bool get hifzAudio => _p.getBool('hifz_audio') ?? true;

  Future<void> setHifzAudio(bool on) async {
    await _p.setBool('hifz_audio', on);
    notifyListeners();
  }

  /// How many times the loop repeats the ayah, 1 to 10.
  int get hifzRepeats => (_p.getInt('hifz_repeats') ?? 3).clamp(1, 10);

  Future<void> setHifzRepeats(int n) async {
    await _p.setInt('hifz_repeats', n.clamp(1, 10));
    notifyListeners();
  }

  /// The pacing's speed, 0.5x to 2x, 0.75x until he changes it.
  double get hifzSpeed => (_p.getDouble('hifz_speed') ?? 0.75).clamp(0.5, 2.0);

  Future<void> setHifzSpeed(double v) async {
    await _p.setDouble('hifz_speed', v.clamp(0.5, 2.0));
    notifyListeners();
  }

  // ---- the daily message's notification
  //
  // The card on home shows the message whether or not any of this is on: this
  // is the notification alone. Off until he asks for it, because a reminder he
  // did not ask for is the annoyance the feature exists to avoid.

  /// Which windows may notify, by window name (afterFajr, daytime,
  /// afterMaghrib, beforeSleep). One by default, the first of the day.
  Set<String> get dailyMessageWindows {
    final String? raw = _p.getString('daily_windows');
    if (raw == null) return <String>{'afterFajr'};
    return raw.isEmpty ? <String>{} : raw.split(',').toSet();
  }

  Future<void> setDailyMessageWindow(String slot, bool on) async {
    final Set<String> w = dailyMessageWindows;
    if (on) {
      w.add(slot);
    } else {
      w.remove(slot);
    }
    // Written in the day's own order, so the stored value does not churn with
    // the order the switches were tapped in.
    await _p.setString(
      'daily_windows',
      <String>['afterFajr', 'daytime', 'afterMaghrib', 'beforeSleep']
          .where(w.contains)
          .join(','),
    );
    notifyListeners();
  }

  /// How many of those windows notify in one day, 1 to 4. Never more than the
  /// number of windows that are on: the builder takes the day's earliest ones.
  int get dailyMessagePerDay => (_p.getInt('daily_per_day') ?? 1).clamp(1, 4);

  Future<void> setDailyMessagePerDay(int n) async {
    await _p.setInt('daily_per_day', n.clamp(1, 4));
    notifyListeners();
  }

  /// Whether the daily verse notifies at all: one switch, after the four
  /// per-window switches were replaced on 27 December.
  ///
  /// An install that has never touched it falls back to the older `daily_notify`
  /// value, so a reader who had it on does not lose it before the migration
  /// below has run.
  bool get prayerAyahNotify =>
      _p.getBool('prayer_ayah_notify') ??
      _p.getBool('daily_notify') ??
      kDailyMessageNotifyDefault;

  Future<void> setPrayerAyahNotify(bool on) async {
    await _p.setBool('prayer_ayah_notify', on);
    notifyListeners();
  }

  /// Moves an install from the four per-window switches to the one switch.
  ///
  /// A window was on, so the switch comes out on; all four were off, so it
  /// comes out off. The old key is removed either way, and an install that
  /// never had it keeps whatever the switch already said.
  /// Drops the per-day cap a build before 27 December stored: the screen no
  /// longer offers it, so nothing downstream may read it.
  Future<void> dropDailyMessageCap() async {
    await _p.remove('daily_per_day');
    notifyListeners();
  }

  Future<void> migrateDailyMessageWindows() async {
    final String? raw = _p.getString('daily_windows');
    if (raw == null) return;
    final Set<String> windows = raw
        .split(',')
        .map((String w) => w.trim())
        .where((String w) => w.isNotEmpty)
        .toSet();
    await _p.setBool('prayer_ayah_notify', windows.isNotEmpty);
    await _p.remove('daily_windows');
    notifyListeners();
  }

  // ---- reading
  //
  // The position is held in memory and written once, on a debounce. A page turn
  // used to cost three SharedPreferences writes and a notifyListeners that
  // rebuilt every screen in the app - twice on the same turn, because the frame
  // load saved it again. The reader is the only thing that changes it, and the
  // home card reads it when it is built, so an in-memory value is what both of
  // them need; the disk only needs the last place he stopped.
  int _lastPage = 0;

  /// True inside a widget test, where a debounce timer left pending fails the
  /// binding's own invariant. There the write goes through at once, so the
  /// disk always agrees with memory the moment a harness looks at it.
  static bool get iqraInWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('TestWidgets');
  int? _lastSurah;
  int? _lastAyah;
  bool _positionLoaded = false;
  Timer? _positionFlush;

  void _ensurePosition() {
    if (_positionLoaded) return;
    _positionLoaded = true;
    _lastPage = _p.getInt('lastPage') ?? 1;
    _lastSurah = _p.getInt('lastSurah');
    _lastAyah = _p.getInt('lastAyah');
  }

  int get lastPage {
    _ensurePosition();
    return _lastPage;
  }

  int? get lastSurah {
    _ensurePosition();
    return _lastSurah;
  }

  int? get lastAyah {
    _ensurePosition();
    return _lastAyah;
  }

  Future<void> setReadingPosition(int page, int surah, int ayah) async {
    _ensurePosition();
    _lastPage = page;
    _lastSurah = surah;
    _lastAyah = ayah;
    // No notifyListeners: where he stopped is not a global event. Nothing but
    // the reader and the home card reads it, and the reader is what changed it.
    // Under the test binding there is no app lifetime to debounce against, and
    // a pending timer fails every widget test that turns a page, so the write
    // is immediate there and the disk always agrees with memory.
    if (iqraInWidgetTest) {
      await _p.setInt('lastPage', _lastPage);
      await _p.setInt('lastSurah', _lastSurah ?? 1);
      await _p.setInt('lastAyah', _lastAyah ?? 1);
      return;
    }
    _positionFlush?.cancel();
    _positionFlush = Timer(const Duration(milliseconds: 700), () async {
      await _p.setInt('lastPage', _lastPage);
      await _p.setInt('lastSurah', _lastSurah ?? 1);
      await _p.setInt('lastAyah', _lastAyah ?? 1);
    });
  }

  /// Bumped when the reader closes, which is the one moment a screen that shows
  /// where he stopped can be sure the value is final.
  ///
  /// Not bumped on a page turn: a turn must not rebuild the app, which is why
  /// [setReadingPosition] notifies nobody. The home card listens to this instead,
  /// so it rebuilds once per reader visit rather than once per page.
  final ValueNotifier<int> positionSettled = ValueNotifier<int>(0);

  void notifyPositionSettled() => positionSettled.value++;

  /// Writes the place he stopped now, without waiting for the debounce.
  ///
  /// The debounce exists so a page turn does not touch the disk, but a write
  /// that is only ever a timer can be lost: Android freezes a backgrounded
  /// process, and a frozen timer never fires. Leaving the app is the one moment
  /// the value must be on disk, so the app calls this when it goes to the
  /// background.
  Future<void> flushPosition() async {
    _ensurePosition();
    _positionFlush?.cancel();
    _positionFlush = null;
    await _p.setInt('lastPage', _lastPage);
    await _p.setInt('lastSurah', _lastSurah ?? 1);
    await _p.setInt('lastAyah', _lastAyah ?? 1);
  }

  // ---- the salawat reminder
  //
  // Its own switch, its own times, and off on a new install: nothing is armed
  // until the person turns it on. The times are minutes from local midnight, so
  // a time zone change moves them with the wall clock the way a person means
  // them - 9:00 is 9:00 where he is.
  static const List<List<int>> kSalawatDefaults = <List<int>>[
    <int>[9 * 60],
    <int>[9 * 60, 21 * 60],
    <int>[9 * 60, 14 * 60, 21 * 60],
    <int>[8 * 60, 12 * 60, 16 * 60, 21 * 60],
    <int>[8 * 60, 11 * 60, 14 * 60, 17 * 60, 21 * 60],
  ];

  bool get salawatEnabled => _p.getBool('salawat_on') ?? false;

  Future<void> setSalawatEnabled(bool on) async {
    await _p.setBool('salawat_on', on);
    notifyListeners();
  }

  int get salawatPerDay => (_p.getInt('salawat_count') ?? 3).clamp(1, 5);

  /// The day's reminder times, in minutes from midnight, in the order they were
  /// chosen. Never shorter than [salawatPerDay]: a count raised without times
  /// would schedule nothing.
  List<int> get salawatTimes {
    final List<int> want = List<int>.of(kSalawatDefaults[salawatPerDay - 1]);
    final String? raw = _p.getString('salawat_times');
    if (raw == null || raw.isEmpty) return want;
    final List<int> stored = <int>[
      for (final String p in raw.split(','))
        if (int.tryParse(p) != null) int.parse(p).clamp(0, 1439),
    ];
    if (stored.isEmpty) return want;
    // What he set is kept; only the slots past it are filled from the defaults.
    for (int i = 0; i < want.length; i++) {
      if (i < stored.length) want[i] = stored[i];
    }
    return want;
  }

  /// Raising the count fills the new slots from the defaults; lowering it drops
  /// the last ones, so no hidden alarm survives at a time he can no longer see.
  Future<void> setSalawatPerDay(int n) async {
    final int count = n.clamp(1, 5);
    final List<int> next = List<int>.of(salawatTimes);
    // Raising the count keeps the times he chose and fills the rest from the
    // defaults, so the list stays a day in order rather than a bag of minutes.
    for (final int t in kSalawatDefaults[count - 1]) {
      if (next.length >= count) break;
      if (!next.contains(t)) next.add(t);
    }
    while (next.length > count) {
      next.removeLast();
    }
    next.sort();
    await _p.setInt('salawat_count', count);
    await _p.setString('salawat_times', next.join(','));
    notifyListeners();
  }

  Future<void> setSalawatTime(int index, int minute) async {
    final List<int> times = salawatTimes;
    if (index < 0 || index >= times.length) return;
    times[index] = minute.clamp(0, 1439);
    await _p.setString('salawat_times', times.join(','));
    notifyListeners();
  }

  /// Adds a reminder time and raises the count with it, so the number on the
  /// screen and the number armed stay the same number. Five is the cap the
  /// count offers, so a sixth is refused and nothing changes.
  Future<bool> addSalawatTime(int minute) async {
    final List<int> times = salawatTimes;
    if (times.length >= 5) return false;
    times.add(minute.clamp(0, 1439));
    times.sort();
    await _p.setInt('salawat_count', times.length);
    await _p.setString('salawat_times', times.join(','));
    notifyListeners();
    return true;
  }

  /// Removes the time at [index] and lowers the count with it. The last one
  /// stays: an empty list under a count is the state that armed nothing while
  /// the screen said the reminder was on.
  Future<void> removeSalawatTime(int index) async {
    final List<int> times = salawatTimes;
    if (index < 0 || index >= times.length) return;
    if (times.length <= 1) return;
    times.removeAt(index);
    await _p.setInt('salawat_count', times.length);
    await _p.setString('salawat_times', times.join(','));
    notifyListeners();
  }

  // ---- adhkar & tasbih
  /// The dhikr being counted. Two states that look alike and are not:
  /// the key being absent means nothing was ever chosen and the default shows;
  /// the key holding an empty string means he chose «بدون ذكر» and there is
  /// deliberately nothing to show. So this is a null check, never a truthiness
  /// check - `?? 'سبحان الله'` keeps an empty string empty, and nothing may
  /// turn it back into the default on a later read.
  String get tasbihDhikr => _p.getString('tasbihDhikr') ?? 'سبحان الله';

  /// The count lives in memory while the finger is tapping and reaches the
  /// store when the tapping stops. Reading and writing the store on every tap
  /// lost counts: two taps inside one write both read the same old number, and
  /// the second one overwrote the first. Thirty-three fast taps counted as one.
  int? _tasbihCountMem;
  Timer? _tasbihWrite;
  int get tasbihCount => _tasbihCountMem ?? _p.getInt('tasbihCount') ?? 0;
  int get tasbihTarget => _p.getInt('tasbihTarget') ?? 0;

  /// How the counter is drawn. 0 is the flat disc the shipped build shows,
  /// 1 is the same disc raised off the screen, 2 is a ring of beads around it.
  /// The shapes were asked for on 26 December as additions, so the flat disc
  /// stays the default: the app opens looking the way it is remembered, and
  /// the other two are a choice in the picker.
  int get tasbihShape => _p.getInt('tasbihShape') ?? 0;
  set tasbihShape(int v) {
    _p.setInt('tasbihShape', v);
    notifyListeners();
  }

  /// Whether a tap on the counter answers with a tick or with nothing.
  ///
  /// The counter keeps its two choices - «اهتزاز / صامت» - and the owner's
  /// point is not that the choice should go but that choosing «اهتزاز» and
  /// feeling nothing is absurd: «فا مش الطبيعي انه يكون اهتزاز وميهزش». So the
  /// choice stays, and the screen says why nothing was felt when the phone is
  /// the reason (see the counter's own line). The qibla is the one that is
  /// unconditional: there the tick is not a preference but the way a blind
  /// reader finds the direction.
  bool get tasbihHaptic => _p.getBool('tasbihHaptic') ?? true;
  set tasbihHaptic(bool v) {
    _p.setBool('tasbihHaptic', v);
    // The counter listens to its own tick, not to the whole store, so a change
    // that belongs to the counter is announced on that tick. Without this the
    // pill did not move and the "your phone cannot vibrate" line stayed after
    // he chose صامت - found by the test that taps صامت and looks again.
    tasbihTick.value++;
    notifyListeners();
  }

  /// Whether the first-launch welcome has been shown. Written the moment it is
  /// drawn, not when it is dismissed: once means once, and a phone that dies in
  /// the middle of the animation must not see it again.
  bool get welcomeSeen => _p.getBool('welcomeSeen') ?? false;

  /// The tab he was on when the app was last in front of him.
  ///
  /// Written when the tab changes and read only by a launch that followed a
  /// backgrounded app, so that launch comes back where he left it instead of on
  /// the main tab. What is open inside the tab restores itself; this is the tab.
  int get lastTab => (_p.getInt('lastTab') ?? 0).clamp(0, 4);

  Future<void> setLastTab(int tab) async {
    final int v = tab.clamp(0, 4);
    if ((_p.getInt('lastTab') ?? 0) == v) return;
    await _p.setInt('lastTab', v);
  }

  /// Whether the first launch's language question has been answered.
  ///
  /// Asked once, before the walkthrough. A phone that already answered keeps its
  /// answer, and an upgrade is never a first launch: the gate treats a seen
  /// welcome, a stored language, or this flag as the same thing.
  bool get languageChosen => _p.getBool('languageChosen') ?? false;

  /// Whether a language was ever stored - by the chooser, by the switch in
  /// settings, or by a backup that was restored onto this phone.
  bool get languageStored => _p.containsKey('language');

  Future<void> markLanguageChosen() async {
    if (languageChosen) return;
    await _p.setBool('languageChosen', true);
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    if (welcomeSeen) {
      return;
    }
    await _p.setBool('welcomeSeen', true);
    notifyListeners();
  }

  /// Fires when the counter, its words or its goal change, and at no other
  /// time. The tasbih screen used to rebuild on every settings notification -
  /// a tap rebuilt the whole screen twice - because it listened to the store as
  /// a whole. One number changed, so one notifier fires.
  final ValueNotifier<int> tasbihTick = ValueNotifier<int>(0);

  /// One tap on the counter: the number moves now, the store follows when the
  /// tapping stops. Nothing here awaits, so a tap can never be lost behind the
  /// write of the tap before it.
  void bumpTasbih() {
    _tasbihCountMem = tasbihCount + 1;
    tasbihTick.value++;
    notifyListeners();
    _tasbihWrite?.cancel();
    _tasbihWrite = Timer(const Duration(milliseconds: 400), () {
      _tasbihWrite = null;
      unawaited(_writeTasbih());
    });
  }

  Future<void> _writeTasbih() async {
    await _p.setString('tasbihDhikr', tasbihDhikr);
    await _p.setInt('tasbihCount', tasbihCount);
    await _p.setInt('tasbihTarget', tasbihTarget);
  }

  /// Writes a pending count right now. Called when the counter closes, so a
  /// count tapped and then left never waits on a timer that may not fire.
  Future<void> flushTasbih() async {
    final Timer? t = _tasbihWrite;
    if (t == null) return;
    t.cancel();
    _tasbihWrite = null;
    await _writeTasbih();
  }

  Future<void> setTasbih(String dhikr, int count, int target) async {
    _tasbihWrite?.cancel();
    _tasbihWrite = null;
    _tasbihCountMem = count;
    await _p.setString('tasbihDhikr', dhikr);
    await _p.setInt('tasbihCount', count);
    await _p.setInt('tasbihTarget', target);
    tasbihTick.value++;
    notifyListeners();
  }

  Map<int, int> get adhkarProgress {
    final raw = _p.getString('adhkarProgress') ?? '';
    if (raw.isEmpty) return {};
    return {
      for (final pair in raw.split(','))
        if (pair.contains(':'))
          (int.tryParse(pair.split(':')[0]) ?? 0):
              (int.tryParse(pair.split(':')[1]) ?? 0),
    };
  }

  /// The evening half's own counts.
  ///
  /// The morning and the evening lists share rows in the corpus - a dhikr that
  /// belongs to both is one row shown on both sides - so one counter keyed by
  /// the row's id was one number for two sittings: he counted a dhikr in the
  /// morning and found it already counted in the evening («العد بيظهر للاتنين»,
  /// 1 January). Each side keeps its own now.
  Map<int, int> get adhkarProgressEvening {
    final raw = _p.getString('adhkarProgressEvening') ?? '';
    if (raw.isEmpty) return {};
    return {
      for (final pair in raw.split(','))
        if (pair.contains(':'))
          (int.tryParse(pair.split(':')[0]) ?? 0):
              (int.tryParse(pair.split(':')[1]) ?? 0),
    };
  }

  /// The counts for one side of the day. [evening] picks the evening's own map.
  Map<int, int> adhkarProgressFor({bool evening = false}) =>
      evening ? adhkarProgressEvening : adhkarProgress;

  Future<void> setDhikrCount(int dhikrId, int count,
      {bool evening = false}) async {
    final p = adhkarProgressFor(evening: evening);
    p[dhikrId] = count;
    await _p.setString(
      evening ? 'adhkarProgressEvening' : 'adhkarProgress',
      p.entries.map((e) => '${e.key}:${e.value}').join(','),
    );
    notifyListeners();
  }

  // ---- audio
  String? get reciterCode => _p.getString('reciter');
  set reciterCode(String? v) {
    if (v == null) {
      _p.remove('reciter');
    } else {
      _p.setString('reciter', v);
    }
    notifyListeners();
  }

  double get playbackSpeed => _p.getDouble('speed') ?? 1.0;
  set playbackSpeed(double v) =>
      _p.setDouble('speed', v).then((_) => notifyListeners());

  // ---- helpers
  void _put(String k, String v) {
    _p.setString(k, v);
    notifyListeners();
  }

  void _putBool(String k, bool v) {
    _p.setBool(k, v);
    notifyListeners();
  }

  void _putInt(String k, int v) {
    _p.setInt(k, v);
    notifyListeners();
  }

  String n(int value) => ar('$value', latin: latinDigits);
}
