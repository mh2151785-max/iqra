// Opening a web page the person taps: the platform's browser, never a page
// loaded inside the app.
import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('app.iqra/notifications');

/// True when a browser took the link. False when the platform refused or has
/// nothing to open it with - the caller says so rather than pretending.
Future<bool> openLink(String url) async {
  if (url.isEmpty) return false;
  try {
    return await _channel.invokeMethod<bool>('openUrl', <String, String>{'url': url}) ?? false;
  } catch (_) {
    return false;
  }
}
