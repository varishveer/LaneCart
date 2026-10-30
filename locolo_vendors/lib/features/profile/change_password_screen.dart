import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../auth/auth_service.dart';
import 'profile_service.dart';
import 'widgets/profile_shared_widgets.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;
  final _profileService = ProfileService();
  final _authService = AuthService();
  bool _isSaving = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _savePassword() async {
    final current = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;

    if (current.length < 6) {
      _showMessage(context.s.pleaseEnterCurrentPassword);
      return;
    }
    if (newPassword.length < 6) {
      _showMessage(context.s.newPasswordMinLength);
      return;
    }
    if (newPassword != confirm) {
      _showMessage(context.s.newPasswordsDoNotMatch);
      return;
    }
    if (current == newPassword) {
      _showMessage(context.s.newPasswordMustDiffer);
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _profileService.changePassword(
        currentPassword: current,
        newPassword: newPassword,
      );
      await _authService.updateRememberedPassword(newPassword);
      if (!mounted) return;
      _showMessage(context.s.passwordChangedSuccess);
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.unableChangePassword);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(title: s.changePassword),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: ProfileHeroCard(
                      icon: Icons.lock_outline_rounded,
                      label: s.accountSecurity,
                      value: s.updateLoginPassword,
                      subtitle: s.passwordAdminSync,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _PasswordSection(
                      children: [
                        _FormLabel(s.currentPassword),
                        _PasswordField(
                          controller: _currentPasswordController,
                          hint: s.enterCurrentPasswordHint,
                          obscure: _obscureCurrent,
                          onToggle: () => setState(
                            () => _obscureCurrent = !_obscureCurrent,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.newPassword),
                        _PasswordField(
                          controller: _newPasswordController,
                          hint: s.atLeast6CharsHint,
                          obscure: _obscureNew,
                          onToggle: () =>
                              setState(() => _obscureNew = !_obscureNew),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.confirmNewPasswordLabel),
                        _PasswordField(
                          controller: _confirmPasswordController,
                          hint: s.reEnterNewPasswordHint,
                          obscure: _obscureConfirm,
                          onToggle: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: PremiumButton(
                      label: s.updatePassword,
                      expanded: true,
                      borderRadius: 16,
                      isLoading: _isSaving,
                      onPressed: _isSaving ? null : _savePassword,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordSection extends StatelessWidget {
  const _PasswordSection({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTheme.body(
          size: 12,
          color: AppColors.textDark,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.hint,
    required this.obscure,
    required this.onToggle,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      scrollPadding: AppTheme.keyboardScrollPadding,
      style: AppTheme.body(size: 14, color: AppColors.textDark),
      inputFormatters: [
        FilteringTextInputFormatter.deny(RegExp(r'\s')),
      ],
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(
          size: 14,
          color: AppColors.textGray.withValues(alpha: 0.55),
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 20,
            color: AppColors.textGray,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.4),
        ),
      ),
    );
  }
}
