// The update check, headless.
//
// Every case here is one the person would notice if it were wrong: a notice
// that never appears, a notice that appears for the version they already have,
// a dismissed notice that comes back on the next launch, a failed request that
// turns into a loop of requests - and, the one that shipped broken in 1.3.24,
// a screen saying «محدّث» when the app had not actually compared anything.
import 'dart:async';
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


/// Answers only when the test lets it, so the frame of the press can be
/// inspected.
class _SlowClient extends http.BaseClient {
  final Completer<void> _gate = Completer<void>();
  void release() => _gate.complete();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await _gate.future;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(_release('v1.3.6'))),
      200,
      headers: const <String, String>{'content-type': 'application/json'},
    );
  }
}

/// Never answers at all: the socket that hangs, which is what made the press
/// feel stuck.
class _HangingClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      Completer<http.StreamedResponse>().future;
}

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
    UpdateCheck.instance.state = UpdateState.unknown;
    UpdateCheck.instance.latestSeen = null;
  });

  /// A check that happened [ago], so a run now is or is not inside the window.
  Map<String, Object> checked(Duration ago) => <String, Object>{
        'updateCheckedAt':
            DateTime.now().subtract(ago).millisecondsSinceEpoch,
      };

  Map<String, Object> lastDay() => checked(const Duration(hours: 25));

  test('a newer release shows the line and says so', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    final _FakeClient c = _FakeClient(body: _release('v1.3.6'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1);
    expect(UpdateCheck.instance.available, '1.3.6');
    expect(UpdateCheck.instance.showing, isTrue);
    expect(UpdateCheck.instance.state, UpdateState.update,
        reason: 'the row reads the state, so the check has to set it');
    expect(UpdateCheck.instance.rowSubtitle, contains('1.3.6'));
  });

  test('the version already installed shows nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.5')));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(UpdateCheck.instance.state, UpdateState.current);
  });

  test('an older tag on the release shows nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.4+17')));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(UpdateCheck.instance.state, UpdateState.current);
  });

  test('a check ten minutes old is not repeated: a quarter of an hour is the '
      'window', () async {
    SharedPreferences.setMockInitialValues(checked(const Duration(minutes: 10)));
    final _FakeClient c = _FakeClient(body: _release('v1.3.6'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 0, reason: 'inside the window the answer still stands');
  });

  test('a check twenty minutes old is repeated', () async {
    // The rule that was wrong: a day of silence meant a release published
    // while the app was open was invisible until tomorrow.
    SharedPreferences.setMockInitialValues(checked(const Duration(minutes: 20)));
    final _FakeClient c = _FakeClient(body: _release('v1.3.6'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1);
    expect(UpdateCheck.instance.available, '1.3.6');
  });

  test('a package that will not report its version is «could not check», never '
      '«up to date»', () async {
    // The defect he hit: the comparison ran against an empty string, decided
    // the app was current, and stamped the window - so the truth stayed hidden
    // even after the platform answered.
    AppVersion.name = '';
    AppVersion.code = '';
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakeClient c = _FakeClient(body: _release('v99.0.0'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1);
    expect(UpdateCheck.instance.state, UpdateState.failed);
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.rowSubtitle, 'تعذّر الفحص');
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('updateCheckedAt'), isNull,
        reason: 'nothing was compared, so no success may be recorded');
  });

  test('before any check the row does not claim to be current', () {
    UpdateCheck.instance.state = UpdateState.unknown;
    expect(UpdateCheck.instance.rowSubtitle, 'لم يُفحص بعد');
  });

  test('dismissing hides the line for this session only', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: _release('v1.3.6')));
    expect(UpdateCheck.instance.showing, isTrue);
    UpdateCheck.instance.dismiss();
    expect(UpdateCheck.instance.showing, isFalse);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getString('updateDismissed'), isNull,
        reason: '«لاحقًا» is not «never»: the card returns on the next launch');
    // The next launch is a fresh process, which is a fresh in-memory state.
    UpdateCheck.instance.snoozedVersion = null;
    expect(UpdateCheck.instance.showing, isTrue);
  });

  test('a failure is not a check: no stamp, and it retries after five minutes',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakeClient c = _FakeClient(throwIt: true);
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(UpdateCheck.instance.state, UpdateState.failed);
    expect(c.calls, 1);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('updateCheckedAt'), isNull,
        reason: 'a failed request must not be recorded as a successful check');

    // Inside the retry window it must not reach the network again.
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1, reason: 'at most one attempt per five minutes');

    // Past it, it is allowed to try, and a success now counts.
    await p.setInt('updateAttemptAt',
        DateTime.now().subtract(const Duration(minutes: 6)).millisecondsSinceEpoch);
    final _FakeClient ok = _FakeClient(body: _release('v99.0.0'));
    await UpdateCheck.instance.maybeCheck(client: ok);
    expect(ok.calls, 1, reason: 'the retry must reach the network');
    expect(p.getInt('updateCheckedAt'), isNotNull,
        reason: 'a successful comparison is what gets recorded');
    expect(UpdateCheck.instance.state, UpdateState.update);
  });

  test('a 404 while no release exists says nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance.maybeCheck(
        client: _FakeClient(status: 404, body: '{"message":"Not Found"}'));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(UpdateCheck.instance.state, UpdateState.failed);
  });

  test('a malformed body says nothing', () async {
    SharedPreferences.setMockInitialValues(lastDay());
    await UpdateCheck.instance
        .maybeCheck(client: _FakeClient(body: 'not json at all'));
    expect(UpdateCheck.instance.available, isNull);
    expect(UpdateCheck.instance.showing, isFalse);
    expect(UpdateCheck.instance.state, UpdateState.failed);
  });

  test('a fresh install asks on its first launch', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakeClient c = _FakeClient(body: _release('v99.0.0'));
    await UpdateCheck.instance.maybeCheck(client: c);
    expect(c.calls, 1, reason: 'the first launch is a real check');
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getInt('updateCheckedAt'), isNotNull);
    expect(UpdateCheck.instance.showing, isTrue);
  });

  test('checkNow always asks, and it is a real check', () async {
    SharedPreferences.setMockInitialValues(checked(const Duration(minutes: 1)));
    final _FakeClient c = _FakeClient(body: _release('v1.3.6'));
    await UpdateCheck.instance.checkNow(client: c);
    expect(c.calls, 1, reason: 'a press that does nothing is not a check');
    expect(UpdateCheck.instance.state, UpdateState.update);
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
    // Numeric, not textual: a string comparison calls 1.3.10 older than 1.3.9.
    expect(UpdateCheck.isNewer('v1.10.0', '1.9.9'), isTrue);
    expect(UpdateCheck.isNewer('v1.3.24', '1.3.24'), isFalse);
    expect(UpdateCheck.isNewer('v1.3.100', '1.3.99'), isTrue);
  });
  test('the press shows that it is working on the same frame', () async {
    // The row has to change on the frame of the press: «الفحص جارٍ» plus a
    // spinner. It used to look exactly as it did before the press (owner, 30
    // December: the press felt laggy and gave no sign it had been heard).
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _SlowClient slow = _SlowClient();
    final Future<void> done = UpdateCheck.instance.checkNow(client: slow);
    expect(UpdateCheck.instance.state, UpdateState.checking);
    expect(UpdateCheck.instance.rowSubtitle, 'جارٍ الفحص…');
    slow.release();
    await done;
    expect(UpdateCheck.instance.state, UpdateState.update);
  });

  test('a request that never answers is a failure after eight seconds, and the '
      'screen is never held', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _HangingClient hang = _HangingClient();
    final Stopwatch w = Stopwatch()..start();
    await UpdateCheck.instance.checkNow(client: hang);
    w.stop();
    expect(UpdateCheck.instance.state, UpdateState.failed);
    expect(UpdateCheck.instance.rowSubtitle, 'تعذّر الفحص');
    expect(w.elapsed, lessThan(const Duration(seconds: 12)),
        reason: 'the request has a timeout of its own: eight seconds');
  });

  test('the first check the app makes on its own puts the card on home with no '
      'press at all', () async {
    // What he saw: a release was published and nothing appeared. This is the
    // whole path - the call the app makes when it opens, a published tag newer
    // than the installed build, and the card on the home screen - with nobody
    // touching anything.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    UpdateCheck.testClient = _FakeClient(body: _release('v1.3.25'));
    addTearDown(() => UpdateCheck.testClient = null);
    await UpdateCheck.instance.maybeCheck();
    expect(UpdateCheck.instance.available, '1.3.25');
    expect(UpdateCheck.instance.showing, isTrue);
    expect(UpdateCheck.instance.state, UpdateState.update);
  });

}
