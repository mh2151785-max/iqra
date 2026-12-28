// The update notice, headless.
//
// Every case here is one the person would notice if it were wrong: a notice
// that never appears, a notice that appears for the version they already have,
// a dismissed notice that comes back, and a failed request that turns into a
// loop of requests or an error on screen.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/version.dart';
import 'package:iqra/data/update_check.dart';

class _FakeClient extends http.BaseClient {
  _FakeClient({this.status = 200, this.body = '{}', this.throwIt = false});
  final int status;
  final String body;
  final bool throwIt;
  int calls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    if (throwIt) throw const SocketFailure();
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      status,
      headers: const <String, String>{'content-type': 'application/json'},
    );
  }
}

class SocketFailure implements Exception {
  const SocketFailure();
}

String _release(String tag) => jsonEncode(<String, Object?>{
      'tag_name': tag,
      'name': 'IQRA $tag',
      'assets': <Object?>[],
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The installed package's own version, which the About page reads from the
  // platform. Set here the way the platform would report it.
  setUp(() {
    AppVersion.name = '1.3.5';
    AppVersion.code = '18';
    UpdateCheck.instance.available = null;
    UpdateCheck.instance.snoozedVersion = null;
    UpdateCheck.instance.snoozedUntil = null;
  });

  // A check that happened yesterday, so today's run is not the first day.
  Map<String, Object> lastDay() => <String, Object>{
        'updateCheckedAt':
            DateTime.now().subtract(const Duration(hours: 25)).millisecondsSinceEpoch,
      };

  test('a newer release shows the line', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    final _FakeClient c = _FakeClient(body: _release('v1.3.6'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1);
    expect(UpdateCheck.instance.available, '1.3.6');
    expect(UpdateCheck.instance.showing, isTrue);
  });

  test('the version already installed shows nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.5')));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
  });

  test('an older tag on the release shows nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.4+17')));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
  });

  test('a dismissed version does not come back', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ...lastDay(),
      'updateDismissed': '1.3.6',
    });
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.6')));
    expect(UpdateCheck.instance.available, '1.3.6');
    expect(UpdateCheck.instance.showing, isFalse,
        reason: 'he has already said no to this version');
  });

  test('dismissing stores the version and hides the line', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.6')));
    expect(UpdateCheck.instance.showing, isTrue);
    await UpdateCheck.instance.dismiss();
    expect(UpdateCheck.instance.showing, isFalse);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getString('updateDismissed'), '1.3.6');
  });

  test('a failure is not a check: the stamp stays and an hour later it retries',
      () async {
    // The rule this pins is the one that was wrong: a dropped request must not
    // buy a day of silence.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakeClient c = _FakeClient(throwIt: true);
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(c.calls, 1);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('updateCheckedAt'), isNull,
        reason: 'a failed request must not be recorded as a successful check');

    // Within the hour it must not reach the network again.
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1, reason: 'at most one attempt an hour');

    // An hour later it is allowed to try, and a success now counts.
    await p.setInt('updateAttemptAt',
        DateTime.now().subtract(const Duration(minutes: 61)).millisecondsSinceEpoch);
    final _FakeClient ok = _FakeClient(body: _release('v99.0.0'));
    await UpdateCheck.instance.maybeCheck(client: ok);
    expect(ok.calls, 1, reason: 'the retry after an hour must reach the network');
    expect(p.getInt('updateCheckedAt'), isNotNull,
        reason: 'a successful answer is what gets recorded');
  });

  test('a 404 while no release exists says nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(status: 404, body: '{"message":"Not Found"}'));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
  });

  test('a malformed body says nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: 'not json at all'));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
  });

  test('a fresh install asks on its first launch', () async {
    // There is no day-long silence any more: the card never blocks anything, so
    // a new install that is offered a newer version is being told the truth.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakeClient c = _FakeClient(body: _release('v99.0.0'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1, reason: 'the first launch is a real check');
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('updateCheckedAt'), isNotNull);
    expect(UpdateCheck.instance.showing, isTrue);
  });

  test('the version comparison reads tags the way releases are named', () {
    expect(UpdateCheck.isNewer('v1.3.6', '1.3.5'), isTrue);
    expect(UpdateCheck.isNewer('v1.3.6+19', '1.3.5'), isTrue);
    expect(UpdateCheck.isNewer('1.3.6', '1.3.5'), isTrue);
    expect(UpdateCheck.isNewer('v1.3.5', '1.3.5'), isFalse);
    expect(UpdateCheck.isNewer('v1.4', '1.3.9'), isTrue);
    expect(UpdateCheck.isNewer('v1.3.10', '1.3.9'), isTrue);
    expect(UpdateCheck.isNewer('v2.0.0', '1.99.99'), isTrue);
    expect(UpdateCheck.isNewer('v1.2.9', '1.3.0'), isFalse);
  });
}
