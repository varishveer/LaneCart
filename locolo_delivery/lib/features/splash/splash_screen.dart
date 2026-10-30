import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/language_picker_dialog.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_colors.dart';
import '../auth/delivery_auth_service.dart';
import '../auth/login_screen.dart';
import '../shell/delivery_shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;

  late final AnimationController _exitController;
  late final Animation<double> _splashOpacity;

  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.splashPurple,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoFade = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOut,
    );
    _logoScale = Tween<double>(begin: 0.82, end: 1).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _splashOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 2200), _finishSplash);
  }

  Future<void> _finishSplash() async {
    if (!mounted || _navigating) return;
    _navigating = true;

    final locale = LocaleController.instance;
    if (!locale.hasChosenLanguage && mounted) {
      await showLanguagePreferenceDialog(context, firstLaunch: true);
    }

    final auth = DeliveryAuthService.instance;
    final loggedIn = await auth.hasSession();
    if (loggedIn) {
      await auth.hydrateAccessFromStorage();
      await auth.refreshSession();
    }

    await _exitController.forward();
    if (!mounted) return;

    final next = loggedIn ? const DeliveryShellScreen() : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => next,
        transitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _splashOpacity,
      builder: (context, child) {
        return Opacity(opacity: _splashOpacity.value, child: child);
      },
      child: Scaffold(
        backgroundColor: AppColors.splashPurple,
        body: Center(
          child: FadeTransition(
            opacity: _logoFade,
            child: ScaleTransition(
              scale: _logoScale,
              child: Image.asset(
                AppBrand.logoAsset,
                width: 168,
                height: 168,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
