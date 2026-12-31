// Where the app thinks he is standing, and how honest it is about it.
//
// The prayer times and the qibla are both computed from the same two numbers in
// settings, and until 1.3.39 those numbers were whatever was last saved - the
// Cairo default on an install that never set a location, and nothing said so.
// He opened the qibla, walked, opened it again and the needle had not moved,
// because nothing had ever asked the platform where he was.
//
// The rules here are pure so they can be proved without a phone: when a fix may
// replace what is stored, and what the screen says about the place the bearing
// belongs to. The platform call lives in [refreshPlaceFromDevice].
import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import 'strings.dart';
import '../data/prayer.dart';
import 'settings.dart';

/// How far he must have moved before a fix is worth writing down. Five
/// kilometres is far more than GPS noise (tens of metres) and far less than any
/// journey that changes a prayer time by a minute.
const double kPlaceMoveKm = 5;

/// What a fix means for the stored place.
enum PlaceRefresh {
  /// He picked this city by hand. It is his, and no automatic fix may move it.
  handPicked,

  /// He has not moved far enough for the answer to change.
  closeEnough,

  /// He is somewhere else: write it down.
  store,
}

/// Great-circle distance in kilometres.
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const double r = 6371.0;
  final double dLat = (lat2 - lat1) * math.pi / 180;
  final double dLng = (lng2 - lng1) * math.pi / 180;
  final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(a)));
}

/// Whether a fix at [lat],[lng] may replace the stored place.
PlaceRefresh placeRefreshFor({
  required double lat,
  required double lng,
  required double storedLat,
  required double storedLng,
  required bool fromGps,
  required bool everChosen,
}) {
  // A city he chose from the list is a decision, not a stale default: the app
  // never quietly moves it.
  if (everChosen && !fromGps) return PlaceRefresh.handPicked;
  final double moved = distanceKm(lat, lng, storedLat, storedLng);
  return moved >= kPlaceMoveKm ? PlaceRefresh.store : PlaceRefresh.closeEnough;
}

/// Writes a fix down if the rules allow it, and recomputes the prayer times with
/// it. One function for both screens, so the times and the qibla can never be
/// computed from two different places.
Future<PlaceRefresh> applyPlaceFix({
  required double lat,
  required double lng,
}) async {
  final Settings s = Settings.instance;
  final PlaceRefresh decision = placeRefreshFor(
    lat: lat,
    lng: lng,
    storedLat: s.lat,
    storedLng: s.lng,
    fromGps: s.locationFromGps,
    everChosen: s.locationEverChosen,
  );
  if (decision == PlaceRefresh.store) {
    await s.setGpsLocation(lat, lng);
    PrayerService.instance.compute();
  }
  return decision;
}

/// What came of asking the platform where he is.
enum PlaceResult {
  /// A fix was taken and, if he had moved, written down.
  updated,

  /// He said no to the location permission.
  refused,

  /// The permission is there but the platform gave no position in time.
  failed,

  /// He picked the city himself, so nothing was asked.
  notAsked,
}

/// Asks the platform where he is and applies the answer.
///
/// The permission is asked here, when the qibla screen opens: the screen is
/// meaningless without a place, and the owner's decision (31 December) is that
/// it asks rather than showing a silent Cairo number. A refusal is not a dead
/// end - the screen then says which place the bearing belongs to.
Future<PlaceResult> refreshPlaceFromDevice() async {
  final Settings s = Settings.instance;
  if (s.locationEverChosen && !s.locationFromGps) return PlaceResult.notAsked;
  try {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return PlaceResult.refused;
    }
    // The last known position first: it is free and instant, and it is right
    // whenever the phone has moved at all since the last fix. Then a fresh
    // low-accuracy fix, which is enough for a bearing and a prayer time and
    // costs a fraction of a high-accuracy one.
    final Position? last = await Geolocator.getLastKnownPosition();
    if (last != null) {
      await applyPlaceFix(lat: last.latitude, lng: last.longitude);
    }
    final Position fresh = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
      ),
    ).timeout(const Duration(seconds: 12));
    await applyPlaceFix(lat: fresh.latitude, lng: fresh.longitude);
    return PlaceResult.updated;
  } catch (_) {
    return PlaceResult.failed;
  }
}

/// The line under the qibla dial that says which place the bearing belongs to.
///
/// A bearing with no place on it is a number he has to trust; this is the
/// sentence that lets him check it instead.
String qiblaPlaceLine({
  required bool fromGps,
  required String city,
  required bool refused,
  required bool failed,
  required bool handPicked,
}) {
  if (fromGps) return Tr.t('القبلة محسوبة من موقعك الحالي. اضغط لتغيير الموقع.');
  if (handPicked) {
    return Tr.t('القبلة محسوبة من {city}، وهي المدينة التي اخترتها. اضغط لتغييرها.',
        <String, String>{'city': city});
  }
  if (refused) {
    return Tr.t(
        'القبلة محسوبة من {city}، لا من موقعك: لم يُسمح بالموقع. اضغط لتغيير الموقع.',
        <String, String>{'city': city});
  }
  if (failed) {
    return Tr.t('تعذّر تحديد موقعك. القبلة محسوبة من {city}. اضغط لتغيير الموقع.',
        <String, String>{'city': city});
  }
  return Tr.t('القبلة محسوبة من {city}. اضغط لتغيير الموقع.',
      <String, String>{'city': city});
}
