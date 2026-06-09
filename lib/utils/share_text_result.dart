class ShareTextResult {
  const ShareTextResult({
    required this.shared,
    required this.copiedToClipboard,
    required this.message,
  });

  final bool shared;
  final bool copiedToClipboard;
  final String message;
}
