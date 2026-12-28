// The daily Quran message: which message the home card carries, and when it
// changes.
//
// Four windows, cut from the day's own prayer times rather than from fixed
// clock hours: after Fajr until sunrise, sunrise until Maghrib, Maghrib until
// Isha, and Isha until Fajr. A window that used fixed hours would be wrong the
// moment a reader travels or the season moves the times, and the card would be
// telling him "morning" at noon.
//
// Only references live here, never text. An ayah is a (surah, ayah) pair read
// from the bundled mushaf, and a dhikr is a corpus entry read from the bundled
// adhkar database with its own reference. Nothing on the card is typed into the
// app, so nothing on it can drift from the scripture or be invented.
import 'prayer.dart';
import 'home_ayah.dart';
import '../core/format.dart';

/// The four windows of the day the message follows.
enum MessageSlot {
  /// Fajr until sunrise: the start of the day.
  afterFajr,

  /// Sunrise until Maghrib: the day's pause for reflection.
  daytime,

  /// Maghrib until Isha: the evening.
  afterMaghrib,

  /// Isha until the next Fajr: before sleep.
  beforeSleep,
}

/// What a message is made of. The reader can turn each kind off in the daily
/// message's own settings, so the card never shows a kind he does not want.
enum MessageKind { ayah, dhikr }

/// The message chosen for one window. The text is resolved by the caller: an
/// ayah by reference from the mushaf.
class DailyMessage {
  const DailyMessage({
    required this.slot,
    required this.kind,
    required this.ayah,
    required this.dhikrChapter,
    required this.dhikrIndex,
    required this.dayKey,
    required this.index,
  });

  final MessageSlot slot;
  final MessageKind kind;

  /// Set when [kind] is an ayah.
  final AyahRef? ayah;

  /// Set when [kind] is a dhikr: which chapter of the corpus, and which entry
  /// inside it. The corpus is the authority for the text and its reference.
  final String? dhikrChapter;
  final int dhikrIndex;

  /// The calendar day this message belongs to, as yyyy-mm-dd, so a stored
  /// "already shown" note can never match a different day.
  final String dayKey;

  /// The index the message was picked by. Tests read it to prove the rotation
  /// does not repeat.
  final int index;

  @override
  String toString() =>
      'DailyMessage(${slot.name}, ${kind.name}, day=$dayKey, index=$index)';
}

/// Which window a moment falls in, using that day's prayer times.
///
/// The boundaries are the times themselves: Fajr opens the day's first window,
/// sunrise closes it, Maghrib and Isha cut the evening. A time that has not
/// been computed yet falls back to a fixed hour, so a cold start with no
/// location still shows a message rather than nothing.
MessageSlot slotFor(DateTime now, Map<PrayerSlot, DateTime> today) {
  DateTime? at(PrayerSlot s) => today[s];
  final DateTime? fajr = at(PrayerSlot.fajr);
  final DateTime? sunrise = at(PrayerSlot.sunrise);
  final DateTime? maghrib = at(PrayerSlot.maghrib);
  final DateTime? isha = at(PrayerSlot.isha);

  final DateTime fallbackFajr = DateTime(now.year, now.month, now.day, 5);
  final DateTime fallbackSunrise = DateTime(now.year, now.month, now.day, 6, 30);
  final DateTime fallbackMaghrib = DateTime(now.year, now.month, now.day, 17, 30);
  final DateTime fallbackIsha = DateTime(now.year, now.month, now.day, 19, 30);

  final DateTime f = fajr ?? fallbackFajr;
  final DateTime sr = sunrise ?? fallbackSunrise;
  final DateTime mg = maghrib ?? fallbackMaghrib;
  final DateTime ishaAt = isha ?? fallbackIsha;

  if (!now.isBefore(ishaAt)) return MessageSlot.beforeSleep;
  if (!now.isBefore(mg)) return MessageSlot.afterMaghrib;
  if (!now.isBefore(sr)) return MessageSlot.daytime;
  if (!now.isBefore(f)) return MessageSlot.afterFajr;
  // Before Fajr is the tail of the night: still "before sleep" for the reader
  // who is up, and it is the same window the evening ended in.
  return MessageSlot.beforeSleep;
}

/// Days since the epoch, in local time. The rotation is a function of the
/// calendar day, so it is the same for every reader on the same day and it
/// never depends on when the app was opened.
int dayNumber(DateTime at) {
  // Built in UTC on purpose: two local midnights are not always 24 hours apart.
  // On the morning a country springs its clocks forward the local day is 23
  // hours long, and a local-time difference truncates that day and the next one
  // to the same whole number, which would freeze the card for two days.
  final DateTime d = DateTime.utc(at.year, at.month, at.day);
  return d.difference(DateTime.utc(1970)).inDays;
}

String dayKeyOf(DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}-'
    '${at.month.toString().padLeft(2, '0')}-'
    '${at.day.toString().padLeft(2, '0')}';

/// The window's own offset, so the four windows of one day never show the same
/// entry: Fajr starts at 0, the day at 1, and so on.
int _slotOffset(MessageSlot slot) => MessageSlot.values.indexOf(slot);

