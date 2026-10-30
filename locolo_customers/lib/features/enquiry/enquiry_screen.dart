import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/auth/sign_in_required_dialog.dart';
import '../../core/brand/app_brand.dart';
import '../../core/enquiry/enquiry_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'enquiry_details_screen.dart';
import 'enquiry_success_screen.dart';
import 'widgets/enquiry_history_card.dart';
import 'widgets/enquiry_masthead.dart';
import 'widgets/enquiry_photo_picker.dart';

class EnquiryScreen extends StatefulWidget {
  const EnquiryScreen({super.key});

  @override
  State<EnquiryScreen> createState() => EnquiryScreenState();
}

class EnquiryScreenState extends State<EnquiryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _productNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _store = EnquiryStore.instance;
  final _profile = ProfileStore.instance;

  String? _photoPath;
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String _selectedMarket = AppBrand.market;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _store.addListener(_onStoreChanged);
    _profile.addListener(_onStoreChanged);
    if (!_store.isReady) {
      _store.init();
    }
  }

  void _onStoreChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _profile.removeListener(_onStoreChanged);
    _entranceController.dispose();
    _productNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _promptSignIn() async {
    final s = context.s;
    await ensureSignedIn(
      context,
      message: s.signInToEnquireMessage,
    );
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _photoPath != null &&
      _descriptionController.text.trim().length >= 10;

  int get _detailsChars => _descriptionController.text.trim().length;

  Future<void> _pickPhoto(ImageSource source) async {
    final s = context.s;
    setState(() => _isPickingPhoto = true);
    try {
      final path = await pickEnquiryPhoto(_imagePicker, source);
      if (!mounted) return;
      if (path == null) return;
      setState(() => _photoPath = path);
    } on EnquiryPhotoPickException catch (error) {
      if (!mounted) return;
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      _showSnack(
        source == ImageSource.camera
            ? s.couldNotOpenCameraTryGallery
            : s.couldNotOpenGalleryTryCamera,
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _submitEnquiry() async {
    if (_isSubmitting) return;
    final s = context.s;
    if (_photoPath == null) {
      _showSnack(s.addPhotoToContinue);
      return;
    }
    if (_detailsChars < 10) {
      _showSnack(s.addMoreDetailAtLeast10);
      return;
    }
    if (!_profile.isSignedIn) {
      await _promptSignIn();
      return;
    }
    if (!PhoneValidation.isValidIndianMobile(_profile.mobile)) {
      _showSnack(s.saveValidMobileBeforeOrder);
      return;
    }

    final localPhoto = _photoPath;
    if (localPhoto == null || localPhoto.trim().isEmpty) {
      _showSnack(s.addPhotoToContinue);
      return;
    }

    setState(() => _isSubmitting = true);

    final productName = _productNameController.text.trim().isEmpty
        ? s.productEnquiryDefaultName
        : _productNameController.text.trim();
    final description = _descriptionController.text.trim();

    try {
      final photoUrl = await _store.uploadPhoto(localPhoto);
      final newEnquiry = await _store.submit(
        productName: productName,
        description: description,
        market: _selectedMarket,
        photoUrl: photoUrl,
      );
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _photoPath = null;
        _productNameController.clear();
        _descriptionController.clear();
      });

      await EnquirySuccessScreen.open(context, newEnquiry);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final message = error.toString().replaceFirst('Exception: ', '');
      _showSnack(
        message.isNotEmpty
            ? message
            : s.couldNotSubmitEnquiryCheckConnection,
      );
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final enquiries = _store.items;
    final signedIn = _profile.isSignedIn;
    final connectionError =
        !_store.usingLiveData && (_store.lastError ?? '').isNotEmpty;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: () async {
          await _store.refreshFromBackend();
          if (!mounted) return;
          final error = _store.lastError;
          if (error != null && error.isNotEmpty && !_store.usingLiveData) {
            _showSnack(error);
          }
        },
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (connectionError)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _ConnectionErrorBanner(message: _store.lastError!),
                ),
              ),
            SliverToBoxAdapter(
              child: StaggeredEntrance(
                controller: _entranceController,
                index: 0,
                child: EnquiryMasthead(
                  location: _selectedMarket,
                  markets: AppBrand.markets,
                  onMarketSelected: (market) {
                    if (!signedIn || market == _selectedMarket) return;
                    setState(() => _selectedMarket = market);
                    _showSnack(s.searchingInMarket(market));
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: _EnquiryStepsGuide(market: _selectedMarket),
                    ),
                    if (!signedIn) ...[
                      const SizedBox(height: 22),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 2,
                        child: _GuestSignInCard(onSignIn: _promptSignIn),
                      ),
                      const SizedBox(height: 28),
                    ] else ...[
                      const SizedBox(height: 22),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 2,
                        child: Text(
                          s.newRequestTitle,
                          style: AppTheme.headingSerif(
                            size: 22,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 3,
                        child: Text(
                          s.photoDetailsNextDayMatch,
                          style: AppTheme.body(size: 12.5),
                        ),
                      ),
                      const SizedBox(height: 16),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 4,
                        child: _FormStepLabel(
                          step: 1,
                          title: s.uploadProductPhotoTitle,
                          hint: s.uploadPhotoRequiredHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 4,
                        child: EnquiryPhotoPicker(
                          photoPath: _photoPath,
                          isPicking: _isPickingPhoto,
                          onPickFromGallery: () =>
                              _pickPhoto(ImageSource.gallery),
                          onPickFromCamera: () =>
                              _pickPhoto(ImageSource.camera),
                          onRemove: () => setState(() => _photoPath = null),
                        ),
                      ),
                      const SizedBox(height: 18),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 5,
                        child: _FormStepLabel(
                          step: 2,
                          title: s.fillProductDetailsTitle,
                          hint: s.useTwoBoxesHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 5,
                        child: _EnquiryTextField(
                          controller: _productNameController,
                          label: s.productNameLabel,
                          hint: s.productNameHintExample,
                          helper: s.productNameHelperOptional,
                          maxLines: 1,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 14),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 6,
                        child: _EnquiryTextField(
                          controller: _descriptionController,
                          label: s.describeWhatYouNeed,
                          hint: s.describeWhatYouNeedHint,
                          helper: _detailsChars < 10
                              ? s.requiredMinCharsCount(_detailsChars)
                              : s.requiredDescribeWhatYouNeed,
                          helperColor: _detailsChars < 10
                              ? AppColors.textGray
                              : AppColors.mint,
                          maxLines: 4,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 14),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 7,
                        child: _MarketBanner(market: _selectedMarket),
                      ),
                      const SizedBox(height: 18),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 8,
                        child: _FormStepLabel(
                          step: 3,
                          title: s.submitEnquiry,
                          hint: s.submitEnquiryStepHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 8,
                        child: PremiumButton(
                          label: s.submitEnquiry,
                          expanded: true,
                          icon: Icons.send_rounded,
                          showArrow: false,
                          isLoading: _isSubmitting,
                          onPressed: _isSubmitting ? null : _submitEnquiry,
                        ),
                      ),
                      if (!_canSubmit && !_isSubmitting) ...[
                        const SizedBox(height: 10),
                        StaggeredEntrance(
                          controller: _entranceController,
                          index: 9,
                          child: Text(
                            _photoPath == null
                                ? s.addPhotoToContinueShort
                                : s.addMoreDetail10Plus,
                            style: AppTheme.body(size: 11.5, height: 1.35),
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 10,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.yourRequestsTitle,
                                    style: AppTheme.headingSerif(
                                      size: 22,
                                      color: AppColors.primaryPurple,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    enquiries.isEmpty
                                        ? s.submittedEnquiriesAppearHere
                                        : s.enquiryCountLabel(enquiries.length),
                                    style: AppTheme.body(size: 12.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),
            if (signedIn)
              if (enquiries.isEmpty)
                const ContiguousEmptyHistory()
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    24 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  sliver: SliverList.separated(
                    itemCount: enquiries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = enquiries[index];
                      return StaggeredEntrance(
                        controller: _entranceController,
                        index: 11 + index,
                        child: EnquiryHistoryCard(
                          item: item,
                          onTap: () => EnquiryDetailsScreen.open(context, item),
                        ),
                      );
                    },
                  ),
                )
            else
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }
}

class ContiguousEmptyHistory extends StatelessWidget {
  const ContiguousEmptyHistory({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ContiguousEmptySliver(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.lavender.withValues(alpha: 0.5),
              AppColors.white.withValues(alpha: 0.95),
            ],
          ),
          border: Border.all(
            color: AppColors.primaryPurple.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.travel_explore_rounded,
              size: 36,
              color: AppColors.primaryPurple.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              s.noEnquiriesYet,
              style: AppTheme.body(
                size: 14,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.submitPhotoRequestAboveHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 12.5, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class ContiguousEmptySliver extends StatelessWidget {
  const ContiguousEmptySliver({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          28 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    );
  }
}

class _ConnectionErrorBanner extends StatelessWidget {
  const _ConnectionErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: Color(0xFFE53935),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message.contains('Backend') || message.contains('server')
                  ? message
                  : s.backendUnreachableHint(message),
              style: AppTheme.body(
                size: 12.5,
                color: AppColors.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnquiryStepsGuide extends StatelessWidget {
  const _EnquiryStepsGuide({required this.market});

  final String market;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final marketShort = market.split(',').first.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.howEnquiryWorksTitle,
          style: AppTheme.headingSerif(
            size: 20,
            color: AppColors.primaryPurple,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.followTheseStepsHint,
          style: AppTheme.body(size: 12.5, color: AppColors.textGray),
        ),
        const SizedBox(height: 14),
        _GuideStepCard(
          step: 1,
          icon: Icons.add_a_photo_outlined,
          title: s.uploadProductPhotoTitle,
          body: s.uploadPhotoGuideBody,
        ),
        const SizedBox(height: 10),
        _GuideStepCard(
          step: 2,
          icon: Icons.edit_note_outlined,
          title: s.fillInDetailsTitle,
          body: s.fillInDetailsBody,
          richBody: true,
        ),
        const SizedBox(height: 10),
        _GuideStepCard(
          step: 3,
          icon: Icons.send_rounded,
          title: s.submitYourRequestTitle,
          body: s.submitYourRequestBody(marketShort),
          richBody: true,
        ),
        const SizedBox(height: 10),
        _GuideStepCard(
          step: 4,
          icon: Icons.manage_search_rounded,
          title: s.weSearchMarketTitle,
          body: s.weSearchMarketBody(marketShort),
          richBody: true,
        ),
        const SizedBox(height: 10),
        _GuideStepCard(
          step: 5,
          icon: Icons.local_shipping_outlined,
          title: s.ifFoundOrderDeliveryTitle,
          body: s.ifFoundOrderDeliveryBody,
          richBody: true,
          highlighted: true,
        ),
      ],
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({
    required this.step,
    required this.icon,
    required this.title,
    required this.body,
    this.richBody = false,
    this.highlighted = false,
  });

  final int step;
  final IconData icon;
  final String title;
  final String body;
  final bool richBody;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.lavender.withValues(alpha: 0.45)
            : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlighted
              ? AppColors.primaryPurple.withValues(alpha: 0.18)
              : const Color(0xFFE2EBF3),
        ),
        boxShadow: highlighted ? null : AppSurfaces.softLift,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '$step',
              style: AppTheme.body(
                size: 15,
                color: AppColors.primaryPurple,
                weight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: AppColors.primaryPurple),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.body(
                          size: 13.5,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (richBody)
                  _RichGuideText(text: body)
                else
                  Text(
                    body,
                    style: AppTheme.body(
                      size: 12,
                      color: AppColors.textGray,
                      height: 1.45,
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

class _RichGuideText extends StatelessWidget {
  const _RichGuideText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('**');
    if (parts.length == 1) {
      return Text(
        text,
        style: AppTheme.body(size: 12, color: AppColors.textGray, height: 1.45),
      );
    }

    return RichText(
      text: TextSpan(
        style: AppTheme.body(size: 12, color: AppColors.textGray, height: 1.45),
        children: [
          for (var i = 0; i < parts.length; i++)
            TextSpan(
              text: parts[i],
              style: i.isOdd
                  ? AppTheme.body(
                      size: 12,
                      color: AppColors.textDark,
                      weight: FontWeight.w700,
                      height: 1.45,
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _FormStepLabel extends StatelessWidget {
  const _FormStepLabel({
    required this.step,
    required this.title,
    required this.hint,
  });

  final int step;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primaryPurple,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            '$step',
            style: AppTheme.body(
              size: 13,
              color: AppColors.white,
              weight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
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
              const SizedBox(height: 2),
              Text(
                hint,
                style: AppTheme.body(
                  size: 11.5,
                  color: AppColors.textGray,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EnquiryTextField extends StatelessWidget {
  const _EnquiryTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLines,
    required this.onChanged,
    this.helper,
    this.helperColor,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String? helper;
  final Color? helperColor;
  final int maxLines;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            if (helper != null)
              Text(
                helper!,
                style: AppTheme.body(
                  size: 11,
                  color: helperColor ?? AppColors.textGray,
                  weight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLines: maxLines,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          style: AppTheme.body(size: 13.5, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: AppColors.primaryPurple,
                width: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GuestSignInCard extends StatelessWidget {
  const _GuestSignInCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
        boxShadow: AppSurfaces.softLift,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.signInToEnquireTitle,
            style: AppTheme.body(
              size: 15,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.signInToEnquireBody,
            style: AppTheme.body(
              size: 12.5,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          PremiumButton(
            label: s.signInToContinue,
            expanded: true,
            showArrow: false,
            icon: Icons.login_rounded,
            onPressed: onSignIn,
          ),
        ],
      ),
    );
  }
}

class _MarketBanner extends StatelessWidget {
  const _MarketBanner({required this.market});

  final String market;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFE8F4FF),
            Color(0xFFE8F8FF),
          ],
        ),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              size: 18,
              color: AppColors.neonPurple,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.searchingInLabel,
                  style: AppTheme.body(size: 11, color: AppColors.textGray),
                ),
                Text(
                  market,
                  style: AppTheme.body(
                    size: 13.5,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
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
