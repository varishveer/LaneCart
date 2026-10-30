import 'package:flutter/material.dart';

import '../../../core/browse/browse_store.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/product_filter_sheet.dart';

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({
    super.key,
    this.hint,
    this.onFilterTap,
  });

  final String? hint;
  final VoidCallback? onFilterTap;

  @override
  State<HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends State<HomeSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  final _store = BrowseStore.instance;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _store.query);
    _focusNode = FocusNode();
    _store.addListener(_syncFromStore);
  }

  void _syncFromStore() {
    if (_controller.text == _store.query) return;
    _controller.value = TextEditingValue(
      text: _store.query,
      selection: TextSelection.collapsed(offset: _store.query.length),
    );
  }

  @override
  void dispose() {
    _store.removeListener(_syncFromStore);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    if (widget.onFilterTap != null) {
      widget.onFilterTap!();
      return;
    }
    await showProductFilterSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final filtersActive = _store.filters.isActive;

        return Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: AppSurfaces.card(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 22,
                      color: AppColors.primaryPurple.withValues(alpha: 0.65),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: _store.setQuery,
                        style: AppTheme.body(
                          size: 13.5,
                          color: AppColors.textDark,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              widget.hint ?? context.s.searchLaneCartProducts,
                          hintStyle: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (_store.query.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () {
                          _controller.clear();
                          _store.clearSearch();
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textGray.withValues(alpha: 0.8),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppSurfaces.softLiftRoundTinted(
                  AppColors.primaryPurple,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _openFilters,
                  borderRadius: BorderRadius.circular(16),
                  child: Ink(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryPurple,
                          Color(0xFF0A4A9C),
                        ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          color: AppColors.white,
                          size: 22,
                        ),
                        if (filtersActive)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.neonPurple,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.white,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
