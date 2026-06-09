import 'package:share_plus/share_plus.dart';

import 'share_text_result.dart';

Future<ShareTextResult> sharePlainText(String text) async {
  await Share.share(text);
  return const ShareTextResult(
    shared: true,
    copiedToClipboard: false,
    message: 'Report shared',
  );
}
