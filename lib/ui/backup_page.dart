// Backup and restore of the user's own data: the khatma, bookmarks, notes,
// hifz ranges, tasbih counts and settings. Audio is streamed and never stored,
// so nothing of it belongs in a backup and nothing of it is lost.

import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/format.dart';
import '../core/settings.dart';
import '../core/time_zone.dart';
import '../data/backup.dart';
import '../data/prayer.dart';
import 'widgets.dart';
import '../core/strings.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, this.initialFiles});

  /// Frames in the render harness start from a known list instead of reading
  /// the folder; the page itself never passes this.
  final List<BackupFile>? initialFiles;
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  List<BackupFile> _files = const <BackupFile>[];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialFiles != null) {
      _files = widget.initialFiles!;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final List<BackupFile> files = await BackupService.instance.list();
      if (!mounted) return;
      setState(() {
        _files = files;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = Tr.t('تعذّر قراءة مجلد النسخ.'));
    }
  }

  String _size(int bytes) {
    String num;
    final bool latin = Settings.instance.latinDigits;
    String unit;
    if (bytes < 1024) {
      num = ar('$bytes', latin: latin);
      unit = Tr.t('بايت');
    } else if (bytes < 1024 * 1024) {
      num = ar('${bytes ~/ 1024}', latin: latin);
      unit = Tr.t('ك.ب');
    } else {
      // The one decimal formatter, not a hand-rolled separator swap.
      num = fmtDecimal(bytes / (1024 * 1024), latin: latin);
      unit = Tr.t('م.ب');
    }
    final String shown = num;
    // The unit is an Arabic word, so it stays in the right-to-left flow: the
    // number sits to its right and the pair reads "٣٦٠ بايت". An LTR isolate
    // here would put the word on the wrong side.
    return '$shown $unit';
  }

  String _when(DateTime t) {
    final DateTime local = wallClock(t, Settings.instance.effectiveTimeZone);
    return '${Settings.instance.n(local.year)}/${Settings.instance.n(local.month)}/'
        '${Settings.instance.n(local.day)} | ${fmtTime(local, latin: Settings.instance.latinDigits)}';
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      await BackupService.instance.create();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('أُنشئت نسخة احتياطية.'))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Tr.t('تعذّر إنشاء النسخة. تحقّق من مساحة التخزين.')),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore(BackupFile b) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(Tr.t('استعادة النسخة')),
        content: Text(
          Tr.t('سيحلّ محتوى نسخة {w} محلّ ما على الجهاز الآن: '
              'الختمة والعلامات والملاحظات ونطاقات الحفظ والإعدادات.',
              <String, String>{'w': _when(b.at)}),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Tr.t('إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Tr.t('استعادة')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await BackupService.instance.restore(b.path);
      PrayerService.instance.compute();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('استُعيدت البيانات.'))));
    } on BackupException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('تعذّرت الاستعادة.'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Deletes one backup, after asking. The wording says plainly that the file
  /// goes for good, because there is no undo for it.
  Future<void> _delete(BackupFile b) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(Tr.t('حذف النسخة')),
        content: Text(
          Tr.t('ستُحذف نسخة {w} من الجهاز نهائيًا، ولا يمكن استرجاعها.',
              <String, String>{'w': _when(b.at)}),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(Tr.t('إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(Tr.t('حذف')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await BackupService.instance.delete(b.path);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('حُذفت النسخة.'))));
    } on BackupException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('تعذّر حذف النسخة.'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(BackupFile b) async {
    final bool ok = await shareBackupFile(b.path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? Tr.t('جاهزة للمشاركة. أرسلها إلى بريدك أو إلى Drive.')
              : Tr.t('تعذّرت المشاركة على هذا الجهاز.'),
        ),
      ),
    );
  }

  Future<void> _restoreFromFile() async {
    final String? text = await pickBackupText();
    if (text == null) return;
    setState(() => _busy = true);
    try {
      await BackupService.instance.restoreText(text);
      PrayerService.instance.compute();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('استُعيدت البيانات.'))));
    } on BackupException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Tr.t('تعذّرت الاستعادة.'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final p = context.midad;
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('النسخ الاحتياطي والاستعادة'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
        children: <Widget>[
          const SizedBox(height: IqraSpace.s4),
          IqraCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline, size: 20, color: p.inkSecondary),
                const SizedBox(width: IqraSpace.s3),
                Expanded(
                  child: Text(
                    Tr.t('النسخة تحفظ ما لا يمكن استرجاعه بعد حذف التطبيق: '
                        'الختمة، والعلامات، والملاحظات، ونطاقات الحفظ، والمسبحة، والإعدادات. '
                        'التلاوة تُبثّ ولا تُحفظ على الجهاز، فليس منها شيء في النسخة. '
                        'والاسترجاع يعيدها كما كانت في تاريخ النسخة، ويستبدل ما هو على الجهاز الآن.'),
                    style: t.bodySmall?.copyWith(height: 1.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: IqraSpace.s4),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.save_alt, size: 18),
            label: Text(Tr.t('إنشاء نسخة الآن')),
          ),
          const SizedBox(height: IqraSpace.s3),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restoreFromFile,
            icon: const Icon(Icons.folder_open, size: 18),
            label: Text(Tr.t('استعادة من ملف')),
          ),
          const SizedBox(height: IqraSpace.s6),
          Text(Tr.t('النسخ الموجودة'), style: t.labelLarge),
          const SizedBox(height: IqraSpace.s2),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IqraSpace.s3),
              child: Text(_error!, style: t.bodySmall),
            )
          else if (_files.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IqraSpace.s3),
              child: Text(Tr.t('لا توجد نسخ بعد.'), style: t.bodySmall),
            )
          else
            IqraCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (final BackupFile b in _files)
                    ListTile(
                      onTap: _busy ? null : () => _restore(b),
                      leading: const Icon(
                        Icons.archive_outlined,
                        size: IqraSpace.s6,
                      ),
                      title: Text(_when(b.at), style: t.bodyLarge),
                      subtitle: Text(
                        Tr.t('{s} | {b} علامة | {n} ملاحظة | {h} نطاق', <String, String>{
                          's': _size(b.bytes),
                          'b': Settings.instance.n(b.counts['bookmarks'] ?? 0),
                          'n': Settings.instance.n(b.counts['notes'] ?? 0),
                          'h': Settings.instance.n(b.counts['hifz'] ?? 0),
                        }),
                        style: t.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // Restoring was only reachable by tapping the row,
                          // which nothing said: an action a reader has to
                          // discover is an action he does not have.
                          TextButton(
                            onPressed: _busy ? null : () => _restore(b),
                            child: Text(Tr.t('استرجاع')),
                          ),
                          IconButton(
                            tooltip: Tr.t('مشاركة النسخة'),
                            onPressed: _busy ? null : () => _share(b),
                            icon: const Icon(Icons.ios_share,
                                size: IqraSpace.s6),
                          ),
                          // A backup he made himself has to be his to remove.
                          // The row offered sharing and restoring only, so the
                          // one way to get rid of a backup was to clear the
                          // app's data (owner, 31 December).
                          IconButton(
                            tooltip: Tr.t('حذف النسخة'),
                            onPressed: _busy ? null : () => _delete(b),
                            icon: const Icon(Icons.delete_outline,
                                size: IqraSpace.s6),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: IqraSpace.s5),
          Text(
            Tr.t('تبقى النسخة داخل مجلد التطبيق حتى تُشاركها إلى مكان آخر. أندرويد لا يسمح '
                'لمدير الملفات بالوصول إلى هذا المجلد، فزر المشاركة هو الطريق الوحيد لإخراجها، '
                'وهو أيضًا الطريق لإرجاعها عبر «استعادة من ملف».'),
            style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
          ),
          const SizedBox(height: IqraSpace.s7),
        ],
      ),
    );
  }
}
