/// Lane Cart customer brand identity.
abstract final class AppBrand {
  static const name = 'Lane Cart';
  static const tagline = 'Local market, same-day delivery';
  static const hindiTagline = 'Apne sheher ki dukaan, same day delivery';
  static const market = 'Aminabad, Lucknow';
  static const allMarkets = 'All Markets';
  static const logoAsset = 'assets/images/lane_cart_logo.png';

  /// Home promo banner image. Drop the file at this path when client sends it.
  static const homePromoBannerAsset = 'assets/images/home_promo_banner.png';

  /// Markets shown in the location picker. Only [liveMarkets] are shoppable.
  static const markets = [
    allMarkets,
    market,
    'Chowk, Lucknow',
    'Hazratganj, Lucknow',
  ];

  /// Currently live for browsing / checkout. Others show "Coming soon".
  static const liveMarkets = [
    allMarkets,
    market,
  ];

  static bool isMarketLive(String value) {
    final clean = value.trim();
    if (clean.isEmpty) return false;
    return true;
  }
}
