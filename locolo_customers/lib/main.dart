import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/brand/app_brand.dart';
import 'core/cart/cart_store.dart';
import 'core/enquiry/enquiry_order_store.dart';
import 'core/enquiry/enquiry_store.dart';
import 'core/l10n/l10n_scope.dart';
import 'core/l10n/locale_controller.dart';
import 'core/orders/local_order_store.dart';
import 'core/price_request/price_request_service.dart';
import 'core/product/product_deep_link_handler.dart';
import 'core/profile/address_store.dart';
import 'core/profile/profile_store.dart';
import 'core/recent/recent_view_store.dart';
import 'core/theme/app_theme.dart';
import 'core/wishlist/wishlist_store.dart';
import 'features/splash/splash_screen.dart';

final appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  await Future.wait([
    LocaleController.instance.load(),
    WishlistStore.instance.init(),
    EnquiryStore.instance.init(),
    EnquiryOrderStore.instance.init(),
    LocalOrderStore.instance.init(),
    ProfileStore.instance.init(),
    AddressStore.instance.init(),
    CartStore.instance.init(),
    PriceRequestStore.instance.init(),
    RecentViewStore.instance.init(),
    ProductDeepLinkHandler.instance.init(),
  ]);
  runApp(const LaneCartCustomersApp());
}

class LaneCartCustomersApp extends StatefulWidget {
  const LaneCartCustomersApp({super.key});

  @override
  State<LaneCartCustomersApp> createState() => _LaneCartCustomersAppState();
}

class _LaneCartCustomersAppState extends State<LaneCartCustomersApp> {
  @override
  void initState() {
    super.initState();
    ProductDeepLinkHandler.instance.attachNavigator(appNavigatorKey);
  }

  @override
  Widget build(BuildContext context) {
    return LocaleScope(
      controller: LocaleController.instance,
      child: ListenableBuilder(
        listenable: LocaleController.instance,
        builder: (context, _) {
          return MaterialApp(
            navigatorKey: appNavigatorKey,
            title: AppBrand.name,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
