// One ayah a day, asked once.
//
// The memorisation question is not a streak and not a lesson: it asks about
// yesterday's ayah, once, at the first launch of the day. The day it was shown
// is written down before it is shown, so a crash, a dismissal or a second
// launch cannot produce it twice, and nothing else in the app waits on it.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';
import 'daily_message.dart';
import 'hifz.dart';
import 'home_ayah.dart';

enum HifzAnswer { yes, no }

/// A day's sitting: the questions to ask, in order, and how many of them are
/// reviews of ranges already held.
class HifzSession {
  const HifzSession({required this.questions, required this.reviews});
  final List<HifzQuestion> questions;

  /// How many of [questions] are reviews. Zero means the sitting is the single
  /// fallback question, and the sheet closes as it always did instead of
  /// showing an end screen about reviews.
  final int reviews;

  bool get isReviewSitting => reviews > 0;
}

/// What the day's question is about, once it has been decided and resolved.
///
/// Two things can be asked about, and until 27 December only the second
/// existed: the home ayah of yesterday (the fallback), and now the range he is
/// actually memorising in `hifz.dart`. [itemId] is the hifz item when the
/// question is about one, and null when it fell back to the home ayah - which
/// is how the sheet knows whether an answer has anything to record.
class HifzQuestion {
  const HifzQuestion({
    required this.ref,
    required this.ayah,
    this.itemId,
    this.review = false,
  });

  final AyahRef ref;
  final Ayah ayah;

  /// The hifz item this asks about, or null for the home-ayah fallback.
  final String? itemId;

  /// True when the item is already held and this is its scheduled review, so
  /// «yes» advances the spacing instead of starting it.
  final bool review;
}

class DailyHifz extends ChangeNotifier {
  DailyHifz._();
  static final DailyHifz instance = DailyHifz._();

  static const String _shownKey = 'hifzShownDay';
  static const String _answerKey = 'hifzAnswerDay';

  String? _shownDay;
  String? _answerDay;

