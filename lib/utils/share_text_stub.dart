import 'share_text_result.dart';

Future<ShareTextResult> sharePlainText(String text) async {
  return const ShareTextResult(
    shared: true,
    copiedToClipboard: false,
    message: 'Shared',
  );
}
