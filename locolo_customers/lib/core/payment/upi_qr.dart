/// Builds dynamic UPI QR payloads (amount pre-filled for cart total).
class UpiQr {
  const UpiQr._();

  static String buildPayload({
    required String merchantVpa,
    required String merchantName,
    required int amountInr,
    String note = 'Lane Cart order',
  }) {
    final amountStr = amountInr.toStringAsFixed(2);
    final params = [
      'pa=${Uri.encodeComponent(merchantVpa.trim().toLowerCase())}',
      'pn=${Uri.encodeComponent(merchantName.trim())}',
      'am=$amountStr',
      'mam=$amountStr',
      'cu=INR',
      'tn=${Uri.encodeComponent(note.trim())}',
    ];
    return 'upi://pay?${params.join('&')}';
  }
}
