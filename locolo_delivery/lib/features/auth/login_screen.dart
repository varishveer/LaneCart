import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/shell_backdrop.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../profile/help_support_screen.dart';
import '../profile/how_deliveries_work_screen.dart';
import '../shell/delivery_shell_screen.dart';
import 'delivery_auth_service.dart';
import 'register_screen.dart';
import 'widgets/login_footer.dart';
import 'widgets/why_lane_cart_sheet.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.prefillPhone});

  final String? prefillPhone;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;

  final _auth = DeliveryAuthService.instance;
  bool _obscure = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.prefillPhone ?? '');
    _passwordController = TextEditingController();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await _auth.login(
        phone: _phoneController.text,
        password: _passwordController.text,
      );
      await _auth.hydrateAccessFromStorage();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const DeliveryShellScreen(),
          transitionDuration: const Duration(milliseconds: 520),
          transitionsBuilder: (_, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
                child: child,
              ),
            );
          },
        ),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
    );
  }

  void _openHelp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HelpSupportScreen(scope: HelpSupportScope.help),
      ),
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const HelpSupportScreen(scope: HelpSupportScope.support),
      ),
    );
  }

  void _openHowDeliveriesWork() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HowDeliveriesWorkScreen(),
      ),
    );
  }

  Future<void> _forgotPassword() async {
    final s = context.s;
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.enterPhoneFirst),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            s.requestPasswordReset,
            style: AppTheme.headingSerif(
              size: 20,
              color: AppColors.primaryPurple,
            ),
          ),
          content: Text(
            s.passwordResetConfirm(phone),
            style: AppTheme.body(size: 13, color: AppColors.textGray, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                s.cancel,
                style: AppTheme.body(size: 14, color: AppColors.textGray),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                s.sendRequest,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final message = await _auth.requestPasswordReset(phone: phone);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      backgroundColor: AppColors.shellBg,
      body: ShellBackdrop(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                      child: Column(
                        children: [
                          StaggeredEntrance(
                            controller: _entranceController,
                            index: 0,
                            child: Column(
                              children: [
                                Container(
                                  width: 88,
                                  height: 88,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.white,
                                        Color(0xFFEAF4FF),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: AppColors.neonPurple
                                          .withValues(alpha: 0.2),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.neonPurple
                                            .withValues(alpha: 0.22),
                                        blurRadius: 24,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    AppBrand.logoAsset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  AppBrand.name,
                                  style: AppTheme.headingSerif(
                                    size: 18,
                                    color: AppColors.neonPurple,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Welcome back',
                                  style: AppTheme.headingSerif(
                                    size: 30,
                                    color: AppColors.primaryPurple,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.loginToContinue(AppBrand.name),
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.textGray,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          StaggeredEntrance(
                            controller: _entranceController,
                            index: 1,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [AppColors.white, Color(0xFFF5FAFF)],
                                ),
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: AppColors.primaryPurple
                                      .withValues(alpha: 0.08),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.10),
                                    blurRadius: 24,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.phoneNumber,
                                    style: AppTheme.body(
                                      size: 12,
                                      color: AppColors.textGray,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    maxLength: 10,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: AppTheme.body(
                                      size: 15,
                                      color: AppColors.textDark,
                                      weight: FontWeight.w600,
                                    ),
                                    decoration: _inputDecoration(
                                      hint: s.phoneHint,
                                      prefix: '+91  ',
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    s.password,
                                    style: AppTheme.body(
                                      size: 12,
                                      color: AppColors.textGray,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _passwordController,
                                    obscureText: _obscure,
                                    style: AppTheme.body(
                                      size: 15,
                                      color: AppColors.textDark,
                                      weight: FontWeight.w600,
                                    ),
                                    decoration: _inputDecoration(
                                      hint: s.enterPassword,
                                      suffix: IconButton(
                                        onPressed: () => setState(
                                          () => _obscure = !_obscure,
                                        ),
                                        icon: Icon(
                                          _obscure
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: AppColors.textGray,
                                        ),
                                      ),
                                    ),
                                    onSubmitted: (_) => _login(),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _loading ? null : _forgotPassword,
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        s.forgotPassword,
                                        style: AppTheme.body(
                                          size: 13,
                                          color: AppColors.primaryPurple,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  PremiumButton(
                                    label: _loading ? s.loggingIn : s.login,
                                    expanded: true,
                                    showArrow: !_loading,
                                    onPressed: _loading ? null : _login,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          StaggeredEntrance(
                            controller: _entranceController,
                            index: 2,
                            child: Column(
                              children: [
                                Text(
                                  s.dontHaveAccount,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.textGray,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                PremiumButton(
                                  label: s.registerAsPartner,
                                  expanded: true,
                                  showArrow: true,
                                  outlined: true,
                                  onPressed: _openRegister,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: LoginFooter(
                      onWhyLaneCart: () => showWhyLaneCartSheet(context),
                      onHowItWorks: _openHowDeliveriesWork,
                      onContactSupport: _openSupport,
                    ),
                  ),
                ],
              ),
            ),
            LoginBottomSupportBar(
              onHelp: _openHelp,
              onSupport: _openSupport,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    String? prefix,
    Widget? suffix,
  }) {
    return InputDecoration(
      counterText: '',
      hintText: hint,
      prefixText: prefix,
      suffixIcon: suffix,
      hintStyle: AppTheme.body(size: 14, color: AppColors.textGray),
      filled: true,
      fillColor: AppColors.offWhite,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.4),
      ),
    );
  }
}
