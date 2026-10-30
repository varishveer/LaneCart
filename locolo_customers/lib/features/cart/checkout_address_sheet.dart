import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/profile/address_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/keyboard_safe_sheet.dart';
import '../../core/widgets/premium_button.dart';
import '../profile/widgets/address_label_fields.dart';

/// ~2/3-height checkout sheet: pick / add delivery address, then continue to pay.
class CheckoutAddressSheet extends StatefulWidget {
  const CheckoutAddressSheet({
    super.key,
    required this.orderTotal,
    required this.formatPrice,
  });

  final int orderTotal;
  final String Function(int) formatPrice;

  static Future<CustomerAddress?> show(
    BuildContext context, {
    required int orderTotal,
    required String Function(int) formatPrice,
  }) async {
    final store = AddressStore.instance;
    if (!store.isReady) {
      await store.init();
    }

    if (!context.mounted) return null;

    return showModalBottomSheet<CustomerAddress>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return keyboardSafeSheet(
          context: context,
          heightFraction: 0.72,
          child: CheckoutAddressSheet(
            orderTotal: orderTotal,
            formatPrice: formatPrice,
          ),
        );
      },
    );
  }

  @override
  State<CheckoutAddressSheet> createState() => _CheckoutAddressSheetState();
}

class _CheckoutAddressSheetState extends State<CheckoutAddressSheet> {
  final _store = AddressStore.instance;
  String? _selectedId;
  bool _adding = false;
  bool _saving = false;
  String? _formError;

  String _placeType = AddressPlaceTypes.home;
  late final TextEditingController _savedAs;
  late final TextEditingController _line1;
  late final TextEditingController _line2;
  late final TextEditingController _landmark;
  late final TextEditingController _city;
  late final TextEditingController _pincode;
  bool _isDefault = true;

  @override
  void initState() {
    super.initState();
    _savedAs = TextEditingController();
    _line1 = TextEditingController();
    _line2 = TextEditingController();
    _landmark = TextEditingController();
    _city = TextEditingController(text: 'Lucknow');
    _pincode = TextEditingController();
    _syncFromStore();
    _store.addListener(_onStoreChanged);
  }

  void _syncFromStore() {
    _selectedId = _store.defaultAddress?.id ??
        (_store.items.isNotEmpty ? _store.items.first.id : null);
    _adding = _store.isEmpty;
    _isDefault = _store.isEmpty;
  }

  void _onStoreChanged() {
    if (!mounted) return;
    setState(_syncFromStore);
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _savedAs.dispose();
    _line1.dispose();
    _line2.dispose();
    _landmark.dispose();
    _city.dispose();
    _pincode.dispose();
    super.dispose();
  }

  CustomerAddress? get _selected {
    final id = _selectedId;
    if (id == null) return null;
    for (final row in _store.items) {
      if (row.id == id) return row;
    }
    return null;
  }

  Future<void> _onPayPressed() async {
    if (_saving) return;
    final s = context.s;
    setState(() => _formError = null);

    if (_adding || _store.isEmpty) {
      await _saveNewAddressAndContinue();
      return;
    }

    final selected = _selected;
    if (selected == null) {
      final message = s.selectAddressOrAddNew;
      setState(() => _formError = message);
      showAppWarning(context, message);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(selected);
  }

  Future<void> _saveNewAddressAndContinue() async {
    setState(() => _saving = true);
    try {
      final address = CustomerAddress(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: _placeType,
        savedAs: _savedAs.text,
        line1: _line1.text,
        line2: _line2.text,
        landmark: _landmark.text,
        city: _city.text,
        pincode: _pincode.text,
        isDefault: _isDefault || _store.isEmpty,
      );
      await _store.upsert(address);
      if (!mounted) return;
      Navigator.of(context).pop(address);
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      setState(() => _formError = message);
      showAppWarning(context, message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: Material(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.deliveryAddress,
                    style: AppTheme.headingSerif(
                      size: 22,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (!_adding && _store.isNotEmpty) ...[
                  ..._store.items.map((address) {
                    final selected = address.id == _selectedId;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: selected
                            ? AppColors.lavender.withValues(alpha: 0.55)
                            : AppColors.offWhite,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => setState(() {
                            _selectedId = address.id;
                            _formError = null;
                          }),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primaryPurple
                                    : AppColors.borderGray,
                                width: selected ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 20,
                                  color: AppColors.primaryPurple,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            address.displayTitle,
                                            style: AppTheme.body(
                                              size: 14,
                                              weight: FontWeight.w800,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          if (address.savedAs.trim().isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              '· ${address.label}',
                                              style: AppTheme.body(
                                                size: 11,
                                                color: AppColors.textGray,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                          if (address.isDefault) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              s.defaultLabel,
                                              style: AppTheme.body(
                                                size: 10,
                                                color: AppColors.primaryPurple,
                                                weight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        address.singleLine,
                                        style: AppTheme.body(
                                          size: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _adding = true;
                      _isDefault = false;
                      _formError = null;
                    }),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(
                      s.addAnotherAddress,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ] else ...[
                  if (_store.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() {
                          _adding = false;
                          _formError = null;
                          _selectedId ??= _store.defaultAddress?.id;
                        }),
                        child: Text(
                          s.chooseSavedAddressBack,
                          style: AppTheme.body(
                            size: 12.5,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  Text(
                    _store.isEmpty
                        ? s.addDeliveryAddressToContinue
                        : s.newAddressLabel,
                    style: AppTheme.body(
                      size: 13,
                      color: AppColors.textGray,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AddressLabelFields(
                    placeType: _placeType,
                    onPlaceTypeChanged: (value) =>
                        setState(() => _placeType = value),
                    savedAsController: _savedAs,
                    onSavedAsChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  _field(_line1, s.houseNoStreetHint),
                  const SizedBox(height: 8),
                  _field(_line2, s.areaLocalityOptional),
                  const SizedBox(height: 8),
                  _field(_landmark, s.landmarkOptional),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _field(_city, s.city)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _field(
                          _pincode,
                          s.pincode,
                          keyboard: TextInputType.number,
                          maxLength: 6,
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _isDefault,
                    onChanged: (v) => setState(() => _isDefault = v),
                    title: Text(
                      s.setAsDefault,
                      style: AppTheme.body(
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _formError!,
                    style: AppTheme.body(
                      size: 12.5,
                      color: const Color(0xFFC62828),
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border(
                  top: BorderSide(
                    color: AppColors.primaryPurple.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${s.orderTotal} · ₹${widget.formatPrice(widget.orderTotal)}',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      size: 12,
                      color: AppColors.textGray,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PremiumButton(
                    label: s.payAmount(widget.formatPrice(widget.orderTotal)),
                    isLoading: _saving,
                    onPressed: _saving ? null : _onPayPressed,
                    showArrow: true,
                    expanded: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    TextInputType? keyboard,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLength: maxLength,
      textInputAction: TextInputAction.next,
      scrollPadding: const EdgeInsets.only(bottom: 120),
      inputFormatters:
          maxLength == 6 ? [FilteringTextInputFormatter.digitsOnly] : null,
      onChanged: (_) {
        if (_formError != null) setState(() => _formError = null);
      },
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        filled: true,
        fillColor: AppColors.lavender.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      style: AppTheme.body(size: 14, color: AppColors.textDark),
    );
  }
}
