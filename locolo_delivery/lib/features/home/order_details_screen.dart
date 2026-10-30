import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/maps_launcher.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'cart_delivery_service.dart';
import 'models/delivery_order.dart';
import 'payment_collection_screen.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.order});

  final DeliveryOrder order;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _cartDelivery = CartDeliveryService();
  final _picker = ImagePicker();

  bool _openingMaps = false;
  bool _markingPicked = false;
  bool _markingDelivered = false;
  bool _reportingUnable = false;
  File? _proofImage;
  late DeliveryOrder _order;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  String get _orderApiId {
    final backend = _order.backendId.trim();
    return backend.isNotEmpty ? backend : _order.id;
  }

  Future<void> _callPhone(String? phone) async {
    final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      final ok = await launchUrl(uri);
      if (!ok && mounted) _snack(context.s.couldNotOpenDialer);
    } catch (_) {
      if (mounted) _snack(context.s.couldNotOpenDialer);
    }
  }

  Future<void> _openMapsFor(String address, {required String label}) async {
    final dest = address.trim();
    if (dest.isEmpty) {
      if (mounted) _snack(context.s.addressNotAvailable);
      return;
    }
    if (_openingMaps) return;

    setState(() => _openingMaps = true);
    try {
      final launched = await MapsLauncher.open(address: dest);
      if (!launched && mounted) {
        _snack(context.s.couldNotOpenMaps);
      }
    } catch (_) {
      if (mounted) _snack(context.s.couldNotOpenMaps);
    } finally {
      if (mounted) setState(() => _openingMaps = false);
    }
  }

  Future<void> _markPicked() async {
    if (_markingPicked || _order.isPicked) return;
    final id = _orderApiId;
    if (id.isEmpty) return;

    setState(() => _markingPicked = true);
    try {
      final updated = await _cartDelivery.markPicked(id);
      if (!mounted) return;
      setState(() {
        _order = updated;
        _markingPicked = false;
      });
      _snack(context.s.markedPicked);
    } catch (error) {
      if (!mounted) return;
      setState(() => _markingPicked = false);
      _snack(error.toString());
    }
  }

  Future<void> _reportUnableToDeliver() async {
    if (_reportingUnable || _order.backendId.isEmpty) return;
    final s = context.s;

    final reasons = <(String key, String label)>[
      ('customer_unavailable', s.reasonCustomerUnavailable),
      ('wrong_address', s.reasonWrongAddress),
      ('customer_refused', s.reasonCustomerRefused),
      ('unreachable', s.reasonUnreachable),
      ('other', s.reasonOther),
    ];

    String selected = reasons.first.$1;
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(s.unableToDeliver),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.unableToDeliverHint,
                      style: AppTheme.body(size: 13, color: AppColors.textGray),
                    ),
                    const SizedBox(height: 12),
                    for (final row in reasons)
                      RadioListTile<String>(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          row.$2,
                          style: AppTheme.body(size: 14),
                        ),
                        value: row.$1,
                        groupValue: selected,
                        activeColor: AppColors.primaryPurple,
                        onChanged: (v) {
                          if (v == null) return;
                          setLocal(() => selected = v);
                        },
                      ),
                    if (selected == 'other') ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: noteCtrl,
                        maxLines: 2,
                        maxLength: 200,
                        decoration: InputDecoration(
                          hintText: s.addShortNote,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(s.cancelAction),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(s.submitUnableToDeliver),
                ),
              ],
            );
          },
        );
      },
    );

    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (confirmed != true || !mounted) return;
    if (selected == 'other' && note.isEmpty) {
      _snack(s.addShortNote);
      return;
    }

    setState(() => _reportingUnable = true);
    try {
      final updated = await _cartDelivery.reportUnableToDeliver(
        orderId: _orderApiId,
        reason: selected,
        note: note,
      );
      if (!mounted) return;
      _snack(s.unableToDeliverDone);
      Navigator.of(context).pop(updated);
    } catch (error) {
      if (!mounted) return;
      setState(() => _reportingUnable = false);
      _snack(error.toString());
    }
  }

  Future<void> _captureProofPhoto() async {
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (shot == null || !mounted) return;
      setState(() => _proofImage = File(shot.path));
    } catch (_) {
      if (mounted) {
        _snack(context.s.couldNotOpenCamera);
      }
    }
  }

  Future<Position> _currentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Turn on location / GPS to mark delivered');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required to mark delivered');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<void> _markDelivered() async {
    if (_markingDelivered || !_order.isPicked) return;
    if (_proofImage == null) {
      _snack(context.s.takePhotoFirst);
      return;
    }

    final id = _orderApiId;
    if (id.isEmpty) return;

    setState(() => _markingDelivered = true);
    try {
      final position = await _currentPosition();
      final updated = await _cartDelivery.markDeliveredWithProof(
        orderId: id,
        proofImagePath: _proofImage!.path,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (!mounted) return;
      setState(() {
        _order = updated;
        _markingDelivered = false;
      });
      if (!updated.needsDoorPayment) {
        if (!mounted) return;
        Navigator.of(context).pop(updated);
        return;
      }
      final finished = await Navigator.of(context).push<DeliveryOrder>(
        MaterialPageRoute(
          builder: (_) => PaymentCollectionScreen(order: updated),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        finished ?? updated.copyWith(needsDoorPayment: true),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _markingDelivered = false);
      _snack(error.toString());
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final order = _order;
    final isCancelled = order.isCancelled;
    final needsPayment = order.needsDoorPayment &&
        order.status == DeliveryOrderStatus.completed;
    final isDone = order.status == DeliveryOrderStatus.completed &&
        !order.needsDoorPayment;
    final isPicked = order.isPicked;
    final statusLabel = switch (order.status) {
      DeliveryOrderStatus.newOrder => s.statusNew,
      DeliveryOrderStatus.accepted => s.goToPickup,
      DeliveryOrderStatus.picked => s.outForDelivery,
      DeliveryOrderStatus.completed =>
        order.needsDoorPayment ? s.collectPayment : s.delivered,
      DeliveryOrderStatus.cancelled => s.cancelled,
    };

    final pickupAddress =
        order.vendorAddress.trim().isNotEmpty ? order.vendorAddress : order.pickupArea;
    final dropAddress = order.customerAddress.trim().isNotEmpty
        ? order.customerAddress
        : order.dropArea;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_order);
      },
      child: Scaffold(
      backgroundColor: AppColors.shellBg,
      body: SafeArea(
        child: Column(
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderGray, width: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    PremiumBackButton(
                      onPressed: () => Navigator.of(context).pop(_order),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.orderDetails,
                        style: AppTheme.headingSerif(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: _DetailHero(
                      orderId: order.id,
                      statusLabel: statusLabel,
                      amountLabel: order.amountLabel,
                    ),
                  ),
                  if (isCancelled) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: _CancelledBanner(
                        reason: order.cancelReason,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _ProductsBlock(products: order.products),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: _AddressBlock(
                      title: s.vendorAddressTitle,
                      badge: s.pickupShort,
                      icon: Icons.storefront_rounded,
                      name: order.shopName,
                      address: pickupAddress,
                      phone: order.vendorPhone.isEmpty ? null : order.vendorPhone,
                      onCall: order.vendorPhone.isEmpty
                          ? null
                          : () => _callPhone(order.vendorPhone),
                      onNavigate: _openingMaps || pickupAddress.trim().isEmpty
                          ? null
                          : () => _openMapsFor(pickupAddress, label: 'pickup'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: _AddressBlock(
                      title: s.customerAddressTitle,
                      badge: s.dropShort,
                      icon: Icons.home_rounded,
                      name: order.customerName,
                      address: dropAddress,
                      phone: order.customerPhone.isEmpty
                          ? null
                          : order.customerPhone,
                      onCall: order.customerPhone.isEmpty
                          ? null
                          : () => _callPhone(order.customerPhone),
                      onNavigate: _openingMaps || dropAddress.trim().isEmpty
                          ? null
                          : () => _openMapsFor(dropAddress, label: 'drop'),
                    ),
                  ),
                  if (order.note != null) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 5,
                      child: _NoteBlock(note: order.note!),
                    ),
                  ],
                  if (!isDone &&
                      !isCancelled &&
                      order.backendId.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    if (needsPayment)
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 6,
                        child: PremiumButton(
                          label: s.collectPayment,
                          expanded: true,
                          showArrow: true,
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            final finished =
                                await nav.push<DeliveryOrder>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    PaymentCollectionScreen(order: order),
                              ),
                            );
                            if (!mounted) return;
                            if (finished != null) {
                              setState(() => _order = finished);
                              if (!finished.needsDoorPayment) {
                                nav.pop(finished);
                              }
                            }
                          },
                        ),
                      )
                    else if (!isPicked)
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 6,
                        child: PremiumButton(
                          label: _markingPicked
                              ? s.saving
                              : s.markPicked,
                          expanded: true,
                          showArrow: false,
                          onPressed: _markingPicked ? null : _markPicked,
                        ),
                      )
                    else ...[
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 6,
                        child: _ProofCaptureBlock(
                          proofImage: _proofImage,
                          busy: _markingDelivered,
                          onCapture: _captureProofPhoto,
                          onClear: () => setState(() => _proofImage = null),
                        ),
                      ),
                      const SizedBox(height: 12),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 7,
                        child: PremiumButton(
                          label: _markingDelivered
                              ? s.saving
                              : s.markDelivered,
                          expanded: true,
                          showArrow: false,
                          onPressed: (_markingDelivered || _proofImage == null)
                              ? null
                              : _markDelivered,
                        ),
                      ),
                      if (_proofImage == null) ...[
                        const SizedBox(height: 8),
                        Text(
                          s.photoLocationRequired,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ],
                    if (!needsPayment) ...[
                      const SizedBox(height: 12),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 8,
                        child: PremiumButton(
                          label: _reportingUnable
                              ? s.saving
                              : s.unableToDeliver,
                          expanded: true,
                          showArrow: false,
                          outlined: true,
                          onPressed: (_reportingUnable ||
                                  _markingPicked ||
                                  _markingDelivered)
                              ? null
                              : _reportUnableToDeliver,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _CancelledBanner extends StatelessWidget {
  const _CancelledBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFC9C4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.orderCancelled,
            style: AppTheme.body(
              size: 14,
              color: const Color(0xFFB42318),
              weight: FontWeight.w700,
            ),
          ),
          if (reason.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reason,
              style: AppTheme.body(size: 12, color: const Color(0xFF912018)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProofCaptureBlock extends StatelessWidget {
  const _ProofCaptureBlock({
    required this.proofImage,
    required this.busy,
    required this.onCapture,
    required this.onClear,
  });

  final File? proofImage;
  final bool busy;
  final VoidCallback onCapture;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.deliveryProof,
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Click a photo while handing over the order. Your GPS location is tagged on upload.',
            style: AppTheme.body(size: 12, color: AppColors.textGray, height: 1.4),
          ),
          const SizedBox(height: 12),
          if (proofImage != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.file(proofImage!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    label: s.retakePhoto,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    size: PremiumButtonSize.compact,
                    onPressed: busy ? null : onCapture,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumButton(
                    label: s.remove,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    size: PremiumButtonSize.compact,
                    onPressed: busy ? null : onClear,
                  ),
                ),
              ],
            ),
          ] else
            PremiumButton(
              label: s.takeDeliveryPhoto,
              expanded: true,
              showArrow: false,
              onPressed: busy ? null : onCapture,
            ),
        ],
      ),
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({
    required this.orderId,
    required this.statusLabel,
    required this.amountLabel,
  });

  final String orderId;
  final String statusLabel;
  final String amountLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderId,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.white.withValues(alpha: 0.85),
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                AppTheme.numberText(amountLabel, size: 26, color: AppColors.white),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: AppTheme.body(
                      size: 11,
                      color: AppColors.yellow,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.receipt_long_rounded, color: AppColors.yellow, size: 36),
        ],
      ),
    );
  }
}

