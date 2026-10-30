import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import '../../core/config/api_config.dart';
import '../../core/l10n/language_picker_dialog.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_service.dart';
import '../auth/vendor_auth_router.dart';
import '../landing/landing_screen.dart';
import '../landing/widgets/landing_subscription_note_overlay.dart';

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

  final _authService = AuthService();

  bool _splashRemoved = false;
  bool _showSubscriptionNote = false;
  bool _routing = false;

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
      duration: const Duration(milliseconds: 1100),
    );
    _splashOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _logoController.forward();
    unawaited(ApiConfig.resolve());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FlutterNativeSplash.remove();
    });
    Future.delayed(const Duration(milliseconds: 2400), _startExit);
  }

  void _startExit() {
    if (!mounted) return;
    _exitController.forward().whenComplete(() {
      if (mounted) {
        setState(() => _splashRemoved = true);
      }
      _onSplashFinished();
    });
  }

  Future<void> _onSplashFinished() async {
    if (!mounted || _routing) return;
    _routing = true;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    final locale = LocaleController.instance;
    if (!locale.isLoaded) {
      await locale.load();
    }
    if (!mounted) return;

    // Fresh install only — once chosen, never auto-prompt again.
    if (!locale.hasChosenLanguage) {
      await showLanguagePreferenceDialog(context, firstLaunch: true);
      if (!mounted) return;
    }

    // Keep session across app restarts until explicit logout / uninstall.
    if (await _authService.hasSession()) {
      if (!mounted) return;
      await VendorAuthRouter.openHome(context, authService: _authService);
      return;
    }

    if (!mounted) return;
    setState(() {
      _splashRemoved = true;
      _showSubscriptionNote = true;
      _routing = false;
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const LandingScreen(),
        if (!_splashRemoved)
          IgnorePointer(
            ignoring: _exitController.status != AnimationStatus.dismissed,
            child: FadeTransition(
              opacity: _splashOpacity,
              child: ColoredBox(
                color: AppColors.splashPurple,
                child: Center(
                  child: FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: Image.asset(
                        'assets/images/lane_cart_logo.png',
                        width: 120,
                        height: 120,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_showSubscriptionNote)
          LandingSubscriptionNoteOverlay(
            onClose: () => setState(() => _showSubscriptionNote = false),
          ),
      ],
    );
  }
}
