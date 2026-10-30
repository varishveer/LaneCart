import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import 'models/partner_profile.dart';
import 'partner_profile_store.dart';
import 'widgets/profile_sub_screen.dart';
import '../auth/delivery_auth_service.dart';

class PersonalDetailsScreen extends StatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  final _store = PartnerProfileStore.instance;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _cityController;
  late final TextEditingController _aadhaarController;
  late final TextEditingController _panController;

  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = _store.personal;
    _nameController = TextEditingController(text: data.fullName);
    _phoneController = TextEditingController(text: data.phone);
    _emailController = TextEditingController(text: data.email);
    _cityController = TextEditingController(text: data.city);
    _aadhaarController = TextEditingController(text: data.aadhaar);
    _panController = TextEditingController(text: data.pan);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _aadhaarController.dispose();
    _panController.dispose();
    super.dispose();
  }

  void _startEdit() => setState(() => _editing = true);

  void _cancelEdit() {
    final data = _store.personal;
    setState(() {
      _editing = false;
      _nameController.text = data.fullName;
      _phoneController.text = data.phone;
      _emailController.text = data.email;
      _cityController.text = data.city;
      _aadhaarController.text = data.aadhaar;
      _panController.text = data.pan;
    });
  }

  Future<void> _save() async {
    final s = context.s;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final email = _emailController.text.trim();
    final city = _cityController.text.trim();

    if (name.isEmpty || phone.length != 10 || email.isEmpty || city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.fillPersonalRequired),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await _store.savePersonal(
      PersonalDetails(
        fullName: name,
        phone: phone,
        email: email,
        city: city,
        aadhaar: _aadhaarController.text.trim(),
        pan: _panController.text.trim().toUpperCase(),
      ),
    );
    await DeliveryAuthService.instance.syncCurrentProfile(
      personal: _store.personal,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.personalSaved),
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
      title: s.personalDetailsMenu,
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
              ? 'Update your details carefully. Phone should be a valid 10-digit number.'
              : 'Your partner identity details used for deliveries and support.',
        ),
        ProfileFieldCard(
          title: s.basicInfo,
          fields: [
            ProfileTextField(
              label: s.fullNameLabel,
              controller: _nameController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
            ProfileTextField(
              label: s.phoneLabel,
              controller: _phoneController,
              enabled: _editing,
              keyboardType: TextInputType.phone,
              maxLength: 10,
            ),
            ProfileTextField(
              label: s.emailLabel,
              controller: _emailController,
              enabled: _editing,
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
            ),
            ProfileTextField(
              label: s.cityLabel,
              controller: _cityController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        ProfileFieldCard(
          title: s.idDocuments,
          fields: [
            ProfileTextField(
              label: s.aadhaarLabel,
              controller: _aadhaarController,
              enabled: _editing,
            ),
            ProfileTextField(
              label: s.panLabel,
              controller: _panController,
              enabled: _editing,
              textCapitalization: TextCapitalization.characters,
              maxLength: 10,
            ),
          ],
        ),
      ],
    );
  }
}
