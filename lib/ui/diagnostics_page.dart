// Diagnostics: the numbers, for someone who came here on purpose.
//
// They used to sit on the alerts card, where a person opening the screen to fix
// a problem was shown "296 scheduled, 296 held" and could do nothing with it.
// A number that looks like proof and is not is worse than no number, so the
// card says only whether the alerts are set up, and everything technical lives
// here.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

import '../core/settings.dart';
import '../core/strings.dart';
import '../data/notifications.dart';
import 'fired_label.dart';
import 'widgets.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final PrayerNotifications n = PrayerNotifications.instance;
    await n.refreshPermissions();
    await n.refreshArmed();
    await n.refreshPower();
    await n.refreshGap();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final s = Settings.instance;
    final PrayerNotifications n = PrayerNotifications.instance;
    final p = context.midad;
    final TextStyle? mono = t.bodySmall?.copyWith(
      color: p.inkSecondary,
      height: 1.7,
    );
    return Scaffold(
      appBar: AppBar(title: Text(Tr.t('تشخيص التنبيهات'))),
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[s, n]),
        builder: (BuildContext context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(Tr.t('الأذونات'), style: t.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'الإشعارات: ${n.notificationsAllowed ? 'مسموحة' : 'مغلقة'}\n'
                    'التنبيه المضبوط: ${n.exactAllowed ? 'مسموح' : 'غير مسموح'}\n'
                    'الاستثناء من تحسين البطارية: '
                    '${n.ignoringOptimizations ? 'نعم' : 'لا'}\n'
                    'مقيّد في الخلفية: ${n.backgroundRestricted ? 'نعم' : 'لا'}\n'
                    'مجموعة الاستعداد: ${n.standbyBucket}',
                    style: mono,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _refresh,
                      child: Text(Tr.t('إعادة الفحص')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s3),
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(Tr.t('الجدولة'), style: t.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'مكتوب عند التطبيق: ${s.n(n.storedCount)}\n'
                    'سجّله النظام فعليًا: ${s.n(n.registeredCount)}\n'
                    'يرى النظام له وجودًا (PendingIntent): ${s.n(n.armedCount)}',
                    style: mono,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'الرقم الأوسط هو الحقيقة: الأول ما أراده التطبيق، والثالث '
                    'يعدّ كائنات قد تبقى بعد إلغاء المنبّه.',
                    style: t.bodySmall?.copyWith(color: p.inkTertiary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Tr.t('منبّهات مضت بلا وصول: {a} من {b}', <String, String>{'a': s.n(n.gapMissed), 'b': s.n(n.gapPassed)}),
                    style: mono,
                  ),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s3),
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(Tr.t('آخر ما وصل'), style: t.titleLarge),
                  const SizedBox(height: 8),
                  if (n.lastFired.isEmpty)
                    Text(Tr.t('لم يصل أي تنبيه بعد'), style: mono)
                  else
                    for (final Map<String, dynamic> e in n.lastFired)
                      Text(firedLabel(e), style: mono),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s3),
            IqraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('اختبار المسار', style: t.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'يُجدول منبّه حقيقي بعد دقيقتين عبر نفس المستقبِل والإشعار '
                    'والصوت، ويُسجَّل هنا كما تُسجَّل الصلوات. إن لم يصل، فالمشكلة '
                    'في مسار المنبّه لا في الصوت.',
                    style: t.bodySmall?.copyWith(color: p.inkSecondary, height: 1.6),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () async {
                        final DateTime? at = await n.testAlarm();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              at == null
                                  ? 'تعذّر جدولة المنبّه التجريبي.'
                                  : 'سيصل منبّه تجريبي بعد دقيقتين.',
                            ),
                          ),
                        );
                      },
                      child: const Text('اختبار مسار التنبيه (بعد دقيقتين)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: IqraSpace.s6),
          ],
        ),
      ),
    );
  }
}
