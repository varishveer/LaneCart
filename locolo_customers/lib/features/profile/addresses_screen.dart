import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/profile/address_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/keyboard_safe_sheet.dart';
import '../../core/widgets/premium_button.dart';
import 'widgets/address_label_fields.dart';

String _placeTypeLabel(AppStrings s, String label) {
  return switch (AddressPlaceTypes.normalize(label)) {
    AddressPlaceTypes.work => s.placeTypeWork,
    AddressPlaceTypes.other => s.placeTypeOther,
    _ => s.placeTypeHome,
  };
}

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  final _store = AddressStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onChanged);
    if (!_store.isReady) {
      // ignore: unawaited_futures
      _store.init();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onChanged);
    super.dispose();
  }

  Future<void> _openEditor({CustomerAddress? existing}) async {
    final result = await showModalBottomSheet<CustomerAddress>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddressEditorSheet(existing: existing),
    );
    if (result == null || !mounted) return;
    try {
      await _store.upsert(result);
    } catch (e) {
      if (!mounted) return;
      showAppWarning(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: AppColors.primaryPurple,
          foregroundColor: AppColors.white,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: Text(
            s.addAddress,
            style: AppTheme.body(
              size: 13,
              color: AppColors.white,
              weight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.myAddresses,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    Text(
                      '${_store.items.length}',
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: !_store.isReady
                    ? const Center(child: CircularProgressIndicator())
                    : _store.isEmpty
                        ? const _EmptyAddresses()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            itemCount: _store.items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final address = _store.items[index];
                              return _AddressCard(
                                address: address,
                                onEdit: () => _openEditor(existing: address),
                                onDefault: () => _store.setDefault(address.id),
                                onDelete: () async {
                                  await _store.remove(address.id);
                                },
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyAddresses extends StatelessWidget {
  const _EmptyAddresses();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.lavender,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.location_on_outlined,
                size: 34,
                color: AppColors.primaryPurple.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.noSavedAddresses,
              style: AppTheme.headingSerif(
                size: 22,
                color: AppColors.primaryPurple,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.addAddressFasterCheckoutHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDefault,
    required this.onDelete,
  });

  final CustomerAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDefault;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.place_outlined,
                size: 18,
                color: AppColors.primaryPurple.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Text(
                address.savedAs.trim().isNotEmpty
                    ? address.savedAs.trim()
                    : _placeTypeLabel(s, address.label),
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w800,
                ),
              ),
              if (address.savedAs.trim().isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  '· ${_placeTypeLabel(s, address.label)}',
                  style: AppTheme.body(
                    size: 11.5,
                    color: AppColors.textGray,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
              if (address.isDefault) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.defaultLabel,
                    style: AppTheme.body(
                      size: 10,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              IconButton(
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: Color(0xFFE53935),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            address.singleLine,
            style: AppTheme.body(size: 13, height: 1.4),
          ),
          if (!address.isDefault) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onDefault,
                child: Text(
                  s.setAsDefault,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddressEditorSheet extends StatefulWidget {
  const _AddressEditorSheet({this.existing});

  final CustomerAddress? existing;

  @override
  State<_AddressEditorSheet> createState() => _AddressEditorSheetState();
}

class _AddressEditorSheetState extends State<_AddressEditorSheet> {
  late String _placeType;
  late final TextEditingController _savedAs;
  late final TextEditingController _line1;
  late final TextEditingController _line2;
  late final TextEditingController _landmark;
  late final TextEditingController _city;
  late final TextEditingController _pincode;
  late bool _isDefault;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _placeType = AddressPlaceTypes.normalize(existing?.label);
    _savedAs = TextEditingController(text: existing?.savedAs ?? '');
    _line1 = TextEditingController(text: existing?.line1 ?? '');
    _line2 = TextEditingController(text: existing?.line2 ?? '');
    _landmark = TextEditingController(text: existing?.landmark ?? '');
    _city = TextEditingController(text: existing?.city ?? 'Lucknow');
    _pincode = TextEditingController(text: existing?.pincode ?? '');
    _isDefault = existing?.isDefault ?? AddressStore.instance.isEmpty;
  }

  @override
  void dispose() {
    _savedAs.dispose();
    _line1.dispose();
    _line2.dispose();
    _landmark.dispose();
    _city.dispose();
    _pincode.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    if (_line1.text.trim().isEmpty) {
      showAppWarning(context, s.enterHouseStreetAddress);
      return;
    }
    if (_pincode.text.trim().length != 6) {
      showAppWarning(context, s.enterValidPincode6);
      return;
    }
    if (_city.text.trim().isEmpty) {
      showAppWarning(context, s.enterCityValidation);
      return;
    }
    Navigator.of(context).pop(
      CustomerAddress(
        id: widget.existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        label: _placeType,
        savedAs: _savedAs.text,
        line1: _line1.text,
        line2: _line2.text,
        landmark: _landmark.text,
        city: _city.text,
        pincode: _pincode.text,
        isDefault: _isDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return keyboardSafeConstrainedScroll(
      context: context,
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: AppSurfaces.softLift,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.existing == null ? s.addAddress : s.editAddress,
            style: AppTheme.headingSerif(
              size: 22,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 14),
          AddressLabelFields(
            placeType: _placeType,
            onPlaceTypeChanged: (value) =>
                setState(() => _placeType = value),
            savedAsController: _savedAs,
            onSavedAsChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          _field(_line1, s.houseNoStreetHint),
          const SizedBox(height: 10),
          _field(_line2, s.areaLocalityOptional),
          const SizedBox(height: 10),
          _field(_landmark, s.landmarkOptional),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _field(_city, s.city)),
              const SizedBox(width: 10),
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
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _isDefault,
            onChanged: (value) => setState(() => _isDefault = value),
            title: Text(
              s.useAsDefaultDeliveryAddress,
              style: AppTheme.body(size: 13, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          PremiumButton(
            label: s.saveAddress,
            onPressed: _save,
          ),
        ],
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
      scrollPadding: const EdgeInsets.only(bottom: 120),
      inputFormatters: maxLength == 6
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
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