/// How the message is picked.
///
/// The index is a function of the day and the window, and the stride is a prime
/// that shares no factor with the set's length, so a window does not come back
/// to the same verse until it has been through the whole set. That is what
/// keeps it from repeating annoyingly without storing anything.
int pickIndex(int day, MessageSlot slot, int length) {
  if (length <= 0) return 0;
  // The day moves the index by a stride that is coprime with the set, so a
  // window walks the whole set before it repeats (82 days for the curated 82).
  // The window offset is a separate, smaller step, and it is two rather than
  // one: with the four windows two steps apart, the closest two windows come to
  // the same verse is 20 days, where a step of one brings them within 5. The
  // reader sees all four windows, so the gap that matters is across windows too.
  const int stride = 37;
  const int slotStep = 2;
  final int n = day * stride + _slotOffset(slot) * slotStep;
  return n % length;
}

/// The four indices one day uses, in window order.
///
/// The rotation alone keeps a verse from coming back for 82 days in its own
/// window, but it can put the same surah in three windows of one day: over a
/// year that happens on 92 days, worst case three windows of 2026-12-30 all
/// from Al Imran. A reader does not see the index, he sees the surah, so a
/// window that lands on a surah an earlier window already used steps forward by
/// the stride until it does not. It stays a pure function of the day, so
/// nothing has to be stored and every reader on the same day sees the same
/// four messages.
List<int> dayIndices(int day, int length) {
  final List<int> out = <int>[];
  if (length != homeAyahRefs.length) {
    for (final MessageSlot slot in MessageSlot.values) {
      out.add(pickIndex(day, slot, length));
    }
    return out;
  }
  final Set<int> surahs = <int>{};
  for (final MessageSlot slot in MessageSlot.values) {
    int index = pickIndex(day, slot, length);
    int guard = 0;
    while (surahs.contains(homeAyahRefs[index].surah) && guard < 12) {
      index = (index + 37) % length;
      guard++;
    }
    surahs.add(homeAyahRefs[index].surah);
    out.add(index);
  }
  return out;
}

/// Chooses the message for a moment.
///
/// [ayahCount] is the number of curated references.
DailyMessage messageFor({
  required DateTime now,
  required Map<PrayerSlot, DateTime> today,
  required int ayahCount,
  Map<String, int> dhikrCounts = const <String, int>{},
  bool allowDhikr = false,
}) {
  final MessageSlot slot = slotFor(now, today);
  final int day = dayNumber(now);

  // The two evening windows are where a dhikr belongs: the evening adhkar after
  // Maghrib, and the sleep adhkar before sleep. The day's two windows are
  // always the Quran.
  final String? chapter = switch (slot) {
    MessageSlot.afterMaghrib => 'evening',
    MessageSlot.beforeSleep => 'sleep',
    _ => null,
  };
  final int chapterCount = chapter == null ? 0 : (dhikrCounts[chapter] ?? 0);
  final bool useDhikr = allowDhikr && chapterCount > 0;

  if (useDhikr) {
    final int index = pickIndex(day, slot, chapterCount);
    return DailyMessage(
      slot: slot,
      kind: MessageKind.dhikr,
      ayah: null,
      dhikrChapter: chapter,
      dhikrIndex: index,
      dayKey: dayKeyOf(now),
      index: index,
    );
  }

  final int index = dayIndices(day, ayahCount)[_slotOffset(slot)];
  return DailyMessage(
    slot: slot,
    kind: MessageKind.ayah,
    ayah: homeAyahRefs[index % homeAyahRefs.length],
    dhikrChapter: null,
    dhikrIndex: 0,
    dayKey: dayKeyOf(now),
    index: index,
  );
}

/// Whether a corpus entry can stand on the card as a message.
///
/// The adhkar corpus carries some rows that are numbering or a parenthetical
/// fragment of the entry above them rather than a dhikr of their own: a row
/// whose text opens with a number, or is a bare bracket, or is a few words long,
/// is not something to put in front of a reader as today's message. A window
/// with nothing usable falls back to the Quran rather than showing a fragment.
bool usableDhikr(String text) {
  final String t = text.trim();
  if (t.length < 24) return false;
  if (RegExp(r'^[0-9\u0660-\u0669]').hasMatch(t)) return false;
  if (t.startsWith('((') || t.startsWith('(')) return false;
  return true;
}

/// The line above the message on the card: what this window is for.
String slotTitle(MessageSlot slot) => switch (slot) {
      MessageSlot.afterFajr => 'بعد الفجر',
      MessageSlot.daytime => 'النهار',
      MessageSlot.afterMaghrib => 'بعد المغرب',
      MessageSlot.beforeSleep => 'قبل النوم',
    };

/// The reference line for an ayah, in one place.
///
/// The card and the message page show the same verse two taps apart, so they
/// must not each build their own line: a divergence in the digits or the
/// separator is the reader being told two different things about one verse. The
/// number is Arabic-Indic because it is content, in both places and in both
/// languages, the same rule the mushaf itself follows.
String ayahReference(String surahName, int ayah) =>
    '$surahName · الآية ${ar('$ayah', latin: false)}';
