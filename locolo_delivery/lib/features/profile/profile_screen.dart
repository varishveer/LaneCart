import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/shared_cards.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'about_screen.dart';
import 'app_language_screen.dart';
import 'bank_payouts_screen.dart';
import 'change_password_screen.dart';
import 'help_support_screen.dart';
import 'partner_profile_store.dart';
import 'personal_details_screen.dart';
import 'vehicle_details_screen.dart';
import 'coupons_screen.dart';
import '../auth/delivery_auth_service.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _store = PartnerProfileStore.instance;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();
    _store.addListener(_onStoreChanged);
    if (!_store.loaded) {
      _store.load();
    }
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _entranceController.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  String _displayPhone(String digits) {
    final d = digits.replaceAll(RegExp(r'\D'), '');
    if (d.length == 10) {
      return '+91 ${d.substring(0, 5)} ${d.substring(5)}';
    }
    return digits;
  }

  Future<void> _confirmLogout() async {
    final s = context.s;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            s.logOutConfirm,
            style: AppTheme.headingSerif(
              size: 20,
              color: AppColors.primaryPurple,
            ),
          ),
          content: Text(
            s.logOutBody,
            style: AppTheme.body(size: 13, color: AppColors.textGray),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                s.cancel,
                style: AppTheme.body(size: 14, color: AppColors.textGray),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                s.logOut,
                style: AppTheme.body(
                  size: 14,
                  color: const Color(0xFFC62828),
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    await DeliveryAuthService.instance.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final personal = _store.personal;
    final vehicle = _store.vehicle;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        StaggeredEntrance(
          controller: _entranceController,
          index: 0,
          child: ScreenHeaderCard(
            title: s.profile,
            icon: Icons.person_rounded,
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          controller: _entranceController,
          index: 1,
          child: _PartnerHeroCard(
            name: personal.fullName,
            phone: _displayPhone(personal.phone),
            vehicle: vehicle.summary,
          ),
        ),
        const SizedBox(height: 18),
        StaggeredEntrance(
          controller: _entranceController,
          index: 2,
          child: MenuSection(
            title: s.accountSection,
            items: [
              MenuItemData(
                icon: Icons.badge_outlined,
                label: s.personalDetailsMenu,
                subtitle: s.personalDetailsSub,
                onTap: () => _open(const PersonalDetailsScreen()),
              ),
              MenuItemData(
                icon: Icons.two_wheeler_outlined,
                label: s.vehicleDetailsMenu,
                subtitle: s.vehicleDetailsSub,
                onTap: () => _open(const VehicleDetailsScreen()),
              ),
              MenuItemData(
                icon: Icons.account_balance_outlined,
                label: s.bankPayouts,
                subtitle: s.bankPayoutsSub,
                onTap: () => _open(const BankPayoutsScreen()),
              ),
              MenuItemData(
                icon: Icons.lock_outline_rounded,
                label: s.changePasswordMenu,
                subtitle: s.changePasswordSub,
                onTap: () => _open(const ChangePasswordScreen()),
              ),
              MenuItemData(
                icon: Icons.local_offer_outlined,
                label: 'Coupons',
                subtitle: 'Redeem promo credit',
                onTap: () => _open(const CouponsScreen()),
              ),
              MenuItemData(
                icon: Icons.translate_rounded,
                label: s.appLanguage,
                subtitle: context.appLanguage.nativeLabel,
                onTap: () => _open(const AppLanguageScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          controller: _entranceController,
          index: 3,
          child: MenuSection(
            title: s.supportSection,
            items: [
              MenuItemData(
                icon: Icons.help_outline_rounded,
                label: s.helpSupport,
                subtitle: s.helpSupportSub,
                onTap: () => _open(const HelpSupportScreen()),
              ),
              MenuItemData(
                icon: Icons.info_outline_rounded,
                label: s.aboutBrand(AppBrand.name),
                subtitle: AppBrand.tagline,
                onTap: () => _open(const AboutScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          controller: _entranceController,
          index: 4,
          child: MenuSection(
            title: s.sessionSection,
            items: [
              MenuItemData(
                icon: Icons.logout_rounded,
                label: s.logOut,
                destructive: true,
                onTap: _confirmLogout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PartnerHeroCard extends StatelessWidget {
  const _PartnerHeroCard({
    required this.name,
    required this.phone,
    required this.vehicle,
  });

  final String name;
  final String phone;
  final String vehicle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryPurpleDark,
            AppColors.primaryPurple,
            AppColors.neonPurple,
          ],
          stops: [0, 0.5, 1],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -28,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -34,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.neonPurple.withValues(alpha: 0.22),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.yellow,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppTheme.headingSerif(
                          size: 22,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        phone,
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        vehicle,
                        style: AppTheme.body(
                          size: 12,
                          color: AppColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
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
