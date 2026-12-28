// What changed, in the app, for the person who already has it.
//
// The app told him a new version was available and never told him what was in
// it, so the only way to find out was to leave the app for the release page.
// The owner asked for the answer inside the app, and for one source behind both
// answers: this list is that source - the page in «المزيد» renders it, and the
// release page's own text is written from the same lines, so the two cannot
// disagree a week later.
//
// One rule for the writing: a line says what a person can now do or no longer
// suffers, not what a file was renamed. Nothing here is typed into the app's
// content, and no verse, hadith or du'a text appears - only what changed.
/// One release: its version, and the lines a reader needs.
class ReleaseNote {
  const ReleaseNote({
    required this.version,
    required this.date,
    required this.lines,
  });

  /// The version as the About page prints it, without the build number.
  final String version;

  /// The day it shipped, as yyyy-mm-dd, so the page can print it in the same
  /// digits as everything else.
  final String date;

  /// What changed, newest first inside the release.
  final List<String> lines;
}

/// Every release that has notes, newest first.
const List<ReleaseNote> kReleaseNotes = <ReleaseNote>[
  ReleaseNote(
    version: '1.3.20',
    date: '2026-12-27',
    lines: <String>[
      'آية الصلاة: آية لكل صلاة من الصلوات الخمس، تتغيّر بعد الأذان بعشر دقائق، وتحملها البطاقة في الرئيسية والإشعار معًا.',
      'شريط الصلوات في الرئيسية بثلاث حالات: أزرق للصلاة التي عليها الدور، وأحمر داخل ساعتها، ورمادي بعدها — والجدول في تبويب الصلاة يقول الشيء نفسه بالألوان نفسها.',
      'الصلاة على النبي: عدد المرات في اليوم والمواعيد والصوت، من غير مواعيد افتراضية.',
      'دليل المستخدم: صفحة لكل جزء من التطبيق، من أول صف في «المزيد».',
      '«المزيد» في مجموعات، وصفّ «إيه الجديد» هذا.',
      'سؤال الحفظ اليومي بقى عن النطاق الذي تحفظه فعلًا: «نعم» تدخله جدول المراجعة، و«لا» ترجعه إلى الغد حتى تحفظه.',
      'خمسة أخطاء أبلغت عنها، وتنقيح السطر الثاني في البطاقات.',
    ],
  ),
];
