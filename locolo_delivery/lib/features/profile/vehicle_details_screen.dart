import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import 'models/partner_profile.dart';
import 'partner_profile_store.dart';
import 'widgets/profile_sub_screen.dart';
import '../auth/delivery_auth_service.dart';

class VehicleDetailsScreen extends StatefulWidget {
  const VehicleDetailsScreen({super.key});

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> {
  final _store = PartnerProfileStore.instance;

  late final TextEditingController _typeController;
  late final TextEditingController _numberController;
  late final TextEditingController _modelController;
  late final TextEditingController _colorController;
  late final TextEditingController _licenceController;

  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = _store.vehicle;
    _typeController = TextEditingController(text: data.type);
    _numberController = TextEditingController(text: data.number);
    _modelController = TextEditingController(text: data.model);
    _colorController = TextEditingController(text: data.color);
    _licenceController = TextEditingController(text: data.licence);
  }

  @override
  void dispose() {
    _typeController.dispose();
    _numberController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _licenceController.dispose();
    super.dispose();
  }

  void _startEdit() => setState(() => _editing = true);

  void _cancelEdit() {
    final data = _store.vehicle;
    setState(() {
      _editing = false;
      _typeController.text = data.type;
      _numberController.text = data.number;
      _modelController.text = data.model;
      _colorController.text = data.color;
      _licenceController.text = data.licence;
    });
  }

  Future<void> _save() async {
    final s = context.s;
    final type = _typeController.text.trim();
    final number = _numberController.text.trim().toUpperCase();
    final model = _modelController.text.trim();

    if (type.isEmpty || number.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.fillVehicleRequired),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await _store.saveVehicle(
      VehicleDetails(
        type: type,
        number: number,
        model: model,
        color: _colorController.text.trim(),
        licence: _licenceController.text.trim().toUpperCase(),
        rcStatus: _store.vehicle.rcStatus,
        insurance: _store.vehicle.insurance,
      ),
    );
    await DeliveryAuthService.instance.syncCurrentProfile(
      vehicle: _store.vehicle,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.vehicleSaved),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ProfileSubScreenScaffold(
      title: s.vehicleDetailsMenu,
      actions: [
        if (!_editing)
          TextButton(
            onPressed: _startEdit,
            child: Text(
              s.edit,
              style: AppTheme.body(
                size: 14,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
          )
        else
          TextButton(
            onPressed: _saving ? null : _cancelEdit,
            child: Text(
              s.cancel,
              style: AppTheme.body(size: 14, color: AppColors.textGray),
            ),
          ),
      ],
      bottom: _editing
          ? PremiumButton(
              label: _saving ? s.saving : s.save,
              expanded: true,
              showArrow: false,
              onPressed: _saving ? null : _save,
            )
          : null,
      children: [
        ProfileNoteCard(
          text: _editing
              ? 'Keep your vehicle number and documents up to date for verification.'
              : 'Vehicle info helps customers and support identify your ride.',
        ),
        ProfileFieldCard(
          title: s.vehicleSection,
          fields: [
            ProfileTextField(
              label: s.typeLabel,
              controller: _typeController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
            ProfileTextField(
              label: s.numberLabel,
              controller: _numberController,
              enabled: _editing,
              textCapitalization: TextCapitalization.characters,
            ),
            ProfileTextField(
              label: s.modelLabel,
              controller: _modelController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
            ProfileTextField(
              label: s.colorLabel,
              controller: _colorController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        ProfileFieldCard(
          title: s.documentsSection,
          fields: [
            ProfileTextField(
              label: s.licenceLabel,
              controller: _licenceController,
              enabled: _editing,
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
      ],
    );
  }
}
