import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/profile/address_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'auth_text_field.dart';

/// Place type chips (Home / Work / Other) + optional "Save address as".
class AddressLabelFields extends StatelessWidget {
  const AddressLabelFields({
    super.key,
    required this.placeType,
    required this.onPlaceTypeChanged,
    required this.savedAsController,
    this.onSavedAsChanged,
  });

  final String placeType;
  final ValueChanged<String> onPlaceTypeChanged;
  final TextEditingController savedAsController;
  final ValueChanged<String>? onSavedAsChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final selected = AddressPlaceTypes.normalize(placeType);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.addressTypeLabel,
          style: AppTheme.body(
            size: 13,
            color: AppColors.textDark,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.shownToAdminDeliveryPartner,
          style: AppTheme.body(size: 11.5, color: AppColors.textGray),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < AddressPlaceTypes.all.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _PlaceTypeChip(
                  label: AddressPlaceTypes.all[i],
                  selected: selected == AddressPlaceTypes.all[i],
                  onTap: () =>
                      onPlaceTypeChanged(AddressPlaceTypes.all[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        AuthTextField(
          controller: savedAsController,
          label: s.saveAddressAsLabel,
          hint: s.saveAddressAsHint,
          onChanged: onSavedAsChanged ?? (_) {},
        ),
      ],
    );
  }
}

class _PlaceTypeChip extends StatelessWidget {
  const _PlaceTypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (label) {
        AddressPlaceTypes.work => Icons.work_outline_rounded,
        AddressPlaceTypes.other => Icons.place_outlined,
        _ => Icons.home_outlined,
      };

  String _localizedLabel(BuildContext context) {
    final s = context.s;
    return switch (label) {
      AddressPlaceTypes.work => s.placeTypeWork,
      AddressPlaceTypes.other => s.placeTypeOther,
      _ => s.placeTypeHome,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryPurple.withValues(alpha: 0.12)
                : AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : AppColors.primaryPurple.withValues(alpha: 0.12),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                _icon,
                size: 20,
                color: AppColors.primaryPurple.withValues(alpha: 0.9),
              ),
              const SizedBox(height: 4),
              Text(
                _localizedLabel(context),
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
