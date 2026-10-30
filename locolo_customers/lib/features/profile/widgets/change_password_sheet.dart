import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/profile/profile_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/keyboard_safe_sheet.dart';
import '../../../core/widgets/premium_button.dart';
import 'auth_text_field.dart';

/// ~2/3 sheet: verify old password, then set matching new + confirm.
class ChangePasswordSheet extends StatefulWidget {
  const ChangePasswordSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return keyboardSafeSheet(
          context: context,
          heightFraction: 0.72,
          child: const ChangePasswordSheet(),
        );
      },
    );
  }

  @override
  State<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<ChangePasswordSheet> {
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  final _store = ProfileStore.instance;

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _oldVerified = false;
  bool _verifying = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _passwordsMatch =>
      _newController.text.isNotEmpty &&
      _newController.text == _confirmController.text;

  void _warn(String message) {
    setState(() => _error = message);
    showAppWarning(context, message);
  }

  Future<void> _verifyOldPassword() async {
    final s = context.s;
    final old = _oldController.text;
    if (old.isEmpty) {
      _warn(s.enterCurrentPasswordValidation);
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await _store.login(mobile: _store.mobile, password: old);
      if (!mounted) return;
      setState(() {
        _oldVerified = true;
        _verifying = false;
        _error = null;
      });
      showAppWarning(
        context,
        s.currentPasswordVerifiedHint,
        error: false,
      );
    } catch (error) {
      if (!mounted) return;
      final raw = error.toString().replaceFirst('Exception: ', '').trim();
      final message = raw.contains('Incorrect') || raw.contains('incorrect')
          ? s.currentPasswordIncorrect
          : (raw.isNotEmpty ? raw : s.currentPasswordIncorrect);
      setState(() {
        _oldVerified = false;
        _verifying = false;
        _error = message;
      });
      showAppWarning(context, message);
    }
  }

  Future<void> _submit() async {
    final s = context.s;
    if (!_oldVerified) {
      _warn(s.verifyCurrentPasswordFirst);
      return;
    }
    if (_newController.text.length < 6) {
      _warn(s.newPasswordMinLength6);
      return;
    }
    if (!_passwordsMatch) {
      _warn(s.newConfirmPasswordMustMatchExactly);
      return;
    }
    if (_newController.text == _oldController.text) {
      _warn(s.newPasswordDifferentFromOld);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _store.changePassword(
        oldPassword: _oldController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _error = message.isNotEmpty ? message : s.couldNotChangePassword;
        _saving = false;
      });
      showAppWarning(context, _error!);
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
                    s.changePassword,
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
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(
                  _oldVerified
                      ? s.createNewPasswordConfirmHint
                      : s.enterCurrentPasswordUnlockHint,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.textGray,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _oldController,
                  label: s.currentPassword,
                  hint: s.oldPasswordHint,
                  obscureText: _obscureOld,
                  onChanged: (_) {
                    if (_oldVerified || _error != null) {
                      setState(() {
                        _oldVerified = false;
                        _error = null;
                      });
                    } else {
                      setState(() {});
                    }
                  },
                  suffix: IconButton(
                    onPressed: () =>
                        setState(() => _obscureOld = !_obscureOld),
                    icon: Icon(
                      _obscureOld
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textGray,
                      size: 20,
                    ),
                  ),
                ),
                if (!_oldVerified) ...[
                  const SizedBox(height: 14),
                  PremiumButton(
                    label: _verifying ? s.checking : s.verifyPasswordCta,
                    expanded: true,
                    showArrow: false,
                    isLoading: _verifying,
                    onPressed: _verifying ? null : _verifyOldPassword,
                  ),
                ],
                if (_error != null && !_oldVerified) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFCDD2)),
                    ),
                    child: Text(
                      _error!,
                      style: AppTheme.body(
                        size: 12.5,
                        color: const Color(0xFFC62828),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                IgnorePointer(
                  ignoring: !_oldVerified,
                  child: Opacity(
                    opacity: _oldVerified ? 1 : 0.45,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthTextField(
                          controller: _newController,
                          label: s.createPassword,
                          hint: s.atLeast6Chars,
                          obscureText: _obscureNew,
                          onChanged: (_) => setState(() {}),
                          suffix: IconButton(
                            onPressed: () =>
                                setState(() => _obscureNew = !_obscureNew),
                            icon: Icon(
                              _obscureNew
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textGray,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        AuthTextField(
                          controller: _confirmController,
                          label: s.confirmPassword,
                          hint: s.reenterNewPassword,
                          obscureText: _obscureConfirm,
                          onChanged: (_) => setState(() {}),
                          suffix: IconButton(
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textGray,
                              size: 20,
                            ),
                          ),
                        ),
                        if (_confirmController.text.isNotEmpty &&
                            !_passwordsMatch) ...[
                          const SizedBox(height: 8),
                          Text(
                            s.confirmPasswordMustMatch(s.createPassword),
                            style: AppTheme.body(
                              size: 12,
                              color: const Color(0xFFC62828),
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_error != null && _oldVerified) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AppTheme.body(
                      size: 12.5,
                      color: const Color(0xFFC62828),
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PremiumButton(
                label: _saving ? s.updating : s.confirm,
                expanded: true,
                showArrow: false,
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
