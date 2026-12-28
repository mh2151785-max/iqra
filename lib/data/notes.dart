// Notes: a thought attached to an ayah.
//
// A bookmark is a place; a note is what the reader thought there. They are two
// stores and two lists, and neither can overwrite the other: deleting every
// bookmark leaves every note, and the other way round.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Note {
  const Note({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.page,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final int surah;
  final int ayah;
  final int page;
  final String text;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'surah': surah,
        'ayah': ayah,
        'page': page,
        'text': text,
        'created': createdAt.toIso8601String(),
        'updated': updatedAt.toIso8601String(),
      };

  static Note? fromJson(Map<String, dynamic> m) {
    try {
      return Note(
        id: m['id'] as String,
        surah: m['surah'] as int,
        ayah: m['ayah'] as int,
        page: m['page'] as int,
        text: m['text'] as String,
        createdAt: DateTime.parse(m['created'] as String),
        updatedAt: DateTime.parse(m['updated'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

class Notes extends ChangeNotifier {
  Notes._();
  static final Notes instance = Notes._();

  /// See [Bookmarks.clock]: a photographed list must not carry the machine's
  /// date, or the golden moves at midnight.
  DateTime Function() clock = DateTime.now;

  /// Same rule as bookmarks: an id must be unique or an edit or delete lands on
  /// the wrong note.
  static int _seq = 0;
  static String _newId(String micros) => '$micros-${_seq++}';
  static const String _key = 'notes';

  List<Note> items = const [];
  bool _loaded = false;

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    final out = <Note>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        for (final e in jsonDecode(raw) as List<dynamic>) {
          final n = Note.fromJson((e as Map).cast<String, dynamic>());
          if (n != null) out.add(n);
        }
      } catch (_) {
        // a corrupt list is dropped rather than crashing the screen
      }
    }
    items = out;
    _loaded = true;
    notifyListeners();
  }

  Note? byAyah(int surah, int ayah) {
    for (final n in items) {
      if (n.surah == surah && n.ayah == ayah) return n;
    }
    return null;
  }

  bool has(int surah, int ayah) => byAyah(surah, ayah) != null;

  /// One note per ayah: saving over an existing note edits it in place.
  Future<Note> save({
    required int surah,
    required int ayah,
    required int page,
    required String text,
  }) async {
    final existing = byAyah(surah, ayah);
    final now = clock();
    late Note note;
    if (existing != null) {
      note = Note(
        id: existing.id,
        surah: surah,
        ayah: ayah,
        page: page,
        text: text,
        createdAt: existing.createdAt,
        updatedAt: now,
      );
      items = <Note>[for (final n in items) if (n.id == note.id) note else n];
    } else {
      note = Note(
        id: _newId(now.microsecondsSinceEpoch.toString()),
        surah: surah,
        ayah: ayah,
        page: page,
        text: text,
        createdAt: now,
        updatedAt: now,
      );
      items = <Note>[note, ...items];
    }
    await _save();
    return note;
  }

  Future<void> remove(String id) async {
    items = items.where((n) => n.id != id).toList();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items.map((n) => n.toJson()).toList()));
    notifyListeners();
  }
}
