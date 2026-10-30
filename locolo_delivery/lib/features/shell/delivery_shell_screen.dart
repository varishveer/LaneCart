import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/config/app_refresh.dart';
import '../../core/session/rider_access_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/shell_backdrop.dart';
import '../auth/delivery_auth_service.dart';
import '../earnings/earnings_screen.dart';
import '../home/home_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import 'widgets/delivery_bottom_nav.dart';

class DeliveryShellScreen extends StatefulWidget {
  const DeliveryShellScreen({super.key});

  @override
  State<DeliveryShellScreen> createState() => _DeliveryShellScreenState();
}

class _DeliveryShellScreenState extends State<DeliveryShellScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _auth = DeliveryAuthService.instance;
  Timer? _sessionRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth.hydrateAccessFromStorage();
    _auth.refreshSession();
    _startSessionRefresh();
  }

  void _startSessionRefresh() {
    _sessionRefreshTimer?.cancel();
    _sessionRefreshTimer = Timer.periodic(AppRefresh.interval, (_) {
      _auth.refreshSession();
    });
  }

  @override
  void dispose() {
    _sessionRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _auth.refreshSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderAccessController.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.shellBg,
          body: ShellBackdrop(
            child: SafeArea(
              bottom: false,
              child: IndexedStack(
                index: _currentIndex,
                children: const [
                  HomeScreen(),
                  EarningsScreen(),
                  OrdersScreen(),
                  ProfileScreen(),
                ],
              ),
            ),
          ),
          bottomNavigationBar: DeliveryBottomNav(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
          ),
        );
      },
    );
  }
}
