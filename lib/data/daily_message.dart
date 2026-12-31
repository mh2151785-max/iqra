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
import '../core/surah_names_en.dart';
import 'home_ayah.dart';
import '../core/format.dart';
import '../core/strings.dart';

/// The five windows of the day the message follows: one per prayer, each
/// opening ten minutes after its own adhan.
enum MessageSlot {
  /// Opens ten minutes after Fajr.
  fajr,

  /// Opens ten minutes after Dhuhr.
  dhuhr,

  /// Opens ten minutes after Asr.
  asr,

  /// Opens ten minutes after Maghrib.
  maghrib,

  /// Opens ten minutes after Isha, and holds until the next Fajr.
  isha,
}

/// What a message is made of. The reader can turn each kind off in the daily
/// message's own settings, so the card never shows a kind he does not want.
enum MessageKind { ayah, dhikr }

/// The message chosen for one window. The text is resolved by the caller: an
/// ayah by reference from the mushaf.
class DailyMessage {
  const DailyMessage({
    required this.slot,
    required this.ayah,
    required this.dayKey,
    required this.index,
  });

  final MessageSlot slot;

  /// The verse, by reference. The text is resolved by the caller from the
  /// bundled mushaf, so nothing on the card is typed into the app and nothing
  /// on it can drift from the scripture.
  final AyahRef ayah;

  /// The calendar day this message belongs to, as yyyy-mm-dd, so a stored
  /// "already shown" note can never match a different day.
  final String dayKey;

  /// The index the message was picked by. Tests read it to prove the rotation
  /// does not repeat.
  final int index;

  @override
  String toString() =>
      'DailyMessage(${slot.name}, day=$dayKey, index=$index)';
}

/// Which window a moment falls in, using that day's prayer times.
///
/// The boundaries are the times themselves: Fajr opens the day's first window,
/// sunrise closes it, Maghrib and Isha cut the evening. A time that has not
/// been computed yet falls back to a fixed hour, so a cold start with no
/// location still shows a message rather than nothing.
/// How long after the adhan a window opens.
const Duration kAyahAfterAdhan = Duration(minutes: 10);

/// The prayer a window belongs to.
PrayerSlot prayerOf(MessageSlot slot) => switch (slot) {
      MessageSlot.fajr => PrayerSlot.fajr,
      MessageSlot.dhuhr => PrayerSlot.dhuhr,
      MessageSlot.asr => PrayerSlot.asr,
      MessageSlot.maghrib => PrayerSlot.maghrib,
      MessageSlot.isha => PrayerSlot.isha,
    };

/// When a window opens on a day, or null when that prayer has no computed time.
DateTime? ayahStartsAt(MessageSlot slot, Map<PrayerSlot, DateTime> today) =>
    today[prayerOf(slot)]?.add(kAyahAfterAdhan);

/// Which window a moment falls in.
///
/// A window opens ten minutes after its adhan and the next one closes it, so
/// sunrise opens nothing of its own. A moment before Fajr, and a cold start
/// with no computed times at all, both belong to Isha: the night verse shows
/// rather than nothing.
MessageSlot slotFor(DateTime now, Map<PrayerSlot, DateTime> today) {
  const List<MessageSlot> latestFirst = <MessageSlot>[
    MessageSlot.isha,
    MessageSlot.maghrib,
    MessageSlot.asr,
    MessageSlot.dhuhr,
    MessageSlot.fajr,
  ];
  for (final MessageSlot slot in latestFirst) {
    final DateTime? opens = ayahStartsAt(slot, today);
    if (opens != null && !now.isBefore(opens)) return slot;
  }
  return MessageSlot.isha;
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

  final int index = dayIndices(day, ayahCount)[_slotOffset(slot)];
  return DailyMessage(
    slot: slot,
    ayah: homeAyahRefs[index % homeAyahRefs.length],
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
      // The window's name is chrome and is translated; the verse under it and
      // the surah's name are content and stay Arabic in both languages.
      MessageSlot.fajr => Tr.t('الفجر'),
      MessageSlot.dhuhr => Tr.t('الظهر'),
      MessageSlot.asr => Tr.t('العصر'),
      MessageSlot.maghrib => Tr.t('المغرب'),
      MessageSlot.isha => Tr.t('العشاء'),
    };
/// The reference line for an ayah, in one place.
///
/// The card and the message page show the same verse two taps apart, so they
/// must not each build their own line: a divergence in the digits or the
/// separator is the reader being told two different things about one verse. The
/// number is Arabic-Indic because it is content, in both places and in both
/// languages, the same rule the mushaf itself follows.
String ayahReference(String surahName, int ayah, {int? surah}) {
  final String name = Tr.isEnglish && surah != null && surahNameEn(surah).isNotEmpty
      ? surahNameEn(surah)
      : plainArabic(surahName);
  // arabicDigits, not ar(): ar() gives up and prints Latin digits whenever the
  // chrome is English, which is right for a date or a page number and wrong
  // here. This number is content, and the line above says so.
  return '${name} | ${Tr.t('الآية {n}', <String, String>{'n': arabicDigits('$ayah')})}';
}

/// The same letters without the marks. The surah names come from the database
/// fully vocalised, and a reference under a headline reads as a label, not as
/// scripture: the recording's «المائدة | الآية ٣٥» carries no harakat.
String plainArabic(String s) =>
    s.replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
