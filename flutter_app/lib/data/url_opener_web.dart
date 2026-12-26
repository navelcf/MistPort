import 'dart:js_interop';

import 'package:flutter/services.dart';

import 'url_validator.dart';

@JS('window.open')
external JSAny? _windowOpen(JSString url, JSString target);

Future<bool> openExternalUrl(String url, {Set<String>? allowedHosts}) async {
  final trimmed = url.trim();
  if (!isSafeExternalWebUrl(trimmed, allowedHosts: allowedHosts)) {
    await Clipboard.setData(ClipboardData(text: trimmed));
    return false;
  }
  _windowOpen(trimmed.toJS, '_blank'.toJS);
  return true;
}