  Future<void> init() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    _shownDay = p.getString(_shownKey);
    _answerDay = p.getString(_answerKey);
  }

  /// Whether today's question is still unanswered and unshown.
  bool shouldAsk(DateTime now) => _shownDay != dayKeyOf(now);

  /// Records the day before anything is drawn: the rule is once a day, and a
  /// sheet that fails to appear must not be able to appear twice.
  Future<void> markShown(DateTime now) async {
    _shownDay = dayKeyOf(now);
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString(_shownKey, _shownDay!);
    notifyListeners();
  }

  Future<void> answer(HifzAnswer a, DateTime now) async {
    _answerDay = '${dayKeyOf(now)}:${a.name}';
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString(_answerKey, _answerDay!);
    notifyListeners();
  }

  /// The day's questions: every range that is due, oldest first.
  ///
  /// It used to be one question a day, so a person with four due ranges was
  /// asked about one and the other three waited their turn while decaying. The
  /// owner's ruling of 27 December: ask about all of them in one sitting, in
  /// order, with a count above the question so he knows how many are left.
  /// When nothing is due the session falls back to the oldest range still being
  /// learnt, and with no hifz at all to yesterday's home ayah - one question,
  /// as before.
  Future<HifzSession?> session(DateTime now) async {
    final List<HifzItem> due = Hifz.instance.due;
    final List<HifzItem> targets = due.isNotEmpty
        ? due
        : (Hifz.instance.learning.isEmpty
            ? const <HifzItem>[]
            : <HifzItem>[Hifz.instance.learning.first]);
    final List<HifzQuestion> out = <HifzQuestion>[];
    for (final HifzItem item in targets) {
      final Ayah? ayah =
          await Content.instance.ayahAt(item.surah, item.fromAyah);
      // A range whose ayah cannot be read is skipped rather than shown empty;
      // it stays due, so it is asked again when the content is there.
      if (ayah == null) continue;
      out.add(HifzQuestion(
        ref: AyahRef(item.surah, item.fromAyah),
        ayah: ayah,
        itemId: item.id,
        review: item.state != HifzState.learning,
      ));
    }
    // No hifz, no sheet. There used to be a last resort here: with nothing due
    // and nothing being learnt, the sitting fell back to yesterday's home ayah,
    // so a person who had never memorised anything was asked «هل حفظت آية
    // أمس؟» every day. He caught it on the installed build - «بيظهر بطاقة آية
    // الأمس برغم أنني لم أعمل الحفظ» - so the question exists only when there
    // is a range of his own to ask about.
    if (out.isEmpty) return null;
    return HifzSession(
      questions: out,
      reviews: due.isEmpty ? 0 : out.length,
    );
  }

  /// What today's question is about.
  ///
  /// The owner's ruling of 27 December: the question is about what he is
  /// actually memorising, and «yes» has to record something. So the item comes
  /// from the hifz schedule - the oldest item due for review, otherwise the
  /// oldest range still being learnt - and only when there is no hifz at all
  /// does it fall back to yesterday's home ayah, which is what the question
  /// used to ask about every day.
  ///
  /// Returns null when the ayah cannot be read from the mushaf. The caller must
  /// not record the day in that case: a question that never appeared must not
  /// burn the day it belonged to.
  Future<HifzQuestion?> question(DateTime now) async {
    final HifzItem? item = targetItem();
    final AyahRef ref =
        item == null ? yesterdayAyah(now) : AyahRef(item.surah, item.fromAyah);
    final Ayah? ayah = await Content.instance.ayahAt(ref.surah, ref.ayah);
    if (ayah == null) return null;
    return HifzQuestion(
      ref: ref,
      ayah: ayah,
      itemId: item?.id,
      review: item != null && item.state != HifzState.learning,
    );
  }

  /// The item today's question is about: the one due earliest, else the one
  /// that has been waiting longest in «قيد الحفظ», else none.
  ///
  /// Due first because a review that is already late is the thing that decays;
  /// learning second because a range nobody asks about never becomes memorised.
  HifzItem? targetItem() {
    final List<HifzItem> due = Hifz.instance.due;
    if (due.isNotEmpty) return due.first;
    final List<HifzItem> learning = Hifz.instance.learning;
    if (learning.isNotEmpty) return learning.first;
    return null;
  }

  /// The answer, and what it records.
  ///
  /// This is the half that was missing: the sheet used to write a string nobody
  /// read. Now «yes» either starts the review spacing (a range still being
  /// learnt) or advances it (a scheduled review), and «no» sends the item back
  /// to tomorrow as `needsReview`, where it keeps coming back until he has it.
  /// The fallback question, which has no item, records only its own answer.
  Future<void> answerFor(
    HifzAnswer a,
    DateTime now, {
    String? itemId,
  }) async {
    await answer(a, now);
    if (itemId == null) return;
    final HifzItem? item = Hifz.instance.itemById(itemId);
    if (item == null) return;
    if (a == HifzAnswer.no) {
      await Hifz.instance.markNeedsReview(itemId);
      return;
    }
    if (item.state == HifzState.learning) {
      await Hifz.instance.markMemorised(itemId);
    } else {
      await Hifz.instance.reviewed(itemId);
    }
  }

  /// The ayah the home card carried yesterday: the same function the card uses,
  /// so the question is about a verse he actually saw.
  AyahRef yesterdayAyah(DateTime now) {
    final DateTime y = now.subtract(const Duration(days: 1));
    return homeAyahRefs[pickIndex(
          dayNumber(y),
          MessageSlot.fajr,
          homeAyahRefs.length,
        ) %
        homeAyahRefs.length];
  }

  /// One short line on «no», changing with the day: encouragement, never a
  /// reproach.
  String nudge(DateTime now) {
    const List<String> lines = <String>[
      'أعدها الآن، دقيقة واحدة تكفي.',
      'قراءتها مرة أخرى أثبتُ من حفظها أول مرة.',
      'لا بأس؛ ردّدها مرتين قبل أن تبدأ يومك.',
      'المراجعة القصيرة تحفظ ما تعلمته.',
      'خذ نفسًا، واقرأها بترتيل.',
      'الحفظ يحتاج تكرارًا، والتكرار يحتاج صبرًا.',
      'اقرأها مرة بصوت مسموع.',
    ];
    return lines[dayNumber(now) % lines.length];
  }
}
