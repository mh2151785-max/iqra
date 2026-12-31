// A backup that has never been read is not a backup: the one moment it matters
// is the moment it cannot be tested. So a written file is read back and put
// through the restore path's own check before it is offered.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/backup.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a written backup reads back and passes the restore check', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mushafStep': 2,
      'language': 'ar',
    });
    final Directory dir = await Directory.systemTemp.createTemp('iqra-bk');
    BackupService.instance.dirOverride = () => dir;

    final BackupFile b = await BackupService.instance.create();
    final File f = File(b.path);
    expect(await f.exists(), isTrue, reason: 'the file is on disk');
    expect(b.bytes, greaterThan(0));

    final String text = await f.readAsString();
    expect(() => BackupService.instance.validate(text), returnsNormally,
        reason: 'what was written is what the restore path accepts');
    expect(text.contains('"prefs"'), isTrue);

    await dir.delete(recursive: true);
  });
}
