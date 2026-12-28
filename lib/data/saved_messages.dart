// Saved daily messages: what the reader kept from the home card.
//
// Only references are stored - an ayah by (surah, ayah) - so a saved message is
// re-read from the bundled scripture every time it is shown. A saved copy of the
// text would be a second copy that can drift from the source, and it would
// survive a correction to the mushaf.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';


class SavedMessage {
  const SavedMessage({
    required this.surah,
    required this.ayah,
    required this.savedAt,
  });

  final int surah;
  final int ayah;
  final DateTime savedAt;

  String get key => 'ayah:$surah:$ayah';

  Map<String, Object?> toJson() => <String, Object?>{
        'surah': surah,
        'ayah': ayah,
        'at': savedAt.toIso8601String(),
      };

  static SavedMessage? fromJson(Map<String, Object?> m) {
    final String? at = m['at'] as String?;
    if (at == null) return null;
    return SavedMessage(
      surah: (m['surah'] as num?)?.toInt() ?? 0,
      ayah: (m['ayah'] as num?)?.toInt() ?? 0,
      savedAt: DateTime.tryParse(at) ?? DateTime(2026),
    );
  }
}

class SavedMessages extends ChangeNotifier {
  SavedMessages._();
  static final SavedMessages instance = SavedMessages._();

  static const String _key = 'savedMessages';

  List<SavedMessage> _items = <SavedMessage>[];
  List<SavedMessage> get items => List<SavedMessage>.unmodifiable(_items);

  Future<void> init() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? raw = p.getString(_key);
    if (raw == null || raw.isEmpty) return;
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      _items = list
          .map((dynamic e) => SavedMessage.fromJson(e as Map<String, Object?>))
          .whereType<SavedMessage>()
          .toList(growable: false);
      notifyListeners();
    } catch (_) {
      // A corrupted list is dropped rather than crashing the home screen: the
      // saved messages are a convenience, not the reader's data.
      _items = <SavedMessage>[];
    }
  }

  bool contains(String key) => _items.any((SavedMessage m) => m.key == key);

  Future<bool> toggle(SavedMessage m) async {
    final bool had = contains(m.key);
    _items = had
        ? _items.where((SavedMessage x) => x.key != m.key).toList(growable: false)
        : <SavedMessage>[..._items, m];
    notifyListeners();
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_items.map((SavedMessage x) => x.toJson()).toList()),
    );
    return !had;
  }
}
