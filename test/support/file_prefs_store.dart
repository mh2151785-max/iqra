// A shared_preferences backend that lives in one file this test owns.
//
// The two-process proofs (khatma, hifz) need a store that survives a process
// boundary, and the plugin's default store is the tester's global file: it
// keeps whatever the previous run left behind, so a full run passes or fails
// depending on the order the files happen to sort in, and one half run alone
// reads a stranger's data. This store is pointed at a path under the system
// temp directory that the pair owns, so a run cannot see a previous run.
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class FilePrefsStore extends SharedPreferencesStorePlatform {
  FilePrefsStore(this.file);

  final File file;

  Map<String, Object> _read() {
    if (!file.existsSync()) return <String, Object>{};
    final Object? data = jsonDecode(file.readAsStringSync());
    if (data is! Map) return <String, Object>{};
    return data.cast<String, Object>();
  }

  void _write(Map<String, Object> values) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(values));
  }

  @override
  Future<bool> clear() async {
    _write(<String, Object>{});
    return true;
  }

  @override
  Future<Map<String, Object>> getAll() async => _read();

  @override
  Future<bool> remove(String key) async {
    final Map<String, Object> values = _read()..remove(key);
    _write(values);
    return true;
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    final Map<String, Object> values = _read()..[key] = value;
    _write(values);
    return true;
  }
}

/// The directory the khatma proof owns, and its freshness marker.
Directory khatmaStoreDir() =>
    Directory('${Directory.systemTemp.path}/iqra-khatma-pair');

File khatmaStoreMarker(Directory dir) => File('${dir.path}/run.marker');

File khatmaStoreFile(Directory dir) => File('${dir.path}/prefs.json');
