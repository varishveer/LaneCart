import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/premium_button.dart';
import '../shell/customer_shell_screen.dart';
import 'create_account_screen.dart';
import 'sign_in_screen.dart';
import 'widgets/auth_text_field.dart';

/// Standalone login route (kept for nested pushes). Prefer [SignInScreen].
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.isInitialGate = false,
    this.initialMobile,
  });

  final bool isInitialGate;
  final String? initialMobile;

  static Future<bool?> open(
    BuildContext context, {
    bool isInitialGate = false,
    String? initialMobile,
  }) {
    return Navigator.of(context).push<bool>(
      FadeSlidePageRoute(
        page: SignInScreen(
          isInitialGate: isInitialGate,
          initialMobile: initialMobile,
        ),
      ),
    );
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _store = ProfileStore.instance;
  bool _loading = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialMobile?.trim() ?? '';
    if (seed.isNotEmpty) {
      _mobileController.text = PhoneValidation.normalizeIndianMobile(seed);
    }
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final s = context.s;
    final mobileError = PhoneValidation.validationError(_mobileController.text);
    if (mobileError != null) {
      showAppWarning(context, mobileError);
      return;
    }
    if (_passwordController.text.isEmpty) {
      showAppWarning(context, s.enterYourPassword);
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
      showAppWarning(
        context,
        message.isNotEmpty ? message : s.couldNotSignIn,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreate() async {
    final result = await CreateAccountScreen.open(
      context,
      isInitialGate: widget.isInitialGate,
    );
    if (!mounted || result == null) return;
    if (result.alreadySignedIn) {
      if (widget.isInitialGate) {
        Navigator.of(context).pushAndRemoveUntil(
          FadeSlidePageRoute<void>(page: const CustomerShellScreen()),
          (_) => false,
        );
      } else {
        Navigator.of(context).pop(true);
      }
      return;
    }
    if (result.mobileForLogin != null) {
      setState(() {
        _mobileController.text =
            PhoneValidation.normalizeIndianMobile(result.mobileForLogin!);
        _passwordController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              if (!widget.isInitialGate)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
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
                          s.signIn,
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
                      s.welcomeBack,
                      style: AppTheme.headingSerif(
                        size: 26,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.enterMobilePassword,
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textGray,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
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
                    const SizedBox(height: 24),
                    PremiumButton(
                      label: s.signIn,
                      expanded: true,
                      showArrow: false,
                      icon: Icons.login_rounded,
                      isLoading: _loading,
                      onPressed: _loading ? null : _submit,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _loading ? null : _openCreate,
                      child: Text(
                        s.createAnAccount,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (widget.isInitialGate)
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () {
                                Navigator.of(context).pushReplacement(
                                  FadeSlidePageRoute<void>(
                                    page: const CustomerShellScreen(),
                                  ),
                                );
                              },
                        child: Text(
                          s.continueAsGuest,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      '${AppBrand.name} · ${AppBrand.market}',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(size: 11),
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
