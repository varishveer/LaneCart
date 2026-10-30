import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/config/app_config.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/l10n/language_picker_dialog.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/motion/pressable_scale.dart';
import '../../core/orders/local_order_store.dart';
import '../../core/profile/address_store.dart';
import '../../core/profile/profile_store.dart';
import '../../core/support/support_contact.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import 'addresses_screen.dart';
import 'orders_screen.dart';
import 'sign_in_screen.dart';
import 'support_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _profile = ProfileStore.instance;
  final _addresses = AddressStore.instance;
  final _catalogOrders = LocalOrderStore.instance;
  final _enquiryOrders = EnquiryOrderStore.instance;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _profile.addListener(_onChanged);
    _addresses.addListener(_onChanged);
    _catalogOrders.addListener(_onChanged);
    _enquiryOrders.addListener(_onChanged);
    if (!_addresses.isReady) {
      // ignore: unawaited_futures
      _addresses.init();
    }
    if (!_catalogOrders.isReady) {
      // ignore: unawaited_futures
      _catalogOrders.init();
    } else {
      // ignore: unawaited_futures
      _catalogOrders.refreshFromBackend();
    }
    if (!_enquiryOrders.isReady) {
      // ignore: unawaited_futures
      _enquiryOrders.init();
    } else {
      // ignore: unawaited_futures
      _enquiryOrders.refreshFromBackend(silent: true);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _profile.removeListener(_onChanged);
    _addresses.removeListener(_onChanged);
    _catalogOrders.removeListener(_onChanged);
    _enquiryOrders.removeListener(_onChanged);
    _entranceController.dispose();
    super.dispose();
  }

  int get _totalOrders =>
      _catalogOrders.orders.length + _enquiryOrders.orders.length;

  static String _maskMobile(String? mobile) {
    final digits = PhoneValidation.normalizeIndianMobile(mobile);
    if (digits.length < 2) return '—';
    final visible = digits.substring(digits.length - 2);
    return '${'x' * (digits.length - 2)}$visible';
  }

  void _open(Widget page) {
    Navigator.of(context).push(FadeSlidePageRoute<void>(page: page));
  }

  Future<void> _confirmSignOut() async {
    final s = context.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          s.signOutQ,
          style: AppTheme.headingSerif(size: 22, color: AppColors.primaryPurple),
        ),
        content: Text(
          s.signOutBody,
          style: AppTheme.body(size: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              s.signOut,
              style: AppTheme.body(
                size: 14,
                color: const Color(0xFFE53935),
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await _profile.signOut();
  }

  Future<void> _changeLanguage() async {
    await showLanguagePreferenceDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final signedIn = _profile.isSignedIn;
    final defaultAddress = _addresses.defaultAddress;

    return AppPageBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _entranceController,
                curve: const Interval(0, 0.35, curve: Curves.easeOut),
              ),
              child: Text(
                s.profile,
                style: AppTheme.headingSerif(
                  size: 30,
                  color: AppColors.primaryPurple,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _entranceController,
                curve: const Interval(0.05, 0.45, curve: Curves.easeOut),
              ),
              child: _ProfileHero(
                signedIn: signedIn,
                name: signedIn ? _profile.displayName : s.guest,
                maskedMobile: signedIn ? _maskMobile(_profile.mobile) : null,
                totalOrders: _totalOrders,
                totalOrdersLabel: s.totalOrders,
                signInHint: s.signInToSeeDetails,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              s.account,
              style: AppTheme.body(
                size: 12,
                color: AppColors.textGray,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.receipt_long_outlined,
              title: s.orders,
              subtitle: s.ordersSubtitle,
              onTap: () => _open(const OrdersScreen()),
            ),
            const SizedBox(height: 8),
            _ProfileTile(
              icon: Icons.favorite_border_rounded,
              title: s.wishlist,
              subtitle: s.wishlistSubtitle,
              onTap: () => _open(const WishlistScreen()),
            ),
            const SizedBox(height: 8),
            _ProfileTile(
              icon: Icons.person_outline_rounded,
              title: signedIn ? s.myAccount : s.signIn,
              subtitle: signedIn
                  ? (_profile.email.isNotEmpty
                      ? '${_profile.mobile} · ${_profile.email}'
                      : _profile.mobile)
                  : s.signInMobilePassword,
              onTap: () => _open(const SignInScreen()),
            ),
            const SizedBox(height: 8),
            _ProfileTile(
              icon: Icons.location_on_outlined,
              title: s.myAddresses,
              subtitle: defaultAddress == null
                  ? s.addADeliveryAddress
                  : defaultAddress.singleLine,
              onTap: () => _open(const AddressesScreen()),
            ),
            const SizedBox(height: 8),
            _ProfileTile(
              icon: Icons.translate_rounded,
              title: s.appLanguage,
              subtitle: context.appLanguage.nativeLabel,
              onTap: _changeLanguage,
            ),
            const SizedBox(height: 22),
            _HelpSupportFooter(
              onOpenFullSupport: () => _open(const SupportScreen()),
            ),
            if (signedIn) ...[
              const SizedBox(height: 16),
              PressableScale(
                onTap: _confirmSignOut,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFCDD2)),
                  ),
                  child: Text(
                    s.signOut,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      size: 14,
                      color: const Color(0xFFC62828),
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              '${AppBrand.name} · ${AppBrand.market}',
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 11, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.signedIn,
    required this.name,
    required this.totalOrders,
    required this.totalOrdersLabel,
    required this.signInHint,
    this.maskedMobile,
  });

  final bool signedIn;
  final String name;
  final String? maskedMobile;
  final int totalOrders;
  final String totalOrdersLabel;
  final String signInHint;

  @override
  Widget build(BuildContext context) {
    final welcomeName = name.trim().isEmpty ? context.s.guest : name.trim();
    final s = context.s;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF041E42),
            AppColors.primaryPurple,
            Color(0xFF0A4A9C),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.2),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: signedIn
                    ? Center(
                        child: Text(
                          welcomeName[0].toUpperCase(),
                          style: AppTheme.headingSerif(
                            size: 26,
                            color: AppColors.white,
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(10),
                        child: Image.asset(
                          AppBrand.logoAsset,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.welcomeName(welcomeName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.headingSerif(
                        size: 22,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      signedIn ? (maskedMobile ?? '—') : signInHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.white.withValues(alpha: 0.82),
                        weight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 20,
                  color: AppColors.white.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 10),
                Text(
                  totalOrdersLabel,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.white.withValues(alpha: 0.88),
                    weight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '$totalOrders',
                  style: AppTheme.body(
                    size: 18,
                    color: AppColors.white,
                    weight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpSupportFooter extends StatelessWidget {
  const _HelpSupportFooter({required this.onOpenFullSupport});

  final VoidCallback onOpenFullSupport;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF041E42),
            AppColors.primaryPurple,
            Color(0xFF0A4A9C),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.helpSupport,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.white,
                      ),
                    ),
                    Text(
                      s.callOrWhatsAppEither,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final phone in AppConfig.supportPhones) ...[
            _FooterPhoneRow(phone: phone),
            const SizedBox(height: 8),
          ],
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenFullSupport,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.faqsAndMessage,
                      style: AppTheme.body(
                        size: 12.5,
                        color: AppColors.white,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppColors.white.withValues(alpha: 0.9),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterPhoneRow extends StatelessWidget {
  const _FooterPhoneRow({required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              SupportContact.display(phone),
              style: AppTheme.body(
                size: 14,
                color: AppColors.white,
                weight: FontWeight.w800,
              ),
            ),
          ),
          _FooterAction(
            icon: Icons.call_rounded,
            label: context.s.call,
            onTap: () => SupportContact.call(context, phone),
          ),
          const SizedBox(width: 6),
          _FooterAction(
            icon: Icons.chat_rounded,
            label: context.s.whatsappShort,
            onTap: () => SupportContact.whatsapp(context, phone),
          ),
        ],
      ),
    );
  }
}

class _FooterAction extends StatelessWidget {
  const _FooterAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 15, color: AppColors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTheme.body(
                  size: 11,
                  color: AppColors.white,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: AppSurfaces.card(
          borderRadius: BorderRadius.circular(AppSurfaces.radiusMd),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.lavender,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.primaryPurple, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      size: 14,
                      color: AppColors.textDark,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(size: 12, height: 1.3),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.primaryPurple.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}
