import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/brand/app_brand.dart';
import 'core/l10n/l10n_scope.dart';
import 'core/l10n/locale_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/partner_profile_store.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  await Future.wait([
    PartnerProfileStore.instance.load(),
    LocaleController.instance.load(),
  ]);
  runApp(const LaneCartDeliveryApp());
}

class LaneCartDeliveryApp extends StatelessWidget {
  const LaneCartDeliveryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LocaleScope(
      controller: LocaleController.instance,
      child: ListenableBuilder(
        listenable: LocaleController.instance,
        builder: (context, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: AppBrand.partnerName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
