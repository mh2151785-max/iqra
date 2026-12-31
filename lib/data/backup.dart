// Backup and restore of the only data on the phone that cannot be fetched
// again: khatma progress, bookmarks, notes, hifz ranges, tasbih counts and the
// settings themselves. Audio is streamed and never stored, so nothing else is
// lost when the app is removed.
//
// A backup is one JSON file with a typed copy of every stored preference. It
// carries the app name and a format version so a restore can refuse a file
// that is not ours, or one written by a newer format, instead of half-applying
// it. Restore replaces the whole store rather than merging: a restore means
// "put it back the way it was", and a merge would leave records from the
// current state mixed into the restored one.
import 'dart:convert';
import '../core/strings.dart';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bookmarks.dart';
import 'hifz.dart';
import 'khatma.dart';
import 'notes.dart';
import '../core/clock.dart';

const String kBackupApp = 'iqra';
const String kBackupKind = 'backup';
const int kBackupVersion = 1;

class BackupFile {
  const BackupFile({
    required this.path,
    required this.at,
    required this.bytes,
    required this.counts,
  });
  final String path;
  final DateTime at;
  final int bytes;

  /// How many of each thing the backup holds, read from the file itself.
  final Map<String, int> counts;

  String get name => p.basename(path);
}

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  /// Tests hand it a directory of their own.
  Directory Function()? dirOverride;

  Future<Directory> _dir() async {
    final Directory base = dirOverride?.call() ??
        (await getExternalStorageDirectory()) ??
        await getApplicationDocumentsDirectory();
    final Directory d = Directory(p.join(base.path, 'backups'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static String _stamp(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
  }

  /// Every stored preference, with its type, so a double does not come back as
  /// an int and a list does not come back as a string.
  static Map<String, Object> encode(Map<String, Object?> raw) {
    final Map<String, Object> out = <String, Object>{};
    raw.forEach((String key, Object? value) {
      if (value is bool) {
        out[key] = <String, Object>{'t': 'b', 'v': value};
      } else if (value is int) {
        out[key] = <String, Object>{'t': 'i', 'v': value};
      } else if (value is double) {
        out[key] = <String, Object>{'t': 'd', 'v': value};
      } else if (value is String) {
        out[key] = <String, Object>{'t': 's', 'v': value};
      } else if (value is List<String>) {
        out[key] = <String, Object>{'t': 'l', 'v': value};
      }
    });
    return out;
  }

  Future<BackupFile> create({DateTime? now}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, Object?> raw = <String, Object?>{};
    for (final String key in prefs.getKeys()) {
      raw[key] = prefs.get(key);
    }
    final DateTime at = now ?? appNow();
    final Map<String, Object> body = <String, Object>{
      'app': kBackupApp,
      'kind': kBackupKind,
      'version': kBackupVersion,
      'createdAt': at.toIso8601String(),
      'counts': <String, int>{
        'bookmarks': Bookmarks.instance.items.length,
        'notes': Notes.instance.items.length,
        'hifz': Hifz.instance.items.length,
        'khatma': Khatma.instance.plan == null ? 0 : 1,
      },
      'prefs': encode(raw),
    };
    final Directory d = await _dir();
    final File f = File(p.join(d.path, 'iqra-backup-${_stamp(at)}.json'));
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(body));
    // A file that has never been read is not a backup: the one moment it
    // matters is the moment it cannot be tested. So it is read back now and
    // put through the same check the restore path uses, and a file that fails
    // it is removed rather than offered as a restore.
    try {
      validate(await f.readAsString());
    } catch (_) {
      try {
        await f.delete();
      } catch (_) {}
      throw const BackupException('لم تكتمل النسخة، فحُذفت.');
    }
    return BackupFile(
      path: f.path,
      at: at,
      bytes: await f.length(),
      counts: (body['counts'] as Map<String, int>),
    );
  }

  /// Deletes one backup from the app's own folder, for good.
  ///
  /// There was no way to remove a backup he made: the row offered sharing and
  /// restoring and nothing else, so the only way to get rid of one was to
  /// clear the app's data (owner, 31 December).
  Future<void> delete(String path) async {
    final File f = File(path);
    if (!await f.exists()) {
      throw const BackupException('النسخة غير موجودة.');
    }
    try {
      await f.delete();
    } catch (_) {
      throw const BackupException('تعذّر حذف النسخة.');
    }
  }

  Future<List<BackupFile>> list() async {
    final Directory d = await _dir();
    final List<BackupFile> out = <BackupFile>[];
    await for (final FileSystemEntity e in d.list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      try {
        final Map<String, Object?> json =
            jsonDecode(await e.readAsString()) as Map<String, Object?>;
        if (json['app'] != kBackupApp || json['kind'] != kBackupKind) continue;
        out.add(BackupFile(
          path: e.path,
          at: DateTime.tryParse('${json['createdAt']}') ??
              (await e.stat()).modified,
          bytes: await e.length(),
          counts: <String, int>{
            for (final MapEntry<String, Object?> c
                in (json['counts'] as Map<String, Object?>? ?? <String, Object?>{})
                    .entries)
              c.key: (c.value as num).toInt(),
          },
        ));
      } catch (_) {
        // a file we cannot read is not a backup we offer to restore
      }
    }
    out.sort((BackupFile a, BackupFile b) => b.at.compareTo(a.at));
    return out;
  }

  /// Reads and validates a backup without applying it.
  Future<Map<String, dynamic>> read(String path) async {
    final File f = File(path);
    if (!await f.exists()) {
      throw BackupException(Tr.t('الملف غير موجود.'));
    }
    return validate(await f.readAsString());
  }

  /// Validates backup text that came from anywhere: a file in the app's own
  /// folder, or one the user picked from Drive or from a message.
  Map<String, dynamic> validate(String text) {
    Map<String, Object?> json;
    try {
      json = jsonDecode(text) as Map<String, Object?>;
    } catch (_) {
      throw BackupException(Tr.t('الملف ليس نسخة احتياطية صالحة.'));
    }
    if (json['app'] != kBackupApp || json['kind'] != kBackupKind) {
      throw BackupException(Tr.t('هذا الملف ليس نسخة من التطبيق.'));
    }
    final int version = (json['version'] as num?)?.toInt() ?? 0;
    if (version > kBackupVersion) {
      throw BackupException(Tr.t('النسخة أحدث من هذا الإصدار من التطبيق.'));
    }
    final Object? prefs = json['prefs'];
    if (prefs is! Map) {
      throw BackupException(Tr.t('النسخة لا تحتوي بيانات.'));
    }
    return <String, dynamic>{
      'createdAt': '${json['createdAt']}',
      'prefs': prefs.cast<String, dynamic>(),
      'counts': (json['counts'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
    };
  }

  /// Replaces the stored state with the backup's, then reloads the stores that
  /// hold it in memory so the app shows the restored data without a restart.
  Future<void> restore(String path) async => restoreText(await File(path).readAsString());

  Future<void> restoreText(String text) async {
    final Map<String, dynamic> data = validate(text);
    final Map<String, dynamic> prefsIn =
        (data['prefs']! as Map).cast<String, dynamic>();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    for (final MapEntry<String, dynamic> e in prefsIn.entries) {
      final Map<String, dynamic> typed = (e.value as Map).cast<String, dynamic>();
      final dynamic v = typed['v'];
      switch (typed['t']) {
        case 'b':
          await prefs.setBool(e.key, v! as bool);
        case 'i':
          await prefs.setInt(e.key, (v! as num).toInt());
        case 'd':
          await prefs.setDouble(e.key, (v! as num).toDouble());
        case 's':
          await prefs.setString(e.key, v! as String);
        case 'l':
          await prefs.setStringList(
              e.key, (v! as List).map((Object? x) => '$x').toList());
      }
    }
    await reloadAll();
  }

  /// Re-reads every store from the restored preferences.
  Future<void> reloadAll() async {
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await Hifz.instance.init();
    await Khatma.instance.init();
  }
}

/// The system share sheet, for handing a backup to Drive or to himself. The
/// file is inside the app's own folder, which Android 11+ does not expose to
/// file managers, so this is the route out.
Future<bool> shareBackupFile(String path) async {
  const MethodChannel channel = MethodChannel('app.iqra/notifications');
  try {
    final bool? ok = await channel.invokeMethod<bool>(
        'shareFile', <String, String>{'path': path});
    return ok == true;
  } catch (_) {
    return false;
  }
}

/// Opens the system file picker and returns the chosen file's text, or null if
/// the user backed out.
Future<String?> pickBackupText() async {
  const MethodChannel channel = MethodChannel('app.iqra/notifications');
  try {
    return await channel.invokeMethod<String>('openBackup');
  } catch (_) {
    return null;
  }
}
