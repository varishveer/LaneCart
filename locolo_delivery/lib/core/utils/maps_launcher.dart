import 'package:url_launcher/url_launcher.dart';

/// Opens Google Maps (app or browser) for an address or coordinates.
class MapsLauncher {
  MapsLauncher._();

  static String sanitizeQuery(String address) {
    return address
        .replaceAll(RegExp(r'[\r\n]+'), ', ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Future<bool> open({
    required String address,
    double? latitude,
    double? longitude,
  }) async {
    final trimmed = address.trim();

    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('geo:')) {
      try {
        final uri = Uri.parse(trimmed);
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {}
    }

    final query = sanitizeQuery(trimmed);
    final hasCoords = latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite &&
        !(latitude == 0 && longitude == 0);

    if (query.isEmpty && !hasCoords) return false;

    final encoded = Uri.encodeComponent(query);
    final candidates = <Uri>[
      if (hasCoords)
        Uri.parse(
          'google.navigation:q=$latitude,$longitude&mode=d',
        ),
      if (hasCoords)
        Uri.parse(
          'https://www.google.com/maps/dir/?api=1'
          '&destination=$latitude,$longitude'
          '&travelmode=driving',
        ),
      if (hasCoords) Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude'),
      if (query.isNotEmpty)
        Uri.parse(
          'https://www.google.com/maps/dir/?api=1'
          '&destination=$encoded'
          '&travelmode=driving',
        ),
      if (query.isNotEmpty)
        Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$encoded',
        ),
      if (query.isNotEmpty) Uri.parse('geo:0,0?q=$encoded'),
    ];

    for (final uri in candidates) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {}
    }

    if (query.isNotEmpty) {
      try {
        return await launchUrl(
          Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=$encoded',
          ),
        );
      } catch (_) {}
    }

    return false;
  }
}
