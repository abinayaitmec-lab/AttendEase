import 'share_text_io.dart' if (dart.library.html) 'share_text_web.dart' as impl;

import 'share_text_result.dart';

export 'share_text_result.dart';

Future<ShareTextResult> sharePlainText(String text) => impl.sharePlainText(text);
