import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/api_config.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../../core/network/api_client.dart';
import '../profile/models/partner_profile.dart';
import '../profile/widgets/profile_sub_screen.dart';
import '../shell/delivery_shell_screen.dart';
import 'delivery_auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _auth = DeliveryAuthService.instance;
  bool _submitting = false;
  bool _checkingBackend = true;
  bool _backendReady = false;
  String? _backendError;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String _selectedCity = 'Lucknow';
  final _aadhaarController = TextEditingController();
  final _panController = TextEditingController();

  final _typeController = TextEditingController(text: 'Bike');
  final _numberController = TextEditingController();
  final _modelController = TextEditingController();
  final _colorController = TextEditingController();
  final _licenceController = TextEditingController();

  final _holderController = TextEditingController();
  final _bankController = TextEditingController();
  final _accountController = TextEditingController();
  final _ifscController = TextEditingController();
  final _upiController = TextEditingController();
  final _modeController = TextEditingController(text: 'Daily settlement');
  final _picker = ImagePicker();
  File? _upiQrImage;

  static const _cityOptions = ['Lucknow'];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _checkBackend();
  }

  Future<void> _checkBackend() async {
    setState(() {
      _checkingBackend = true;
      _backendError = null;
    });
    ApiConfig.reset();
    try {
      final url = await ApiConfig.resolve(force: true);
      if (!mounted) return;
      setState(() {
        _checkingBackend = false;
        _backendReady = true;
        _backendError = null;
      });
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Register] Backend ready at $url');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingBackend = false;
        _backendReady = false;
        _backendError = error is StateError
            ? error.message
            : 'Cannot reach Delivery Backend on port 2200.';
      });
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _aadhaarController.dispose();
    _panController.dispose();
    _typeController.dispose();
    _numberController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _licenceController.dispose();
    _holderController.dispose();
    _bankController.dispose();
    _accountController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    _modeController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickUpiQr({required ImageSource source}) async {
    try {
      final shot = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (shot == null || !mounted) return;
      setState(() => _upiQrImage = File(shot.path));
    } catch (_) {
      if (!mounted) return;
      _showError(context.s.cameraPermissionError);
    }
  }

  Future<void> _chooseUpiQrSource() async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.s.addUpiQr,
                  style: AppTheme.headingSerif(
                    size: 20,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.s.addUpiQrHint,
                  style: AppTheme.body(size: 13, color: AppColors.textGray),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(context.s.takePhoto),
                  onTap: () {
                    Navigator.pop(context);
                    _pickUpiQr(source: ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(context.s.chooseFromGallery),
                  onTap: () {
                    Navigator.pop(context);
                    _pickUpiQr(source: ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;

    if (!_backendReady) {
      _showError(
        _backendError ??
            'Delivery Backend is not reachable. Start it on port 2200 and keep phone on same Wi‑Fi.',
      );
      await _checkBackend();
      return;
    }

    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final city = _selectedCity.trim();
    final vehicleNumber = _numberController.text.trim();
    final holder = _holderController.text.trim();
    final bank = _bankController.text.trim();
    final account = _accountController.text.trim();
    final ifsc = _ifscController.text.trim().toUpperCase();
    final upiId = _upiController.text.trim();

    if (name.isEmpty ||
        phone.length != 10 ||
        email.isEmpty ||
        city.isEmpty ||
        vehicleNumber.isEmpty ||
        holder.isEmpty ||
        bank.isEmpty ||
        account.isEmpty ||
        ifsc.isEmpty ||
        upiId.isEmpty ||
        _upiQrImage == null) {
      _showError(
        context.s.fillAllRequired,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final password = await _auth.register(
        personal: PersonalDetails(
          fullName: name,
          phone: phone,
          email: email,
          city: city,
          aadhaar: _aadhaarController.text.trim(),
          pan: _panController.text.trim().toUpperCase(),
        ),
        vehicle: VehicleDetails(
          type: _typeController.text.trim().isEmpty
              ? 'Bike'
              : _typeController.text.trim(),
          number: vehicleNumber.toUpperCase(),
          model: _modelController.text.trim(),
          color: _colorController.text.trim(),
          licence: _licenceController.text.trim().toUpperCase(),
        ),
        bank: BankDetails(
          accountHolder: holder,
          bankName: bank,
          accountNumber: account,
          ifsc: ifsc,
          upiId: upiId,
          payoutMode: 'Daily settlement',
        ),
        upiQrImagePath: _upiQrImage!.path,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final ds = dialogContext.s;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(
              ds.accountCreated,
              style: AppTheme.headingSerif(
                size: 22,
                color: AppColors.primaryPurple,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ds.accountCreatedBody,
                  style: AppTheme.body(size: 13, color: AppColors.textGray),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryPurple.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ds.phoneLabel,
                        style: AppTheme.body(size: 11, color: AppColors.textGray),
                      ),
                      Text(
                        phone,
                        style: AppTheme.body(
                          size: 15,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ds.password,
                        style: AppTheme.body(size: 11, color: AppColors.textGray),
                      ),
                      SelectableText(
                        password,
                        style: AppTheme.body(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              PremiumButton(
                label: ds.continueLabel,
                size: PremiumButtonSize.compact,
                showArrow: false,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const DeliveryShellScreen(),
                    ),
                    (_) => false,
                  );
                },
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Bad state: ', '');
      _showError(message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.shellBg,
      body: SafeArea(
        child: Column(
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderGray, width: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const PremiumBackButton(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.s.registerTitle,
                        style: AppTheme.headingSerif(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: ProfileNoteCard(
                      text: context.s.registerSubtitle,
                    ),
                  ),
                  if (_checkingBackend) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.infoBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.neonPurple.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Checking server connection...',
                              style: AppTheme.body(
                                size: 12,
                                color: AppColors.textGray,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (!_backendReady) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE8A8A8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Server not connected',
                            style: AppTheme.body(
                              size: 13,
                              color: const Color(0xFF9A2B2B),
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _backendError ??
                                'Start Delivery Backend on port 2200. Phone and PC must be on the same Wi‑Fi.',
                            style: AppTheme.body(
                              size: 12,
                              color: const Color(0xFFB33A3A),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          PremiumButton(
                            label: context.s.retryConnection,
                            size: PremiumButtonSize.compact,
                            showArrow: false,
                            onPressed: _checkBackend,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: ProfileFieldCard(
                      title: context.s.personalDetails,
                      fields: [
                        ProfileTextField(
                          label: context.s.fullName,
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.phoneStar,
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        ProfileTextField(
                          label: context.s.email,
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textCapitalization: TextCapitalization.none,
                        ),
                        ProfileDropdownField(
                          label: context.s.city,
                          value: _selectedCity,
                          items: _cityOptions,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedCity = value);
                          },
                        ),
                        ProfileTextField(
                          label: context.s.aadhaar,
                          controller: _aadhaarController,
                        ),
                        ProfileTextField(
                          label: context.s.pan,
                          controller: _panController,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: ProfileFieldCard(
                      title: context.s.vehicleDetails,
                      fields: [
                        ProfileTextField(
                          label: context.s.typeField,
                          controller: _typeController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.numberStar,
                          controller: _numberController,
                          textCapitalization: TextCapitalization.characters,
                        ),
                        ProfileTextField(
                          label: context.s.modelLabel,
                          controller: _modelController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.colorLabel,
                          controller: _colorController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.licenceLabel,
                          controller: _licenceController,
                          textCapitalization: TextCapitalization.characters,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: ProfileFieldCard(
                      title: context.s.bankAndUpi,
                      fields: [
                        ProfileTextField(
                          label: context.s.accountHolder,
                          controller: _holderController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.bank,
                          controller: _bankController,
                          textCapitalization: TextCapitalization.words,
                        ),
                        ProfileTextField(
                          label: context.s.accountNo,
                          controller: _accountController,
                          keyboardType: TextInputType.number,
                        ),
                        ProfileTextField(
                          label: context.s.ifsc,
                          controller: _ifscController,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 11,
                        ),
                        ProfileTextField(
                          label: context.s.upiIdRequired,
                          controller: _upiController,
                          textCapitalization: TextCapitalization.none,
                        ),
                        ProfileTextField(
                          label: context.s.payoutMode,
                          controller: _modeController,
                          enabled: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 5,
                    child: _UpiQrPickerCard(
                      image: _upiQrImage,
                      onAdd: _chooseUpiQrSource,
                      onClear: () => setState(() => _upiQrImage = null),
                    ),
                  ),
                  const SizedBox(height: 20),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 6,
                    child: PremiumButton(
                      label: _submitting
                          ? context.s.creatingAccount
                          : context.s.submitRegistration,
                      expanded: true,
                      showArrow: !_submitting,
                      onPressed: _submitting ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpiQrPickerCard extends StatelessWidget {
  const _UpiQrPickerCard({
    required this.image,
    required this.onAdd,
    required this.onClear,
  });

  final File? image;
  final VoidCallback onAdd;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.upiQrRequired,
            style: AppTheme.body(
              size: 14,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.upiQrHint,
            style: AppTheme.body(size: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 14),
          if (image != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.file(image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    label: s.replace,
                    outlined: true,
                    showArrow: false,
                    onPressed: onAdd,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumButton(
                    label: s.remove,
                    outlined: true,
                    showArrow: false,
                    onPressed: onClear,
                  ),
                ),
              ],
            ),
          ] else
            PremiumButton(
              label: s.scanUploadQr,
              expanded: true,
              showArrow: false,
              outlined: true,
              onPressed: onAdd,
            ),
        ],
      ),
    );
  }
}
