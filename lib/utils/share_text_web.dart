import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'share_text_result.dart';

Future<ShareTextResult> sharePlainText(String text) async {
  try {
    await web.window.navigator
        .share(web.ShareData(text: text))
        .toDart;
    return const ShareTextResult(
      shared: true,
      copiedToClipboard: false,
      message: 'Report shared',
    );
  } on Object catch (e) {
    final name = e.toString();
    if (name.contains('AbortError') || name.contains('aborted')) {
      return const ShareTextResult(
        shared: false,
        copiedToClipboard: false,
        message: 'Share cancelled',
      );
    }
  }

  await Clipboard.setData(ClipboardData(text: text));
  return const ShareTextResult(
    shared: false,
    copiedToClipboard: true,
    message: 'Report copied to clipboard. Paste in WhatsApp or any app.',
  );
}
