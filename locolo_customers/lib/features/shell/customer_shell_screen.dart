import 'package:flutter/material.dart';

import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/enquiry/enquiry_store.dart';
import '../../core/product/product_deep_link_handler.dart';
import '../../core/widgets/app_page_background.dart';
import '../cart/cart_screen.dart';
import '../enquiry/enquiry_screen.dart';
import '../explore/explore_screen.dart';
import '../home/home_screen.dart';
import '../home/widgets/customer_bottom_nav.dart';
import '../profile/profile_screen.dart';

class CustomerShellScreen extends StatefulWidget {
  const CustomerShellScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  State<CustomerShellScreen> createState() => _CustomerShellScreenState();
}

class _CustomerShellScreenState extends State<CustomerShellScreen>
    with WidgetsBindingObserver {
  static const _enquiryTabIndex = 3;

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 4);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ProductDeepLinkHandler.instance.tryOpenPending();
      if (_currentIndex == _enquiryTabIndex) {
        EnquiryStore.instance.startWatching();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // ignore: unawaited_futures
      EnquiryStore.instance.refreshIfNeeded(force: true);
      EnquiryStore.instance.resumePolling();
      // ignore: unawaited_futures
      EnquiryOrderStore.instance.pollNow();
      EnquiryOrderStore.instance.resumePolling();
    } else if (state == AppLifecycleState.paused) {
      EnquiryStore.instance.pausePolling();
      EnquiryOrderStore.instance.pausePolling();
    }
  }

  void _onTabTap(int index) {
    final leavingEnquiry = _currentIndex == _enquiryTabIndex;
    final enteringEnquiry = index == _enquiryTabIndex;

    if (index == _currentIndex) {
      if (enteringEnquiry) {
        // ignore: unawaited_futures
        EnquiryStore.instance.refreshFromBackend(silent: true);
      }
      return;
    }

    setState(() => _currentIndex = index);

    if (leavingEnquiry && !enteringEnquiry) {
      EnquiryStore.instance.stopWatching();
    }
    if (enteringEnquiry) {
      EnquiryStore.instance.startWatching();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            const HomeScreen(),
            const ExploreScreen(),
            CartScreen(
              asTab: true,
              onAddMoreProducts: () => _onTabTap(1),
            ),
            const EnquiryScreen(),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: CustomerBottomNav(
          currentIndex: _currentIndex,
          onTap: _onTabTap,
        ),
      ),
    );
  }
}
