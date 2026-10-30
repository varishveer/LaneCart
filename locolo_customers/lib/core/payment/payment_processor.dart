import 'package:url_launcher/url_launcher.dart';

/// Opens the customer's UPI app with a pay-to-merchant intent.
/// Same approach as the vendor subscription payment screen.
class PaymentProcessor {
  const PaymentProcessor._();

  static Future<PaymentResult> sendUpiCollectRequest({
    required String appName,
    required String upiId,
    required int amountInr,
    required List<String> launchUris,
    required String transactionId,
    required String merchantVpa,
    String? merchantName,
    String? upiPayUri,
  }) async {
    final candidates = <String>[];
    final primary = upiPayUri?.trim();
    if (primary != null && primary.isNotEmpty) {
      candidates.add(primary);
    }
    for (final raw in launchUris) {
      final link = raw.trim();
      if (link.isNotEmpty && !candidates.contains(link)) {
        candidates.add(link);
      }
    }

    if (candidates.isEmpty) {
      return const PaymentResult(
        success: false,
        message: 'No UPI payment link available. Try again.',
      );
    }

    Object? lastError;
    for (final link in candidates) {
      try {
        final uri = Uri.parse(link);
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return PaymentResult(
            success: true,
            transactionId: transactionId,
            detail:
                '$appName · $upiId → ${merchantName ?? 'Lane Cart'} ($merchantVpa)',
            message:
                'Opened $appName. Complete payment of ₹$amountInr, then confirm here.',
            awaitingCustomerConfirm: true,
          );
        }
      } catch (error) {
        lastError = error;
      }
    }

    return PaymentResult(
      success: false,
      message: lastError == null
          ? 'Could not open $appName. Install Google Pay or scan the QR code.'
          : 'Could not open $appName. ${lastError.toString()}',
    );
  }
}

class PaymentResult {
  const PaymentResult({
    required this.success,
    this.transactionId,
    this.detail,
    this.message,
    this.awaitingCustomerConfirm = false,
  });

  final bool success;
  final String? transactionId;
  final String? detail;
  final String? message;
  final bool awaitingCustomerConfirm;
}
