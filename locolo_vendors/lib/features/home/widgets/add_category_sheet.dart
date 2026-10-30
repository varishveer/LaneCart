import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';

/// Opens a tall bottom sheet (~2.7/3 of screen) to create a product category.
Future<String?> showAddCategorySheet(
  BuildContext context, {
  required List<String> existingCategories,
  int? maxCategories,
  required int currentCategoryCount,
  required String planLabel,
}) {
  return showPremiumSheet<String>(
    context: context,
    builder: (context) => AddCategorySheet(
      existingCategories: existingCategories,
      maxCategories: maxCategories,
      currentCategoryCount: currentCategoryCount,
      planLabel: planLabel,
    ),
  );
}

class AddCategorySheet extends StatefulWidget {
  const AddCategorySheet({
    super.key,
    required this.existingCategories,
    required this.maxCategories,
    required this.currentCategoryCount,
    required this.planLabel,
  });

  final List<String> existingCategories;
  final int? maxCategories;
  final int currentCategoryCount;
  final String planLabel;

  @override
  State<AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<AddCategorySheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final s = context.s;
    if (widget.maxCategories != null &&
        widget.currentCategoryCount >= widget.maxCategories!) {
      setState(
        () => _error = s.planCategoriesLimit(
          s.localizedPlanLabel(widget.planLabel),
          widget.maxCategories!,
        ),
      );
      return;
    }

    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.enterCategoryName);
      return;
    }
    if (name.length < 2) {
      setState(() => _error = s.categoryNameMinChars);
      return;
    }

    final exists = widget.existingCategories.any(
      (c) => c.toLowerCase() == name.toLowerCase(),
    );
    if (exists) {
      setState(() => _error = s.categoryAlreadyExists);
      return;
    }

    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final height = MediaQuery.sizeOf(context).height * (2.7 / 3);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: AppColors.offWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.addCategory,
                          style: AppTheme.headingSerif(
                            size: 24,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.createCategorySubtitle,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                          ),
                        ),
                        if (widget.maxCategories != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            s.categoriesUsed(
                              widget.currentCategoryCount,
                              widget.maxCategories!,
                            ),
                            style: AppTheme.body(
                              size: 11.5,
                              color: AppColors.primaryPurple,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  20 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryPurple.withValues(alpha: 0.06),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.lavender,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.category_rounded,
                                  color: AppColors.primaryPurple,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                s.categoryDetails,
                                style: AppTheme.body(
                                  size: 15,
                                  color: AppColors.primaryPurple,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            s.categoryName,
                            style: AppTheme.body(
                              size: 12,
                              color: AppColors.textDark,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            scrollPadding: AppTheme.keyboardScrollPadding,
                            onChanged: (_) {
                              if (_error != null) setState(() => _error = null);
                            },
                            onSubmitted: (_) => _submit(),
                            style: AppTheme.body(
                              size: 15,
                              color: AppColors.textDark,
                            ),
                            decoration: InputDecoration(
                              hintText: s.categoryNameHint,
                              hintStyle: AppTheme.body(
                                size: 14,
                                color: AppColors.textGray.withValues(alpha: 0.55),
                              ),
                              filled: true,
                              fillColor: AppColors.offWhite,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.borderGray,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.borderGray,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryPurple,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: AppTheme.body(
                                size: 12,
                                color: const Color(0xFFC0392B),
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.existingCategories.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        s.existingCategories,
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.textDark,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.existingCategories
                            .where((c) => c != 'All Products')
                            .map(
                              (category) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.borderGray,
                                  ),
                                ),
                                child: Text(
                                  category,
                                  style: AppTheme.body(
                                    size: 12,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: PremiumButton(
                  label: s.createCategory,
                  expanded: true,
                  icon: Icons.add_rounded,
                  showArrow: false,
                  onPressed: _submit,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
