import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'core/l10n/l10n_scope.dart';
import 'core/l10n/locale_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );
  await LocaleController.instance.load();
  runApp(const LaneCartVendorsApp());
}

class LaneCartVendorsApp extends StatelessWidget {
  const LaneCartVendorsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final localeController = LocaleController.instance;
    // LocaleScope outside so language change notifies dependents without
    // remounting MaterialApp's navigator when only the theme needs refresh.
    return LocaleScope(
      controller: localeController,
      child: ListenableBuilder(
        listenable: localeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'Lane Cart Vendor',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
