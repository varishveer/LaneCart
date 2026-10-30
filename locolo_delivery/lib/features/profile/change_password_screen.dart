import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../auth/delivery_auth_service.dart';
import 'widgets/profile_sub_screen.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
      ),
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    final s = context.s;
    final current = _currentController.text;
    final next = _newController.text;
    final confirm = _confirmController.text;

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      _snack(s.fillAllPasswordFields);
      return;
    }
    if (next.length < 6) {
      _snack(s.passwordTooShort);
      return;
    }
    if (current == next) {
      _snack(s.passwordSameAsOld);
      return;
    }
    // Exact character match required (including symbols / case).
    if (next != confirm) {
      _snack(s.passwordsMustMatch);
      return;
    }

    setState(() => _saving = true);
    try {
      await DeliveryAuthService.instance.changePassword(
        currentPassword: current,
        newPassword: next,
      );
      if (!mounted) return;
      _snack(s.passwordChangedSuccess);
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Bad state: ', '');
      _snack(message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ProfileSubScreenScaffold(
      title: s.changePasswordTitle,
      bottom: PremiumButton(
        label: _saving ? s.saving : s.saveNewPassword,
        expanded: true,
        showArrow: false,
        onPressed: _saving ? null : _submit,
      ),
      children: [
        Text(
          s.changePasswordSub,
          style: AppTheme.body(size: 13, color: AppColors.textGray),
        ),
        const SizedBox(height: 18),
        _PasswordField(
          label: s.currentPassword,
          hint: s.enterCurrentPassword,
          controller: _currentController,
          obscure: _obscureCurrent,
          onToggle: () => setState(() => _obscureCurrent = !_obscureCurrent),
        ),
        const SizedBox(height: 14),
        _PasswordField(
          label: s.newPassword,
          hint: s.enterNewPassword,
          controller: _newController,
          obscure: _obscureNew,
          onToggle: () => setState(() => _obscureNew = !_obscureNew),
        ),
        const SizedBox(height: 14),
        _PasswordField(
          label: s.reEnterNewPassword,
          hint: s.reEnterNewPassword,
          controller: _confirmController,
          obscure: _obscureConfirm,
          onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.obscure,
    required this.onToggle,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.body(
            size: 12,
            color: AppColors.textGray,
            weight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: false,
          style: AppTheme.body(
            size: 14,
            color: AppColors.textDark,
            weight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
            filled: true,
            fillColor: AppColors.offWhite,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.textGray,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.primaryPurple.withValues(alpha: 0.12),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.primaryPurple.withValues(alpha: 0.12),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryPurple,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