class _ProductsBlock extends StatelessWidget {
  const _ProductsBlock({required this.products});

  final List<DeliveryOrderItem> products;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.productDetails,
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < products.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        products[i].name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.textDark,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Qty ${products[i].quantity}',
                        style: AppTheme.body(
                          size: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                AppTheme.numberText(
                  products[i].priceLabel,
                  size: 14,
                  color: AppColors.primaryPurple,
                ),
              ],
            ),
            if (i < products.length - 1) ...[
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: AppColors.borderGray.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _AddressBlock extends StatelessWidget {
  const _AddressBlock({
    required this.title,
    required this.badge,
    required this.icon,
    required this.name,
    required this.address,
    this.phone,
    this.onCall,
    this.onNavigate,
  });

  final String title;
  final String badge;
  final IconData icon;
  final String name;
  final String address;
  final String? phone;
  final VoidCallback? onCall;
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.headingSerif(
                    size: 16,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.neonPurple],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AppColors.yellow),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 14,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: onNavigate,
                      child: Text(
                        address,
                        style: AppTheme.body(
                          size: 13,
                          color: onNavigate != null
                              ? AppColors.primaryPurple
                              : AppColors.textGray,
                          height: 1.4,
                          weight: onNavigate != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ).copyWith(
                          decoration: onNavigate != null
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          decorationColor: AppColors.primaryPurple
                              .withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    if (phone != null && phone!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        phone!,
                        style: AppTheme.body(
                          size: 12,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (onCall != null || onNavigate != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onCall != null)
                  Expanded(
                    child: PremiumButton(
                      label: s.tapToCall,
                      expanded: true,
                      showArrow: false,
                      outlined: true,
                      size: PremiumButtonSize.compact,
                      onPressed: onCall,
                    ),
                  ),
                if (onCall != null && onNavigate != null)
                  const SizedBox(width: 10),
                if (onNavigate != null)
                  Expanded(
                    child: PremiumButton(
                      label: s.openInGoogleMaps,
                      expanded: true,
                      showArrow: true,
                      size: PremiumButtonSize.compact,
                      onPressed: onNavigate,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.deliveryNote,
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            note,
            style: AppTheme.body(size: 13, color: AppColors.textGray, height: 1.4),
          ),
        ],
      ),
    );
  }
}
