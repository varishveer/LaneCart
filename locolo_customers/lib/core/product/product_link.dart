/// Shareable Lane Cart product URLs opened by the customer app.
abstract final class ProductLink {
  static const scheme = 'lanecart';
  static const host = 'product';
  static const httpsHost = 'lanecart.app';

  static String forProduct(String productId) {
    final id = productId.trim();
    return '$scheme://$host/$id';
  }

  static String httpsForProduct(String productId) {
    final id = productId.trim();
    return 'https://$httpsHost/product/$id';
  }

  static String shareMessage({
    required String productName,
    required String productId,
  }) {
    return '$productName on Lane Cart\n${forProduct(productId)}';
  }

  static String? parseProductId(Uri uri) {
    if (uri.scheme == scheme && uri.host == host) {
      if (uri.pathSegments.isNotEmpty) {
        return _sanitizeId(uri.pathSegments.first);
      }
      return _sanitizeId(uri.path.replaceFirst('/', ''));
    }

    if (uri.scheme == 'https' &&
        uri.host.toLowerCase() == httpsHost &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments.first == 'product') {
      return _sanitizeId(uri.pathSegments[1]);
    }

    return null;
  }

  static String? _sanitizeId(String? raw) {
    final id = raw?.trim() ?? '';
    if (id.isEmpty) return null;
    if (!RegExp(r'^[a-f\d]{24}$', caseSensitive: false).hasMatch(id)) {
      return null;
    }
    return id.toLowerCase();
  }
}
