// The qibla and the prayer times come from one place, and the screen says which
// place that is.
//
// Until 1.3.39 both were computed from whatever was stored, which on an install
// that never set a location was the Cairo default - and nothing said so. He
// opened the qibla, travelled, opened it again, and the needle had not moved.
// These cases hold the rules: a fix may move the stored place, a city he chose
// by hand may never be moved, and both the bearing and the times follow the one
// that is stored.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/place.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart' show qiblaBearing;

const double _istanbulLat = 41.0082, _istanbulLng = 28.9784;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('a city he chose by hand is never moved by a fix', () async {
    final Settings s = Settings.instance;
    await s.setCity(const City('القاهرة', 'مصر', 30.0444, 31.2357, 'egyptian'));
    expect(s.locationEverChosen, isTrue);
    expect(s.locationFromGps, isFalse);

    final PlaceRefresh r = placeRefreshFor(
      lat: _istanbulLat,
      lng: _istanbulLng,
      storedLat: s.lat,
      storedLng: s.lng,
      fromGps: s.locationFromGps,
      everChosen: s.locationEverChosen,
    );
    expect(r, PlaceRefresh.handPicked,
        reason: 'his choice is a decision, not a stale default');

    // And the same through the write path: nothing changes.
    final PlaceRefresh applied =
        await applyPlaceFix(lat: _istanbulLat, lng: _istanbulLng);
    expect(applied, PlaceRefresh.handPicked);
    expect(s.lat, closeTo(30.0444, 0.0001));
    expect(s.locationFromGps, isFalse);
  });

  test('six kilometres is somewhere else, one is not', () {
    // Cairo, and a point about 1 km and about 6 km north of it.
    const double lat = 30.0444, lng = 31.2357;
    final PlaceRefresh near = placeRefreshFor(
      lat: lat + 0.009, // ~1.0 km
      lng: lng,
      storedLat: lat,
      storedLng: lng,
      fromGps: true,
      everChosen: true,
    );
    final PlaceRefresh far = placeRefreshFor(
      lat: lat + 0.054, // ~6.0 km
      lng: lng,
      storedLat: lat,
      storedLng: lng,
      fromGps: true,
      everChosen: true,
    );
    expect(near, PlaceRefresh.closeEnough, reason: 'GPS noise is not a move');
    expect(far, PlaceRefresh.store);
    expect(distanceKm(lat, lng, lat + 0.054, lng), greaterThan(5));
    expect(distanceKm(lat, lng, lat + 0.009, lng), lessThan(5));
  });

  test('the bearing and the prayer times move with the place', () async {
    final Settings s = Settings.instance;
    // A fresh install: the Cairo default, and nothing has said so.
    expect(s.locationEverChosen, isFalse);
    final double bearingCairo = qiblaBearing(s.lat, s.lng);
    PrayerService.instance.compute();
    final DateTime fajrCairo = PrayerService.instance.today[PrayerSlot.fajr]!;

    final PlaceRefresh r =
        await applyPlaceFix(lat: _istanbulLat, lng: _istanbulLng);
    expect(r, PlaceRefresh.store);
    expect(s.locationFromGps, isTrue, reason: 'the fix was written down');
    expect(s.lat, closeTo(_istanbulLat, 0.0001));

    final double bearingIstanbul = qiblaBearing(s.lat, s.lng);
    expect((bearingIstanbul - bearingCairo).abs(), greaterThan(5),
        reason: 'Cairo faces the qibla about 136 degrees, Istanbul about 152');

    PrayerService.instance.compute();
    final DateTime fajrIstanbul =
        PrayerService.instance.today[PrayerSlot.fajr]!;
    expect(fajrIstanbul.isAtSameMomentAs(fajrCairo), isFalse,
        reason: 'the times follow the same coordinates as the bearing');
  });

  test('the line under the dial names the place, in every case', () {
    expect(
      qiblaPlaceLine(
          fromGps: true,
          city: 'القاهرة',
          refused: false,
          failed: false,
          handPicked: false),
      contains('موقعك'),
    );
    expect(
      qiblaPlaceLine(
          fromGps: false,
          city: 'الإسكندرية',
          refused: true,
          failed: false,
          handPicked: false),
      contains('الإسكندرية'),
      reason: 'a refusal still says which place the bearing belongs to',
    );
    expect(
      qiblaPlaceLine(
          fromGps: false,
          city: 'الإسكندرية',
          refused: false,
          failed: true,
          handPicked: false),
      contains('الإسكندرية'),
    );
    expect(
      qiblaPlaceLine(
          fromGps: false,
          city: 'أسوان',
          refused: false,
          failed: false,
          handPicked: true),
      contains('أسوان'),
      reason: 'a city he chose is named as his',
    );
  });
}
