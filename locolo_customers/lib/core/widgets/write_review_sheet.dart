import 'package:flutter/material.dart';

import '../review/review_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'premium_button.dart';

class WriteReviewSheet extends StatefulWidget {
  const WriteReviewSheet({
    super.key,
    required this.productId,
    required this.productName,
    required this.orderId,
  });

  final String productId;
  final String productName;
  final String orderId;

  static Future<bool?> show(
    BuildContext context, {
    required String productId,
    required String productName,
    required String orderId,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewSheet(
        productId: productId,
        productName: productName,
        orderId: orderId,
      ),
    );
  }

  @override
  State<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<WriteReviewSheet> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ReviewService.instance.submitReview(
        productId: widget.productId,
        orderId: widget.orderId,
        rating: _rating,
        comment: _commentController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = err.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottomInset),
      duration: const Duration(milliseconds: 150),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Rate & Review Product',
                style: AppTheme.headingSerif(
                  size: 22,
                  color: AppColors.primaryPurple,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.productName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Your Rating',
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 1; i <= 5; i++)
                          GestureDetector(
                            onTap: () => setState(() => _rating = i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                i <= _rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 38,
                                color: i <= _rating
                                    ? AppColors.yellow
                                    : AppColors.borderGray,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _rating == 5
                          ? 'Excellent ★★★★★'
                          : _rating == 4
                              ? 'Good ★★★★☆'
                              : _rating == 3
                                  ? 'Average ★★★☆☆'
                                  : _rating == 2
                                      ? 'Poor ★★☆☆☆'
                                      : 'Terrible ★☆☆☆☆',
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Write your review (Optional)',
                style: AppTheme.body(
                  size: 13,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _commentController,
                maxLines: 3,
                maxLength: 300,
                style: AppTheme.body(size: 14, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText:
                      'Share details about fabric quality, fitting, delivery, or experience...',
                  hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primaryPurple),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: AppTheme.body(
                    size: 12.5,
                    color: const Color(0xFFC62828),
                    weight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              PremiumButton(
                label: 'Submit Review',
                expanded: true,
                showArrow: false,
                isLoading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
