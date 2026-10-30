import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'pending_approval_screen.dart';
import '../home/vendor_shell_screen.dart';

class VendorAuthRouter {
  static Future<void> openHome(BuildContext context, {AuthService? authService}) {
    return _routeForVendor(
      context,
      authService: authService ?? AuthService(),
    );
  }

  static Future<void> openHomeForVendor(
    BuildContext context,
    Map<String, dynamic> vendor,
  ) {
    return _pushDestination(context, vendor);
  }

  static Future<void> _routeForVendor(
    BuildContext context, {
    required AuthService authService,
  }) async {
    Map<String, dynamic>? vendor = await authService.getStoredVendor();

    if (vendor == null) {
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      return;
    }

    try {
      vendor = await authService.fetchMe() ?? vendor;
    } on ApiException catch (error) {
      // Only clear session on real auth rejection — not network blips.
      if (error.statusCode == 401 || error.statusCode == 403) {
        await authService.logout();
        if (!context.mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
        return;
      }
      // Other API errors: keep cached session so reopen still works.
    } catch (_) {
      // Offline / unreachable: continue with cached vendor profile.
    }

    if (!context.mounted || vendor == null) return;
    await _pushDestination(context, vendor);
  }

  static Future<void> _pushDestination(
    BuildContext context,
    Map<String, dynamic> vendor,
  ) {
    final Widget destination;
    if (isVendorActive(vendor)) {
      destination = const VendorShellScreen();
    } else if (isVendorPending(vendor)) {
      destination = const PendingApprovalScreen();
    } else {
      destination = const LoginScreen();
    }

    return Navigator.of(context).pushAndRemoveUntil(
      SmoothPageRoute(page: destination),
      (route) => false,
    );
  }
}
