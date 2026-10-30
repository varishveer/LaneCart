import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/address_store.dart';
import '../../core/profile/profile_store.dart';
import '../../core/support/legal_links.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/premium_button.dart';
import '../shell/customer_shell_screen.dart';
import 'widgets/address_label_fields.dart';
import 'widgets/auth_text_field.dart';

enum _CreateStep { details, setPassword, address, existingPassword }

class CreateAccountResult {
  const CreateAccountResult._({
    this.mobileForLogin,
    this.alreadySignedIn = false,
  });

  final String? mobileForLogin;
  final bool alreadySignedIn;

  factory CreateAccountResult.registered(String mobile) =>
      CreateAccountResult._(mobileForLogin: mobile);

  factory CreateAccountResult.signedIn() =>
      const CreateAccountResult._(alreadySignedIn: true);
}

/// Create account: name + mobile + email → password → optional address.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({
    super.key,
    this.isInitialGate = false,
  });

  final bool isInitialGate;

  static Future<CreateAccountResult?> open(
    BuildContext context, {
    bool isInitialGate = false,
  }) {
    return Navigator.of(context).push<CreateAccountResult>(
      FadeSlidePageRoute(
        page: CreateAccountScreen(isInitialGate: isInitialGate),
      ),
    );
  }

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _savedAsController = TextEditingController();
  final _line1Controller = TextEditingController();
  final _line2Controller = TextEditingController();
  final _landmarkController = TextEditingController();
  final _cityController = TextEditingController(text: 'Lucknow');
  final _pincodeController = TextEditingController();
  String _placeType = AddressPlaceTypes.home;

  final _store = ProfileStore.instance;
  final _addresses = AddressStore.instance;
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  _CreateStep _step = _CreateStep.details;
  bool _loading = false;
  bool _obscure = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => LegalLinks.openTerms();
    _privacyTap = TapGestureRecognizer()..onTap = () => LegalLinks.openPrivacy();
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _savedAsController.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  bool get _addressFilledEnough =>
      _line1Controller.text.trim().isNotEmpty &&
      _pincodeController.text.trim().length == 6;

  Future<void> _continueFromDetails() async {
    if (_loading) return;
    final s = context.s;
    if (_nameController.text.trim().length < 2) {
      _toast(s.enterFullNameMin2, error: true);
      return;
    }
    final mobileError = PhoneValidation.validationError(_mobileController.text);
    if (mobileError != null) {
      _toast(mobileError, error: true);
      return;
    }
    final email = _emailController.text.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _toast(s.enterValidEmail, error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final exists = await _store.checkMobileExists(_mobileController.text);
      if (!mounted) return;
      _passwordController.clear();
      _confirmController.clear();
      setState(() {
        _step = exists ? _CreateStep.existingPassword : _CreateStep.setPassword;
      });
      if (exists) {
        _toast(
          s.mobileAlreadyRegisteredEnterPassword,
          error: false,
        );
      }
    } catch (error) {
      if (!mounted) return;
      _toast(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createAccountThenAddress() async {
    if (_loading) return;
    final s = context.s;
    if (_passwordController.text.length < 6) {
      _toast(s.passwordTooShort, error: true);
      return;
    }
    if (_passwordController.text != _confirmController.text) {
      _toast(
        s.confirmPasswordMustMatch(s.createPassword),
        error: true,
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await _store.register(
        mobile: _mobileController.text,
        email: _emailController.text,
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _step = _CreateStep.address);
    } catch (error) {
      if (!mounted) return;
      _toast(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _finishWithAddress({required bool remindLater}) async {
    if (_loading) return;
    final s = context.s;
    if (!remindLater && !_addressFilledEnough) {
      _toast(
        s.addressFillHint,
        error: true,
      );
      return;
    }
    setState(() => _loading = true);
    try {
      if (!remindLater) {
        if (!_addresses.isReady) {
          await _addresses.init();
        }
        await _addresses.upsert(
          CustomerAddress(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            label: _placeType,
            savedAs: _savedAsController.text,
            line1: _line1Controller.text,
            line2: _line2Controller.text,
            landmark: _landmarkController.text,
            city: _cityController.text,
            pincode: _pincodeController.text,
            isDefault: true,
          ),
        );
      }
      if (!mounted) return;
      final mobile =
          PhoneValidation.normalizeIndianMobile(_mobileController.text);
      _toast(
        remindLater
            ? s.accountCreatedAddAddressLater
            : s.accountCreatedPleaseSignIn,
        error: false,
      );
      Navigator.of(context).pop(CreateAccountResult.registered(mobile));
    } catch (error) {
      if (!mounted) return;
      _toast(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginExisting() async {
    if (_loading) return;
    final s = context.s;
    if (_passwordController.text.isEmpty) {
      _toast(s.enterYourPassword, error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await _store.login(
        mobile: _mobileController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (widget.isInitialGate) {
        Navigator.of(context).pushAndRemoveUntil(
          FadeSlidePageRoute<void>(page: const CustomerShellScreen()),
          (_) => false,
        );
      } else {
        Navigator.of(context).pop(CreateAccountResult.signedIn());
      }
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      _toast(
        message.isNotEmpty
            ? message
            : s.incorrectPasswordTryAgain,
        error: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String message, {required bool error}) {
    showAppWarning(context, message, error: error);
  }

  void _onBack() {
    switch (_step) {
      case _CreateStep.details:
        Navigator.of(context).pop();
        return;
      case _CreateStep.setPassword:
      case _CreateStep.existingPassword:
        setState(() {
          _step = _CreateStep.details;
          _passwordController.clear();
          _confirmController.clear();
        });
        return;
      case _CreateStep.address:
        // Account already created — skip address instead of going back.
        _finishWithAddress(remindLater: true);
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final title = switch (_step) {
      _CreateStep.details => s.createAccount,
      _CreateStep.setPassword => s.setPassword,
      _CreateStep.address => s.deliveryAddress,
      _CreateStep.existingPassword => s.accountFound,
    };

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _loading ? null : _onBack,
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    28 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  children: [
                    if (_step == _CreateStep.details) ..._buildDetails(),
                    if (_step == _CreateStep.setPassword) ..._buildSetPassword(),
                    if (_step == _CreateStep.address) ..._buildAddress(),
                    if (_step == _CreateStep.existingPassword)
                      ..._buildExistingPassword(),
                    const SizedBox(height: 18),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () {
                              if (_step == _CreateStep.address) {
                                _finishWithAddress(remindLater: true);
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                      child: Text(
                        s.alreadyHaveAccount,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${AppBrand.name} · ${AppBrand.market}',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(size: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDetails() {
    final s = context.s;
    return [
      Text(
        s.yourDetails,
        style: AppTheme.headingSerif(
          size: 26,
          color: AppColors.primaryPurple,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        s.willCheckMobileAccountHint,
        style: AppTheme.body(
          size: 13.5,
          color: AppColors.textGray,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 22),
      AuthTextField(
        controller: _nameController,
        label: s.fullName,
        hint: s.fullNameHintExample,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _mobileController,
        label: s.mobileNumber,
        hint: s.mobileHintDigits69,
        keyboardType: TextInputType.phone,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _emailController,
        label: s.emailOptional,
        hint: s.emailHintExample,
        keyboardType: TextInputType.emailAddress,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 24),
      Text.rich(
        TextSpan(
          style: AppTheme.body(
            size: 12,
            color: AppColors.textGray,
            height: 1.4,
          ),
          children: [
            TextSpan(text: '${s.byContinuingYouAgree} '),
            TextSpan(
              text: s.termsOfService,
              style: AppTheme.body(
                size: 12,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
              recognizer: _termsTap,
            ),
            const TextSpan(text: ' · '),
            TextSpan(
              text: s.privacyPolicy,
              style: AppTheme.body(
                size: 12,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
              recognizer: _privacyTap,
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      PremiumButton(
        label: s.continueLabel,
        expanded: true,
        showArrow: true,
        isLoading: _loading,
        onPressed: _loading ? null : _continueFromDetails,
      ),
    ];
  }

  List<Widget> _buildSetPassword() {
    final s = context.s;
    return [
      Text(
        s.createYourPassword,
        style: AppTheme.headingSerif(
          size: 26,
          color: AppColors.primaryPurple,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        s.hiNameSetPasswordHint(
          _nameController.text.trim().split(' ').first,
        ),
        style: AppTheme.body(
          size: 13.5,
          color: AppColors.textGray,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 22),
      AuthTextField(
        controller: _passwordController,
        label: s.createPassword,
        hint: s.atLeast6Chars,
        obscureText: _obscure,
        onChanged: (_) => setState(() {}),
        suffix: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AppColors.textGray,
            size: 20,
          ),
        ),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _confirmController,
        label: s.confirmPassword,
        hint: s.reenterPassword,
        obscureText: _obscureConfirm,
        onChanged: (_) => setState(() {}),
        suffix: IconButton(
          onPressed: () =>
              setState(() => _obscureConfirm = !_obscureConfirm),
          icon: Icon(
            _obscureConfirm
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: AppColors.textGray,
            size: 20,
          ),
        ),
      ),
      if (_confirmController.text.isNotEmpty &&
          _passwordController.text != _confirmController.text) ...[
        const SizedBox(height: 8),
        Text(
          s.confirmPasswordMustMatch(s.createPassword),
          style: AppTheme.body(
            size: 12,
            color: const Color(0xFFC62828),
          ),
        ),
      ],
      const SizedBox(height: 24),
      PremiumButton(
        label: s.continueLabel,
        expanded: true,
        showArrow: true,
        isLoading: _loading,
        onPressed: _loading ? null : _createAccountThenAddress,
      ),
    ];
  }

  List<Widget> _buildAddress() {
    final s = context.s;
    return [
      Text(
        s.addDeliveryAddress,
        style: AppTheme.headingSerif(
          size: 26,
          color: AppColors.primaryPurple,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        s.addressOptionalLaterHint,
        style: AppTheme.body(
          size: 13.5,
          color: AppColors.textGray,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 22),
      AddressLabelFields(
        placeType: _placeType,
        onPlaceTypeChanged: (value) => setState(() => _placeType = value),
        savedAsController: _savedAsController,
        onSavedAsChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _line1Controller,
        label: s.houseNoStreetHint,
        hint: s.flatStreetAddressHint,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _line2Controller,
        label: s.areaLocalityOptional,
        hint: s.localityHint,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      AuthTextField(
        controller: _landmarkController,
        label: s.landmarkOptional,
        hint: s.nearHint,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: AuthTextField(
              controller: _cityController,
              label: s.city,
              hint: 'Lucknow',
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.pincode,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _pincodeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: AppTheme.body(size: 13.5, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: '226001',
                    hintStyle:
                        AppTheme.body(size: 13, color: AppColors.textGray),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.primaryPurple,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      PremiumButton(
        label: s.saveAddressContinue,
        expanded: true,
        showArrow: false,
        icon: Icons.check_rounded,
        isLoading: _loading,
        onPressed: () => _finishWithAddress(remindLater: false),
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: _loading ? null : () => _finishWithAddress(remindLater: true),
        child: Text(
          s.remindMeLater,
          style: AppTheme.body(
            size: 14,
            color: AppColors.primaryPurple,
            weight: FontWeight.w700,
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildExistingPassword() {
    final s = context.s;
    return [
      Text(
        s.thisMobileIsRegistered,
        style: AppTheme.headingSerif(
          size: 24,
          color: AppColors.primaryPurple,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        s.enterPasswordToSignInWith(
          PhoneValidation.normalizeIndianMobile(_mobileController.text),
        ),
        style: AppTheme.body(
          size: 13.5,
          color: AppColors.textGray,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 22),
      AuthTextField(
        controller: _passwordController,
        label: s.password,
        hint: s.yourPassword,
        obscureText: _obscure,
        onChanged: (_) => setState(() {}),
        suffix: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AppColors.textGray,
            size: 20,
          ),
        ),
      ),
      const SizedBox(height: 24),
      PremiumButton(
        label: s.signIn,
        expanded: true,
        showArrow: false,
        icon: Icons.login_rounded,
        isLoading: _loading,
        onPressed: _loading ? null : _loginExisting,
      ),
    ];
  }
}
