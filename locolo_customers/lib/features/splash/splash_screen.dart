import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/config/api_config.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/l10n/language_picker_dialog.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../profile/sign_in_screen.dart';
import '../shell/customer_shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _exitController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _exitOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _logoFade = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _textFade = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _exitOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOutCubic),
    );

    _enterController.forward();
    unawaited(() async {
      await ApiConfig.warmCache();
      try {
        // One parallel probe on cold start (~0.8s), then cache for the session.
        await ApiConfig.resolve(force: true);
      } catch (_) {}
    }());
    Future.delayed(const Duration(milliseconds: 2200), _finish);
  }

  Future<void> _finish() async {
    if (!mounted) return;

    final locale = LocaleController.instance;
    if (!locale.isLoaded) {
      await locale.load();
    }
    if (!mounted) return;

    // Keep splash visible behind the dialog (don't fade out first —
    // that left a solid black screen under the language picker).
    if (!locale.hasChosenLanguage) {
      await showLanguagePreferenceDialog(context, firstLaunch: true);
      if (!mounted) return;
    }

    await _exitController.forward();
    if (!mounted) return;
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    final signedIn = ProfileStore.instance.isSignedIn;
    Navigator.of(context).pushReplacement(
      FadeSlidePageRoute<void>(
        duration: const Duration(milliseconds: 480),
        offsetY: 12,
        page: signedIn
            ? const CustomerShellScreen()
            : const SignInScreen(isInitialGate: true),
      ),
    );
  }

  @override
  void dispose() {
    _enterController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _exitOpacity,
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF3F9FF),
                Color(0xFFE8F4FF),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Image.asset(
                          AppBrand.logoAsset,
                          width: 196,
                          height: 196,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: _textFade,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          children: [
                            Text(
                              AppBrand.name,
                              textAlign: TextAlign.center,
                              style: AppTheme.headingSerif(
                                size: 34,
                                color: AppColors.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              context.s.appTagline,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textGray,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
