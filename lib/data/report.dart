// A bug report has one destination and one route.
//
// The report is composed here and POSTed once, as JSON, to the owner's own
// Apps Script web app. There is no mailto, no share sheet and no SMTP: if the
// endpoint does not answer "ok" the app says the send failed and puts the
// composed text on the clipboard so nothing is lost. It never pretends a
// report was delivered.
import 'dart:convert';
import '../core/strings.dart';

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/format.dart';

/// Where a report goes: an HTTPS endpoint the owner hosts (a Google Apps
/// Script web app under his own account). Empty means the feature is not set
/// up yet, and the app says so instead of pretending to send.
///
/// There is no mailto path, no share sheet and no SMTP: the report is POSTed
/// once and the app tells the user what happened.
const String kReportUrl =
    'https://script.google.com/macros/s/AKfycbwl6xTIuis3ZRZvehnf2ylcltWu47D_ZELdzGfVByb0NSAw3_V3V1Ud_Yiz8BDp2JJW/exec';

/// Sent with every report so the endpoint can refuse anything that is not this
/// app. Not a secret - it ships in the APK - just a cheap filter.
const String kReportToken = 'iqra-2026';

/// Kept for the copy the user reads when a send fails, so nothing is lost.
const String kReportEmail = 'mh2151785@gmail.com';

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

bool _isRedirect(int status) =>
    status == 301 ||
    status == 302 ||
    status == 303 ||
    status == 307 ||
    status == 308;

enum ReportOutcome {
  /// The endpoint answered 200 and accepted it.
  sent,

  /// The endpoint answered 200 but refused the report ("no").
  rejected,

  /// No URL is configured yet, so nothing was attempted.
  notConfigured,

  /// Non-200, a timeout, or no network at all.
  failed,
}

class DeviceInfo {
  const DeviceInfo({
    required this.manufacturer,
    required this.model,
    required this.android,
    required this.sdk,
  });
  final String manufacturer;
  final String model;
  final String android;
  final String sdk;

  static const DeviceInfo unknown = DeviceInfo(
    manufacturer: '',
    model: '',
    android: '',
    sdk: '',
  );

  String get oneLine {
    final String device = <String>[
      manufacturer,
      model,
    ].where((String s) => s.trim().isNotEmpty).join(' ');
    if (device.isEmpty && android.isEmpty) return Tr.t('جهاز غير معروف');
    return <String>[
      if (device.isNotEmpty) device,
      if (android.isNotEmpty) Tr.t('أندرويد {v} (SDK {s})', <String, String>{'v': android, 's': sdk}),
    ].join(' | ');
  }
}

/// Reads the device facts once. Never throws: a missing channel is a device
/// we cannot describe, not a reason to lose the report.
Future<DeviceInfo> readDeviceInfo() async {
  try {
    final Map<Object?, Object?>? raw = await _channel
        .invokeMethod<Map<Object?, Object?>>('deviceInfo');
    if (raw == null) return DeviceInfo.unknown;
    return DeviceInfo(
      manufacturer: (raw['manufacturer'] ?? '').toString(),
      model: (raw['model'] ?? '').toString(),
      android: (raw['android'] ?? '').toString(),
      sdk: (raw['sdk'] ?? '').toString(),
    );
  } catch (_) {
    if (kDebugMode)
      debugPrint('deviceInfo unavailable: ${Platform.operatingSystem}');
    return DeviceInfo.unknown;
  }
}

/// The report body: what the app is, what it is running on, and what the user
/// typed. Everything here is either measured or written by the user - nothing
/// is inferred about them.
String composeReport({
  required String userText,
  required DeviceInfo device,
  required String appVersion,
  required String appBuild,
  String? locale,
  String? screen,
  String? theme,
  String? method,
  String? city,
  String? compass,
}) {
  final StringBuffer b = StringBuffer();
  b.writeln(
    userText.trim().isEmpty ? Tr.t('(لم يكتب المستخدم وصفًا)') : userText.trim(),
  );
  b.writeln();
  b.writeln('---');
  // The version and the build are technical identifiers and stay in Latin
  // digits, the same rule the About page and the footer follow: a build id in
  // Arabic-Indic numerals is a build id he has to transliterate before he can
  // compare it with the one I name. Everything else in this body follows his
  // digit preference like every other sentence he sees.
  b.writeln('iqra ${ar(appVersion, latin: true)} (${ar(appBuild, latin: true)})');
  b.writeln(Tr.t('الجهاز: {v}', <String, String>{'v': device.oneLine}));
  if (locale != null) b.writeln(Tr.t('اللغة: {v}', <String, String>{'v': locale}));
  if (screen != null) b.writeln(Tr.t('الشاشة: {v}', <String, String>{'v': screen}));
  if (theme != null) b.writeln(Tr.t('المظهر: {v}', <String, String>{'v': theme}));
  if (method != null) b.writeln(Tr.t('طريقة الحساب: {v}', <String, String>{'v': method}));
  if (city != null) b.writeln(Tr.t('المدينة: {v}', <String, String>{'v': city}));
  if (compass != null) b.writeln(Tr.t('دقة البوصلة عند آخر قراءة: {v}', <String, String>{'v': compass}));
  return b.toString().trimRight();
}

/// Sends the report once. No retries: a failed send is reported, not retried
/// in a loop that could hammer the owner's endpoint.
Future<ReportOutcome> sendReport({
  required String subject,
  required String body,
  http.Client? client,
  String? url,
}) async {
  // [url] exists so tests can exercise the POST without a live endpoint.
  // Production passes nothing and therefore uses [kReportUrl].
  final String target = (url ?? kReportUrl).trim();
  if (target.isEmpty) return ReportOutcome.notConfigured;
  final http.Client c = client ?? http.Client();
  try {
    http.Response res = await c
        .post(
          Uri.parse(target),
          headers: const <String, String>{
            'Content-Type': 'application/json; charset=utf-8',
          },
          body: jsonEncode(<String, String>{
            'token': kReportToken,
            'subject': subject,
            'body': body,
          }),
        )
        .timeout(const Duration(seconds: 12));

    // Apps Script answers the POST with a 302 to script.googleusercontent.com
    // and only that followed request returns the verdict. Dart's own client
    // follows redirects for GET but hands back the 302 itself for a POST, so
    // the hop is taken here, with a GET, exactly as a normal client would. It
    // is never re-POSTed: the endpoint answers a POSTed redirect with 405.
    int hops = 0;
    while (_isRedirect(res.statusCode) && hops < 3) {
      final String? location = res.headers['location'];
      if (location == null || location.isEmpty) break;
      res = await c
          .get(Uri.parse(target).resolve(location))
          .timeout(const Duration(seconds: 12));
      hops++;
    }
    if (res.statusCode != 200) return ReportOutcome.failed;
    // The endpoint answers exactly "ok" when the report reached the sheet and
    // exactly "no" when it refused it (wrong token, quota, sheet gone). The
    // Apps Script redirect is followed by the client in the ordinary way - a
    // 302 answered with a GET - so a 200 with any other body means we cannot
    // say the report landed, and an unconfirmed report is not a delivery.
    final String answer = res.body.trim();
    if (answer == 'ok') return ReportOutcome.sent;
    if (answer == 'no') return ReportOutcome.rejected;
    return ReportOutcome.failed;
  } catch (_) {
    return ReportOutcome.failed;
  } finally {
    if (client == null) c.close();
  }
}
