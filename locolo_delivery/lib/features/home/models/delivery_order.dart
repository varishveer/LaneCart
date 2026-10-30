enum DeliveryOrderStatus {
  newOrder,
  accepted,
  picked,
  completed,
  cancelled,
}

class DeliveryOrderItem {
  const DeliveryOrderItem({
    required this.name,
    required this.quantity,
    required this.priceLabel,
  });

  final String name;
  final int quantity;
  final String priceLabel;
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.shopName,
    required this.vendorAddress,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.products,
    required this.amountLabel,
    required this.status,
    this.pickupArea = '',
    this.dropArea = '',
    this.note,
    this.completedAt,
    this.vendorPhone = '',
    this.backendId = '',
    this.riderPickedAt,
    this.proofImageUrl = '',
    this.amountInr = 0,
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.needsDoorPayment = false,
    this.doorPaymentMethod = '',
    this.cancelReason = '',
  });

  final String id;
  final String shopName;
  final String vendorAddress;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final List<DeliveryOrderItem> products;
  final String amountLabel;
  final DeliveryOrderStatus status;
  final String pickupArea;
  final String dropArea;
  final String? note;
  final DateTime? completedAt;
  final String vendorPhone;
  /// Mongo CartOrder id for PATCH APIs
  final String backendId;
  final DateTime? riderPickedAt;
  final String proofImageUrl;
  final int amountInr;
  final String paymentMethod;
  final String paymentStatus;
  final bool needsDoorPayment;
  final String doorPaymentMethod;
  final String cancelReason;

  bool get isPicked =>
      riderPickedAt != null || status == DeliveryOrderStatus.picked;

  bool get isCancelled => status == DeliveryOrderStatus.cancelled;

  String get itemsLabel {
    final totalQty = products.fold<int>(0, (sum, item) => sum + item.quantity);
    return totalQty == 1 ? '1 item' : '$totalQty items';
  }

  DeliveryOrder copyWith({
    DeliveryOrderStatus? status,
    DateTime? completedAt,
    String? vendorPhone,
    String? backendId,
    DateTime? riderPickedAt,
    String? proofImageUrl,
    int? amountInr,
    String? paymentMethod,
    String? paymentStatus,
    bool? needsDoorPayment,
    String? doorPaymentMethod,
    String? cancelReason,
  }) {
    return DeliveryOrder(
      id: id,
      shopName: shopName,
      vendorAddress: vendorAddress,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      products: products,
      amountLabel: amountLabel,
      status: status ?? this.status,
      pickupArea: pickupArea,
      dropArea: dropArea,
      note: note,
      completedAt: completedAt ?? this.completedAt,
      vendorPhone: vendorPhone ?? this.vendorPhone,
      backendId: backendId ?? this.backendId,
      riderPickedAt: riderPickedAt ?? this.riderPickedAt,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      amountInr: amountInr ?? this.amountInr,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      needsDoorPayment: needsDoorPayment ?? this.needsDoorPayment,
      doorPaymentMethod: doorPaymentMethod ?? this.doorPaymentMethod,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }
}
