import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/profile_store.dart';
import '../../core/support/legal_links.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/premium_button.dart';
import '../shell/customer_shell_screen.dart';
import 'create_account_screen.dart';
import 'support_screen.dart';
import 'widgets/auth_footer.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/change_password_sheet.dart';
import 'widgets/why_lane_cart_sheet.dart';

/// After splash / from profile: login form first (phone + password).
/// Create account is a secondary action below Sign in.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    this.isInitialGate = false,
    this.initialMobile,
  });

  /// First screen after splash — guest can skip to home.
  final bool isInitialGate;

  /// Prefill mobile (e.g. after creating an account).
  final String? initialMobile;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _store = ProfileStore.instance;
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _saving = false;
  bool _loading = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    if (_store.isSignedIn) {
      _nameController.text = _store.name;
      _mobileController.text = _store.mobile;
      _emailController.text = _store.email;
    }
    final seed = widget.initialMobile?.trim() ?? '';
    if (seed.isNotEmpty) {
      _mobileController.text = PhoneValidation.normalizeIndianMobile(seed);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _continueAsGuest() {
    Navigator.of(context).pushReplacement(
      FadeSlidePageRoute<void>(page: const CustomerShellScreen()),
    );
  }

  Future<void> _signIn() async {
    if (_loading) return;
    final s = context.s;
    final mobileError = PhoneValidation.validationError(_mobileController.text);
    if (mobileError != null) {
      _toast(mobileError, error: true);
      return;
    }
    if (_passwordController.text.isEmpty) {
      _toast(s.enterYourPassword, error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await _store.login(
        mobile: _mobileController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (widget.isInitialGate) {
        Navigator.of(context).pushAndRemoveUntil(
          FadeSlidePageRoute<void>(page: const CustomerShellScreen()),
          (_) => false,
        );
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      _toast(
        message.isNotEmpty ? message : s.couldNotSignIn,
        error: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final mobileError = PhoneValidation.validationError(_mobileController.text);
    if (mobileError != null) {
      _toast(mobileError, error: true);
      return;
    }

    final s = context.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          s.resetPasswordQ,
          style: AppTheme.headingSerif(
            size: 22,
            color: AppColors.primaryPurple,
          ),
        ),
        content: Text(
          s.requestResetPasswordConfirm,
          style: AppTheme.body(size: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              s.no,
              style: AppTheme.body(
                size: 14,
                color: AppColors.textGray,
                weight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              s.yes,
              style: AppTheme.body(
                size: 14,
                color: AppColors.primaryPurple,
                weight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _store.requestPasswordReset(_mobileController.text);
      if (!mounted) return;
      _toast(
        s.resetRequestedConfirmation,
        error: false,
      );
    } catch (error) {
      if (!mounted) return;
      _toast(error.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _openChangePassword() async {
    final s = context.s;
    final ok = await ChangePasswordSheet.show(context);
    if (!mounted) return;
    if (ok == true) {
      _toast(s.passwordUpdatedToast, error: false);
      setState(() {});
    }
  }

  Future<void> _openCreateAccount() async {
    final s = context.s;
    final result = await CreateAccountScreen.open(
      context,
      isInitialGate: widget.isInitialGate,
    );
    if (!mounted) return;
    if (result == null) return;
    if (result.alreadySignedIn) {
      if (widget.isInitialGate) {
        Navigator.of(context).pushReplacement(
          FadeSlidePageRoute<void>(page: const CustomerShellScreen()),
        );
      } else {
        Navigator.of(context).pop(true);
      }
      return;
    }
    if (result.mobileForLogin != null && result.mobileForLogin!.isNotEmpty) {
      setState(() {
        _mobileController.text =
            PhoneValidation.normalizeIndianMobile(result.mobileForLogin!);
        _passwordController.clear();
      });
      _toast(s.accountCreatedSignIn, error: false);
    }
  }

  Future<void> _updateProfile() async {
    final s = context.s;
    final name = _nameController.text.trim();
    final mobile = _mobileController.text.trim();
    final email = _emailController.text.trim();
    if (name.length < 2) {
      _toast(s.enterFullNameMin2, error: true);
      return;
    }
    if (email.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _toast(s.enterValidEmail, error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await _store.save(name: name, mobile: mobile, email: email);
      if (!mounted) return;
      _toast(s.accountUpdatedToast, error: false);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _toast(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await _store.signOut();
    if (!mounted) return;
    _nameController.clear();
    _mobileController.clear();
    _emailController.clear();
    _passwordController.clear();
    setState(() {});
  }

  void _toast(String message, {required bool error}) {
    showAppWarning(context, message, error: error);
  }

  void _openSupport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final signedIn = _store.isSignedIn;

    if (signedIn && !widget.isInitialGate) {
      return _SignedInAccountView(
        nameController: _nameController,
        mobileController: _mobileController,
        emailController: _emailController,
        saving: _saving,
        onChanged: () => setState(() {}),
        onSave: _updateProfile,
        onChangePassword: _openChangePassword,
        onSignOut: _signOut,
        onBack: () => Navigator.of(context).pop(),
      );
    }

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (!widget.isInitialGate)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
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
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    12,
                    0,
                    8 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          Center(
                            child: Image.asset(
                              AppBrand.logoAsset,
                              height: 72,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            AppBrand.name,
                            textAlign: TextAlign.center,
                            style: AppTheme.headingSerif(
                              size: 32,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.signInToContinue,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              size: 14,
                              color: AppColors.textGray,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 28),
                          AuthTextField(
                            controller: _mobileController,
                            label: s.mobileNumber,
                            hint: s.mobileHintDigits69,
                            keyboardType: TextInputType.phone,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 14),
                          AuthTextField(
                            controller: _passwordController,
                            label: s.password,
                            hint: s.yourPassword,
                            obscureText: _obscure,
                            onChanged: (_) => setState(() {}),
                            suffix: IconButton(
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textGray,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _loading ? null : _forgotPassword,
                              child: Text(
                                s.forgotPassword,
                                style: AppTheme.body(
                                  size: 12.5,
                                  color: AppColors.primaryPurple,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          PremiumButton(
                            label: s.signIn,
                            expanded: true,
                            showArrow: false,
                            icon: Icons.login_rounded,
                            isLoading: _loading,
                            onPressed: _loading ? null : _signIn,
                          ),
                          const SizedBox(height: 18),
                          TextButton(
                            onPressed: _loading ? null : _openCreateAccount,
                            child: Text(
                              s.createAnAccount,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (widget.isInitialGate) ...[
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: _loading ? null : _continueAsGuest,
                              child: Text(
                                s.continueAsGuest,
                                style: AppTheme.body(
                                  size: 13,
                                  color: AppColors.textGray,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    AuthFooter(
                      onWhyLaneCart: () => showWhyLaneCartSheet(context),
                      onTerms: () => LegalLinks.openTerms(),
                      onContactSupport: _openSupport,
                    ),
                  ],
                ),
              ),
              AuthBottomSupportBar(
                onHelp: _openSupport,
                onSupport: _openSupport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignedInAccountView extends StatelessWidget {
  const _SignedInAccountView({
    required this.nameController,
    required this.mobileController,
    required this.emailController,
    required this.saving,
    required this.onChanged,
    required this.onSave,
    required this.onChangePassword,
    required this.onSignOut,
    required this.onBack,
  });

  final TextEditingController nameController;
  final TextEditingController mobileController;
  final TextEditingController emailController;
  final bool saving;
  final VoidCallback onChanged;
  final VoidCallback onSave;
  final VoidCallback onChangePassword;
  final VoidCallback onSignOut;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onBack,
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
                        s.myAccount,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    28 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Text(
                      s.updateDetailsHint,
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textGray,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    AuthTextField(
                      controller: nameController,
                      label: s.fullName,
                      hint: s.yourNameHint,
                      onChanged: (_) => onChanged(),
                    ),
                    const SizedBox(height: 14),
                    AuthTextField(
                      controller: mobileController,
                      label: s.mobileNumber,
                      hint: s.mobileHintShort,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => onChanged(),
                    ),
                    const SizedBox(height: 14),
                    AuthTextField(
                      controller: emailController,
                      label: s.emailOptional,
                      hint: s.emailHintExample,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => onChanged(),
                    ),
                    const SizedBox(height: 22),
                    PremiumButton(
                      label: s.saveChanges,
                      expanded: true,
                      showArrow: false,
                      isLoading: saving,
                      onPressed: saving ? null : onSave,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: onChangePassword,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryPurple,
                        side: BorderSide(
                          color: AppColors.primaryPurple.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        s.changePassword,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: onSignOut,
                      child: Text(
                        s.signOut,
                        style: AppTheme.body(
                          size: 14,
                          color: const Color(0xFFE53935),
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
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
