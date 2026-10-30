import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../landing/landing_screen.dart';
import '../profile/help_support_screen.dart';
import '../profile/models/help_support_content.dart';
import 'auth_service.dart';
import 'register_shop_screen.dart';
import 'vendor_auth_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _shopIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoggingIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadRememberedCredentials();
      if (!mounted) return;
      await _tryRestoreSession();
    });
  }

  Future<void> _loadRememberedCredentials() async {
    final remembered = await _authService.loadRememberedLogin();
    if (!mounted || !remembered.enabled) return;

    setState(() {
      _rememberMe = true;
      if (remembered.identifier.isNotEmpty) {
        _shopIdController.text = remembered.identifier;
      }
      if (remembered.password.isNotEmpty) {
        _passwordController.text = remembered.password;
      }
    });
  }

  Future<void> _tryRestoreSession() async {
    if (!await _authService.hasSession()) return;
    if (!mounted) return;
    await VendorAuthRouter.openHome(context, authService: _authService);
  }

  @override
  void dispose() {
    _shopIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LandingScreen()),
      (route) => false,
    );
  }

  Future<void> _onLogin() async {
    final rawIdentifier = _shopIdController.text.trim();
    final password = _passwordController.text.trim();

    if (rawIdentifier.isEmpty || password.isEmpty) {
      _showMessage(context.s.enterPhonePassword);
      return;
    }

    final identifier = _normalizeLoginIdentifier(rawIdentifier);

    setState(() => _isLoggingIn = true);
    try {
      final vendor = await _authService.login(
        identifier: identifier,
        password: password,
      );
      await _authService.persistRememberLogin(
        remember: _rememberMe,
        identifier: identifier,
        password: password,
      );
      if (!mounted) return;
      await VendorAuthRouter.openHomeForVendor(context, vendor);
    } on ApiException catch (error) {
      if (!mounted) return;
      final msg = error.message;
      final hint = kDebugMode ? '\n(${ApiConfig.baseUrl})' : '';
      _showMessage('$msg$hint');
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        kDebugMode
            ? '${context.s.loginFailed}\n$error\n(${ApiConfig.baseUrl})'
            : context.s.loginFailed,
      );
    } finally {
      if (mounted) setState(() => _isLoggingIn = false);
    }
  }

  /// Keep 10-digit mobile (strip +91 / 0 / spaces) or shopId as-is.
  String _normalizeLoginIdentifier(String raw) {
    final trimmed = raw.trim();
    if (RegExp(r'^LOC-', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed.toUpperCase();
    }
    var digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (RegExp(r'^\d{10}$').hasMatch(digits)) {
      return digits;
    }
    return trimmed;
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
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: Stack(
        children: [
          const _LoginBackground(),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      20 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: Column(
                      children: [
                        _LoginTopBar(onBack: _onBack),
                        const SizedBox(height: 28),
                        const _LoginHero(),
                        const SizedBox(height: 28),
                        _LoginCard(
                          shopIdController: _shopIdController,
                          passwordController: _passwordController,
                          obscurePassword: _obscurePassword,
                          rememberMe: _rememberMe,
                          isLoading: _isLoggingIn,
                          onTogglePassword: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                          onRememberChanged: (value) {
                            setState(() => _rememberMe = value ?? false);
                          },
                          onLogin: _onLogin,
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              SmoothPageRoute(
                                page: const RegisterShopScreen(),
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primaryPurple.withValues(alpha: 0.12),
                              ),
                            ),
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: AppTheme.body(size: 13),
                                children: [
                                  TextSpan(text: '${context.s.newToLaneCart} '),
                                  TextSpan(
                                    text: context.s.registerYourShop,
                                    style: AppTheme.body(
                                      size: 13,
                                      color: AppColors.primaryPurple,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const _LucknowTagline(),
                      ],
                    ),
                  ),
                ),
                const _BottomSupportBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginBackground extends StatelessWidget {
  const _LoginBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.lavender, AppColors.offWhite, AppColors.white],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
        Positioned(
          top: -60,
          right: -40,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryPurple.withValues(alpha: 0.06),
            ),
          ),
        ),
        Positioned(
          top: 120,
          left: -50,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.neonPurple.withValues(alpha: 0.05),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginTopBar extends StatelessWidget {
  const _LoginTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PremiumBackButton(onPressed: onBack),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 14,
                  color: AppColors.yellow,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                context.s.laneCartVendor,
                style: AppTheme.headingSerif(size: 15, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      children: [
        Image.asset(
          'assets/images/lane_cart_logo.png',
          width: 88,
          height: 88,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 18),
        Text(
          s.vendorPortal,
          style: AppTheme.headingSerif(
            size: 30,
            color: AppColors.primaryPurple,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          s.loginTagline,
          textAlign: TextAlign.center,
          style: AppTheme.body(size: 13, height: 1.45),
        ),
      ],
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.shopIdController,
    required this.passwordController,
    required this.obscurePassword,
    required this.rememberMe,
    required this.isLoading,
    required this.onTogglePassword,
    required this.onRememberChanged,
    required this.onLogin,
  });

  final TextEditingController shopIdController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool rememberMe;
  final bool isLoading;
  final VoidCallback onTogglePassword;
  final ValueChanged<bool?> onRememberChanged;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.lavender,
                  AppColors.white.withValues(alpha: 0.4),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryPurple, AppColors.neonPurple],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.login_rounded,
                    size: 20,
                    color: AppColors.yellow,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.loginToShop,
                        style: AppTheme.body(
                          size: 15,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        s.welcomeBack,
                        style: AppTheme.body(size: 11.5, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FieldLabel(s.phoneNumber.toUpperCase()),
                const SizedBox(height: 8),
                _InputField(
                  controller: shopIdController,
                  hint: s.tenDigitMobileHint,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _FieldLabel(s.password.toUpperCase())),
                    GestureDetector(
                      onTap: () {},
                      child: Text(
                        s.forgotPassword,
                        style: AppTheme.body(
                          size: 11,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _InputField(
                  controller: passwordController,
                  hint: s.enterPasswordHint,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: obscurePassword,
                  suffix: IconButton(
                    onPressed: onTogglePassword,
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.textGray,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: rememberMe,
                        onChanged: onRememberChanged,
                        activeColor: AppColors.primaryPurple,
                        side: const BorderSide(
                          color: AppColors.borderGray,
                          width: 1.5,
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.rememberMe,
                      style: AppTheme.body(size: 12, color: AppColors.textGray),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                PremiumButton(
                  label: s.login,
                  expanded: true,
                  isLoading: isLoading,
                  onPressed: isLoading ? null : onLogin,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTheme.body(
        size: 10,
        color: AppColors.textGray,
        weight: FontWeight.w600,
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.hint,
    required this.prefixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final IconData prefixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      scrollPadding: AppTheme.keyboardScrollPadding,
      style: AppTheme.body(size: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(
          size: 14,
          color: AppColors.textGray.withValues(alpha: 0.55),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Icon(prefixIcon, size: 20, color: AppColors.primaryPurple),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 44),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.lavender.withValues(alpha: 0.45),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.4),
        ),
      ),
    );
  }
}

class _LucknowTagline extends StatelessWidget {
  const _LucknowTagline();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  AppColors.borderGray,
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            context.s.lucknowDigitalPride,
            style: AppTheme.body(
              size: 10,
              color: AppColors.textGray.withValues(alpha: 0.75),
              weight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.borderGray,
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BottomSupportBar extends StatelessWidget {
  const _BottomSupportBar();

  void _openHelp(BuildContext context) {
    Navigator.of(context).push(
      SmoothPageRoute(
        page: const HelpSupportScreen(scope: HelpSupportScope.help),
      ),
    );
  }

  void _openSupport(BuildContext context) {
    Navigator.of(context).push(
      SmoothPageRoute(
        page: const HelpSupportScreen(scope: HelpSupportScope.support),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderGray.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _SupportItem(
              icon: Icons.help_outline_rounded,
              label: s.help,
              onTap: () => _openHelp(context),
            ),
            Container(width: 1, height: 20, color: AppColors.borderGray),
            _SupportItem(
              icon: Icons.headset_mic_outlined,
              label: s.supportLabel,
              onTap: () => _openSupport(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportItem extends StatelessWidget {
  const _SupportItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.textGray),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.body(size: 13, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }
}
