// Time zones for the prayer times.
//
// The calculation gives an instant; a wall clock turns it into "٥:١٦ ص". Those
// two are the same only when the device's zone is the zone of the place the
// times are for. A man in Cairo who sets the app to Mecca, or who lands in
// Istanbul with Cairo still selected, would otherwise read Cairo's instants on
// Istanbul's clock.
//
// The zone is a real IANA zone from the tz database (package:timezone), not a
// fixed UTC offset, so daylight saving is handled by the database rather than
// by a guess: Cairo observes DST again since 2023, and a fixed +02:00 would be
// an hour wrong for half the year.
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'clock.dart';

bool _ready = false;

/// Loads the tz database. Cheap and idempotent; call it once at startup.
void initTimeZones() {
  if (_ready) return;
  tzdata.initializeTimeZones();
  _ready = true;
}

/// The zones the settings page offers, in the order a user in this app's
/// countries is most likely to want them. The full database is available for
/// anything else through [zoneIds].
const List<String> kZoneChoices = <String>[
  'Africa/Cairo',
  'Africa/Casablanca',
  'Africa/Tunis',
  'Africa/Algiers',
  'Africa/Khartoum',
  'Asia/Riyadh',
  'Asia/Dubai',
  'Asia/Qatar',
  'Asia/Kuwait',
  'Asia/Amman',
  'Asia/Beirut',
  'Asia/Baghdad',
  'Europe/Istanbul',
  'Europe/London',
  'America/New_York',
  'Asia/Jakarta',
  'Australia/Sydney',
];

List<String> get zoneIds {
  initTimeZones();
  final List<String> all = tz.timeZoneDatabase.locations.keys.toList()..sort();
  return all;
}

bool zoneExists(String id) {
  initTimeZones();
  return tz.timeZoneDatabase.locations.containsKey(id);
}

/// The same instant on the wall clock of [id].
tz.TZDateTime wallClock(DateTime at, String id) {
  initTimeZones();
  final String zone = zoneExists(id) ? id : 'Africa/Cairo';
  return tz.TZDateTime.from(at, tz.getLocation(zone));
}

/// "Africa/Cairo | UTC+02:00" - the id is what the database knows, the offset
/// is what the user recognises. The offset is the one in force at [at], so it
/// shows +03:00 in Cairo's summer and +02:00 in its winter.
String zoneLabel(String id, {DateTime? at, bool latin = false}) {
  initTimeZones();
  if (!zoneExists(id)) return id;
  final tz.TZDateTime t = tz.TZDateTime.from(at ?? appNow(), tz.getLocation(id));
  final int minutes = t.timeZoneOffset.inMinutes;
  final String sign = minutes < 0 ? '-' : '+';
  final int abs = minutes.abs();
  final String hh = (abs ~/ 60).toString().padLeft(2, '0');
  final String mm = (abs % 60).toString().padLeft(2, '0');
  final String offset = 'UTC$sign$hh:$mm';
  final String city = id.split('/').last.replaceAll('_', ' ');
  return latin ? '$city | $offset' : '$city | $offset';
}

/// The device's own zone, as an IANA id. Dart does not expose the name, so the
/// current UTC offset is matched against the database and the first zone in
/// [kZoneChoices] that agrees wins; Cairo is first because that is where this
/// app starts. A wrong guess here only matters until the user picks a zone.
String guessDeviceZone() {
  initTimeZones();
  final Duration offset = DateTime.now().timeZoneOffset;
  for (final String id in kZoneChoices) {
    if (tz.getLocation(id).currentTimeZone.offset ~/ 1000 == offset.inSeconds) {
      return id;
    }
  }
  for (final String id in zoneIds) {
    if (tz.getLocation(id).currentTimeZone.offset ~/ 1000 == offset.inSeconds) {
      return id;
    }
  }
  return 'Africa/Cairo';
}
