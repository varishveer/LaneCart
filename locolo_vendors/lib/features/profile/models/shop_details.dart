class ShopDetails {
  const ShopDetails({
    required this.shopName,
    required this.category,
    required this.market,
    required this.location,
    required this.ownerName,
    required this.mobile,
    this.description = '',
    this.subscriptionPlan = 'basic',
    this.shopPhotoUrl,
    this.paymentQrUrl,
    this.paymentUtrId,
  });

  final String shopName;
  final String category;
  final String market;
  final String location;
  final String ownerName;
  final String mobile;
  final String description;
  final String subscriptionPlan;
  final String? shopPhotoUrl;
  final String? paymentQrUrl;
  final String? paymentUtrId;

  static const defaultDetails = ShopDetails(
    shopName: '',
    category: '',
    market: '',
    location: '',
    ownerName: '',
    mobile: '',
    description: '',
    subscriptionPlan: 'basic',
  );

  ShopDetails copyWith({
    String? shopName,
    String? category,
    String? market,
    String? location,
    String? ownerName,
    String? mobile,
    String? description,
    String? subscriptionPlan,
    String? shopPhotoUrl,
    String? paymentQrUrl,
    String? paymentUtrId,
  }) {
    return ShopDetails(
      shopName: shopName ?? this.shopName,
      category: category ?? this.category,
      market: market ?? this.market,
      location: location ?? this.location,
      ownerName: ownerName ?? this.ownerName,
      mobile: mobile ?? this.mobile,
      description: description ?? this.description,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      shopPhotoUrl: shopPhotoUrl ?? this.shopPhotoUrl,
      paymentQrUrl: paymentQrUrl ?? this.paymentQrUrl,
      paymentUtrId: paymentUtrId ?? this.paymentUtrId,
    );
  }

  factory ShopDetails.fromJson(Map<String, dynamic> json) {
    return ShopDetails(
      shopName: json['shopName']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      ownerName: json['ownerName']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      subscriptionPlan: json['subscriptionPlan']?.toString() ?? 'basic',
      shopPhotoUrl: json['shopPhotoUrl']?.toString(),
      paymentQrUrl: json['paymentQrUrl']?.toString(),
      paymentUtrId: json['paymentUtrId']?.toString(),
    );
  }
}
