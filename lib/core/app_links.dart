// The app's public home, in exactly one place.
//
// Our own page, not the repository: it carries the Arabic title, the share card
// and the download button, so a shared link previews as the app instead of as
// an English release note. The page's button points at the same permanent APK
// URL the update flow uses, which is why that one is not shared directly.
import 'package:flutter/services.dart';
import 'strings.dart';

const String appPublicLink = 'https://mh2151785-max.github.io/iqra/';

String get _shareMessage =>
    Tr.t('تطبيق iqra — قرآن كريم وتلاوة وتفسير ومواقيت الصلاة والأذكار، يعمل دون اتصال');

String get appShareText =>
    appPublicLink.isEmpty ? _shareMessage : '$_shareMessage\n$appPublicLink';

/// Opens the system share sheet. The platform side lives in MainActivity, next
/// to the notification channel, so there is no extra plugin to carry.
Future<bool> shareApp() async {
  const MethodChannel channel = MethodChannel('app.iqra/notifications');
  try {
    final ok = await channel.invokeMethod<bool>('share', <String, String>{'text': appShareText});
    if (ok == true) return true;
  } catch (_) {
    // fall through to the clipboard
  }
  try {
    await Clipboard.setData(ClipboardData(text: appShareText));
    return true;
  } catch (_) {
    return false;
  }
}
