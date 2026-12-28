// Bookmarks: named positions the reader chose to keep.
//
// A bookmark is NOT the continue-reading position. The reader keeps updating
// the last position on its own; a bookmark exists only because someone asked
// for it, it has a name they chose, and it stays until they delete it.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Bookmark {
  const Bookmark({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.page,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final int surah;
  final int ayah;
  final int page;
  final String name;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'surah': surah,
        'ayah': ayah,
        'page': page,
        'name': name,
        'at': createdAt.toIso8601String(),
      };

  static Bookmark? fromJson(Map<String, dynamic> m) {
    try {
      return Bookmark(
        id: m['id'] as String,
        surah: m['surah'] as int,
        ayah: m['ayah'] as int,
        page: m['page'] as int,
        name: m['name'] as String,
        createdAt: DateTime.parse(m['at'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

class Bookmarks extends ChangeNotifier {
  Bookmarks._();
  static final Bookmarks instance = Bookmarks._();

  /// The clock the list stamps its rows with. A test that photographs the list
  /// needs a fixed day, or the frame carries whichever date the machine happens
  /// to be on and the golden drifts every midnight - which is what it did on
  /// 28 December 2026.
  DateTime Function() clock = DateTime.now;

  /// Two bookmarks added inside the same microsecond must not share an id: the
  /// id is how a bookmark is renamed or deleted, so a collision acts on the
  /// wrong record.
  static int _seq = 0;
  static String _newId() =>
      '${clock().microsecondsSinceEpoch}-${_seq++}';
  static const String _key = 'bookmarks';

  List<Bookmark> items = const [];
  bool _loaded = false;

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    final out = <Bookmark>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final e in list) {
          final b = Bookmark.fromJson((e as Map).cast<String, dynamic>());
          if (b != null) out.add(b);
        }
      } catch (_) {
        // a corrupt list is dropped rather than crashing the screen
      }
    }
    items = out;
    _loaded = true;
    notifyListeners();
  }

  Bookmark? at(int surah, int ayah) {
    for (final b in items) {
      if (b.surah == surah && b.ayah == ayah) return b;
    }
    return null;
  }

  Future<Bookmark> add({
    required int surah,
    required int ayah,
    required int page,
    required String name,
  }) async {
    final b = Bookmark(
      id: _newId(),
      surah: surah,
      ayah: ayah,
      page: page,
      name: name,
      createdAt: clock(),
    );
    items = <Bookmark>[b, ...items];
    await _save();
    return b;
  }

  Future<void> rename(String id, String name) async {
    items = <Bookmark>[
      for (final b in items)
        if (b.id == id)
          Bookmark(
              id: b.id,
              surah: b.surah,
              ayah: b.ayah,
              page: b.page,
              name: name,
              createdAt: b.createdAt)
        else
          b,
    ];
    await _save();
  }

  Future<void> remove(String id) async {
    items = items.where((b) => b.id != id).toList();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((b) => b.toJson()).toList()));
    notifyListeners();
  }
}
