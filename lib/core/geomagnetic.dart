// Magnetic declination: the angle between magnetic north (what the phone's
// magnetometer reports) and true north (what the qibla bearing is measured
// from). Without it the needle points at the wrong place by the local
// declination - about 4.5 degrees east in Cairo, up to 20 degrees at high
// latitudes.
//
// The number comes from the platform's World Magnetic Model implementation
// (android.hardware.GeomagneticField), asked over the channel the rest of the
// app already uses. When the platform cannot answer, this returns null and the
// qibla screen says the needle is on magnetic north instead of pretending.
import 'dart:math' as math;
import 'strings.dart';

import 'package:flutter/services.dart';
import 'clock.dart';

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

/// Degrees east of true north at this place and time, or null when the
/// platform has no answer.
Future<double?> magneticDeclination({
  required double lat,
  required double lng,
  double altitude = 0,
  DateTime? at,
}) async {
  try {
    final double? v = await _channel.invokeMethod<double>('declination', <String, Object>{
      'lat': lat,
      'lng': lng,
      'altitude': altitude,
      'time': (at ?? appNow()).millisecondsSinceEpoch,
    });
    if (v == null || !v.isFinite) return null;
    return v;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

/// A magnetometer heading turned into a heading from true north.
/// With no declination available the magnetic heading is returned unchanged,
/// which is exactly what the fallback label promises.
double trueHeadingFrom(double magneticHeading, double? declinationEast) {
  final double h = magneticHeading + (declinationEast ?? 0);
  return (h % 360 + 360) % 360;
}

/// What the compass says about its own needle. Null means "say nothing": the
/// needle is on true north, which is what the number says too.
String? compassCaption({
  required bool sensorMissing,
  required bool declinationTried,
  required double? declination,
}) {
  if (sensorMissing || !declinationTried || declination != null) return null;
  return Tr.t('السهم على الشمال المغناطيسي، والرقم على الشمال الحقيقي.');
}

/// The compass azimuth of the phone's own forward direction, in degrees from
/// magnetic north, from the raw magnetometer and accelerometer vectors.
///
/// The magnetometer alone gives the heading only while the phone is perfectly
/// level: `atan2(y, x)` on the raw field is the angle of the field in the
/// device's own frame, and the moment the phone is tilted - which is how a man
/// holds it to pray - that frame is no longer the horizontal plane, so the
/// reading drifts by tens of degrees and the drift depends on which way he
/// faces. That is the error that put the needle about thirty degrees out.
///
/// The horizontal component of the field is recovered the way the platform does
/// it: cross the field with gravity to get the east axis, cross the field with
/// that east axis to get north, and measure the angle in that horizontal plane.
/// Gravity is the accelerometer's own vector, so the answer does not depend on
/// how the phone is held, only on which way it points.
double compassAzimuth({
  required double magX,
  required double magY,
  required double magZ,
  required double gravX,
  required double gravY,
  required double gravZ,
}) {
  // The accelerometer reads the reaction to gravity: its vector points out of
  // the screen, so it is the phone's own "up".
  final double gNorm = math.sqrt(gravX * gravX + gravY * gravY + gravZ * gravZ);
  if (gNorm < 1e-6) return double.nan;
  final double ux = gravX / gNorm;
  final double uy = gravY / gNorm;
  final double uz = gravZ / gNorm;

  // The field's horizontal part: the field minus its component along "up".
  final double dot = magX * ux + magY * uy + magZ * uz;
  final double nx = magX - dot * ux;
  final double ny = magY - dot * uy;
  final double nz = magZ - dot * uz;
  final double nNorm = math.sqrt(nx * nx + ny * ny + nz * nz);
  if (nNorm < 1e-6) return double.nan;
  final double nX = nx / nNorm;
  final double nY = ny / nNorm;
  final double nZ = nz / nNorm;

  // East = north x up. The phone's forward direction is its own +y axis, so the
  // heading is the angle from north to that axis, clockwise seen from above.
  final double ey = nZ * ux - nX * uz;
  final double deg = math.atan2(ey, nY) * 180 / math.pi;
  return (deg + 360) % 360;
}

/// One reading of the platform's fused compass.
/// The platform's own accuracy verdict from the most recent compass reading
/// (0 unreliable .. 3 high), kept for the bug report. -1 until one arrives.
int lastCompassAccuracy = -1;

class CompassReading {
  const CompassReading(this.azimuth, this.accuracy, this.hasSensor);
  /// Degrees from magnetic north, or null before the first sample.
  final double? azimuth;
  /// The sensor's own accuracy, as SensorManager reports it: 0 unreliable,
  /// 1 low, 2 medium, 3 high. -1 means it has not said yet.
  final int accuracy;
  final bool hasSensor;

  /// Whether a direction is worth drawing at all. Below medium the platform is
  /// telling us it does not trust its own answer, and a confident needle at that
  /// point is worse than an honest "I do not know".
  bool get reliable => hasSensor && accuracy >= 2 && azimuth != null;
}

Future<void> compassStart() async {
  try {
    await _channel.invokeMethod<void>('headingStart');
  } catch (_) {}
}

Future<void> compassStop() async {
  try {
    await _channel.invokeMethod<void>('headingStop');
  } catch (_) {}
}

Future<CompassReading> compassRead() async {
  try {
    final Map<String, dynamic>? r =
        await _channel.invokeMapMethod<String, dynamic>('heading');
    final num? a = r?['azimuth'] as num?;
    return CompassReading(
      a == null || a < 0 ? null : a.toDouble(),
      (r?['accuracy'] as num?)?.toInt() ?? -1,
      r?['has'] == true,
    );
  } catch (_) {
    return const CompassReading(null, -1, false);
  }
}

/// A One Euro filter for the compass heading, in degrees.
///
/// The needle used to be smoothed with a fixed weight per sample, which forces
/// the owner to choose between two faults: a heavy weight that lags behind a
/// slow aim, or a light one that lets the magnetometer's noise through and
/// makes the needle tremble. A fixed weight cannot be both quiet and quick,
/// because both are the same number.
///
/// A One Euro filter splits them by speed. The cutoff frequency rises with how
/// fast the heading is moving: during a turn the filter is almost wide open, so
/// the needle follows with no perceptible lag, and when the phone is still the
/// cutoff drops and the reading is held steady. Same samples, two behaviours,
/// no switching between them.
///
/// Three parameters, all tunable by feel on a phone:
///  - [minCutoff], in Hz, is how hard a still reading is held. Lower is calmer
///    and slower to start moving; higher lets the first hint of a turn through.
///  - [beta] is how quickly the cutoff opens with speed, in Hz per (deg/s).
///    Higher is more responsive during a turn and less quiet while still.
///  - [dcutoff], in Hz, smooths the speed estimate itself, so one noisy sample
///    cannot yank the cutoff open. Usually left at 1.
class HeadingFilter {
  HeadingFilter({
    this.minCutoff = 1.2,
    this.beta = 0.035,
    this.dcutoff = 1.0,
  });

  final double minCutoff;
  final double beta;
  final double dcutoff;

  double? _x; // the filtered angle, unwrapped so it can pass 0/360 smoothly
  double _dx = 0; // the filtered rate of change, degrees per second

  /// Feed one sample. [degrees] may be any angle; [dt] is the time since the
  /// previous sample.
  double apply(double degrees, Duration dt) {
    final double seconds = dt.inMicroseconds / 1e6;
    if (_x == null || seconds <= 0) {
      _x = degrees;
      _dx = 0;
      return _wrap(degrees);
    }
    // Unwrap: the shortest arc from the last value, so 359 -> 1 is a two degree
    // step and not a 358 degree one.
    double d = (degrees - _wrap(_x!)) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    final double x = _x! + d;

    final double rawRate = (x - _x!) / seconds;
    _dx = _lowPass(rawRate, _dx, _alpha(dcutoff, seconds));
    final double cutoff = minCutoff + beta * _dx.abs();
    final double filtered = _lowPass(x, _x!, _alpha(cutoff, seconds));
    _x = filtered;
    return _wrap(filtered);
  }

  /// Forget the history, for a real reset (the platform's own calibration
  /// request, or a reading that was unusable).
  void reset() {
    _x = null;
    _dx = 0;
  }

  static double _alpha(double cutoff, double dt) {
    final double tau = 1.0 / (2 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }

  static double _lowPass(double value, double previous, double a) =>
      a * value + (1 - a) * previous;

  static double _wrap(double deg) => (deg % 360 + 360) % 360;
}

/// Where the Kaaba mark sits on the dial, in degrees clockwise from the top of
/// the phone.
///
/// The ring turns by the heading and the mark is set into it at the qibla
/// bearing, so what the hand sees is the plain difference between the two:
/// bearing - heading. Positive is to the right of the top, negative to the left,
/// and zero means the mark is under the pointer. This is the same quantity the
/// difference line prints, from the same two numbers, so the mark and the number
/// cannot disagree - which is the one thing about this screen that must be true
/// before anything else is believed.
double qiblaMarkerAngle(double bearing, double? heading) {
  if (heading == null) return _wrap180(bearing);
  return _wrap180(bearing - heading);
}

double _wrap180(double d) {
  double v = d % 360;
  if (v > 180) v -= 360;
  if (v < -180) v += 360;
  return v;
}
