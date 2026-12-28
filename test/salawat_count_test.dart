// The count is the control, and the times follow it.
//
// Until 28 December the two were independent: the count was stored and never
// read, the times were what the scheduler armed. Choosing 3 with five times
// listed fired five; choosing 5 with no times fired none while the screen said
// the reminder was on. He asked for the count to generate the times, so the
// invariant these tests hold is: after any edit, the number of times equals the
// count, and a count can never sit over an empty list.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('choosing a count writes exactly that many times', () async {
    for (final int n in <int>[1, 2, 3, 4, 5]) {
      await Settings.instance.setSalawatPerDay(n);
      expect(Settings.instance.salawatPerDay, n);
      expect(Settings.instance.salawatTimes.length, n,
          reason: 'count $n must produce $n times, not a number and a list '
              'that disagree');
    }
  });

  test('the times sit in the waking day and are in order', () async {
    await Settings.instance.setSalawatPerDay(5);
    final List<int> times = Settings.instance.salawatTimes;
    expect(times.first, greaterThanOrEqualTo(8 * 60));
    expect(times.last, lessThanOrEqualTo(22 * 60));
    for (int i = 1; i < times.length; i++) {
      expect(times[i], greaterThan(times[i - 1]),
          reason: 'the list is a day in order, not a bag of minutes');
    }
  });

  test('removing a time lowers the count with it', () async {
    await Settings.instance.setSalawatPerDay(4);
    await Settings.instance.removeSalawatTime(1);
    expect(Settings.instance.salawatTimes.length, 3);
    expect(Settings.instance.salawatPerDay, 3,
        reason: 'the count must follow the list, or the screen promises four '
            'reminders and fires three');
  });

  test('removing the last time leaves one, never an empty list under a count',
      () async {
    await Settings.instance.setSalawatPerDay(1);
    await Settings.instance.removeSalawatTime(0);
    expect(Settings.instance.salawatTimes.length, 1,
        reason: 'an empty list with a count set is the state that made the '
            'reminder silently fire nothing');
    expect(Settings.instance.salawatPerDay, 1);
  });

  test('the list cannot grow past the count cap', () async {
    await Settings.instance.setSalawatPerDay(5);
    final bool added = await Settings.instance.addSalawatTime(7 * 60);
    expect(added, isFalse, reason: 'five is the most the count offers');
    expect(Settings.instance.salawatTimes.length, 5);
  });

  test('adding a time raises the count', () async {
    await Settings.instance.setSalawatPerDay(2);
    final bool added = await Settings.instance.addSalawatTime(20 * 60);
    expect(added, isTrue);
    expect(Settings.instance.salawatTimes.length, 3);
    expect(Settings.instance.salawatPerDay, 3);
  });
}
