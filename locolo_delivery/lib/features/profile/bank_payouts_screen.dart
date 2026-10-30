import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import 'models/partner_profile.dart';
import 'partner_profile_store.dart';
import 'widgets/profile_sub_screen.dart';
import '../auth/delivery_auth_service.dart';

class BankPayoutsScreen extends StatefulWidget {
  const BankPayoutsScreen({super.key});

  @override
  State<BankPayoutsScreen> createState() => _BankPayoutsScreenState();
}

class _BankPayoutsScreenState extends State<BankPayoutsScreen> {
  final _store = PartnerProfileStore.instance;

  late final TextEditingController _holderController;
  late final TextEditingController _bankController;
  late final TextEditingController _accountController;
  late final TextEditingController _ifscController;
  late final TextEditingController _upiController;
  late final TextEditingController _modeController;

  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = _store.bank;
    _holderController = TextEditingController(text: data.accountHolder);
    _bankController = TextEditingController(text: data.bankName);
    _accountController = TextEditingController(text: data.accountNumber);
    _ifscController = TextEditingController(text: data.ifsc);
    _upiController = TextEditingController(text: data.upiId);
    _modeController = TextEditingController(text: data.payoutMode);
  }

  @override
  void dispose() {
    _holderController.dispose();
    _bankController.dispose();
    _accountController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    _modeController.dispose();
    super.dispose();
  }

  void _startEdit() => setState(() => _editing = true);

  void _cancelEdit() {
    final data = _store.bank;
    setState(() {
      _editing = false;
      _holderController.text = data.accountHolder;
      _bankController.text = data.bankName;
      _accountController.text = data.accountNumber;
      _ifscController.text = data.ifsc;
      _upiController.text = data.upiId;
      _modeController.text = data.payoutMode;
    });
  }

  Future<void> _save() async {
    final s = context.s;
    final holder = _holderController.text.trim();
    final bank = _bankController.text.trim();
    final account = _accountController.text.trim();
    final ifsc = _ifscController.text.trim().toUpperCase();
    final upi = _upiController.text.trim();

    if (holder.isEmpty || bank.isEmpty || account.isEmpty || ifsc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.fillBankRequired),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await _store.saveBank(
      BankDetails(
        accountHolder: holder,
        bankName: bank,
        accountNumber: account,
        ifsc: ifsc,
        upiId: upi,
        payoutMode: _modeController.text.trim().isEmpty
            ? 'Daily settlement'
            : _modeController.text.trim(),
      ),
    );
    await DeliveryAuthService.instance.syncCurrentProfile(bank: _store.bank);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.bankSaved),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ProfileSubScreenScaffold(
      title: s.bankPayouts,
      actions: [
        if (!_editing)
          TextButton(
            onPressed: _startEdit,
            child: Text(
              s.edit,
              style: AppTheme.body(
                size: 14,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
          )
        else
          TextButton(
            onPressed: _saving ? null : _cancelEdit,
            child: Text(
              s.cancel,
              style: AppTheme.body(size: 14, color: AppColors.textGray),
            ),
          ),
      ],
      bottom: _editing
          ? PremiumButton(
              label: _saving ? s.saving : s.save,
              expanded: true,
              showArrow: false,
              onPressed: _saving ? null : _save,
            )
          : null,
      children: [
        ProfileNoteCard(
          text: _editing
              ? 'Payouts go to this account. Double-check IFSC and account number before saving.'
              : 'Payouts for completed deliveries are sent to this account.',
        ),
        ProfileFieldCard(
          title: s.bankAccount,
          fields: [
            ProfileTextField(
              label: s.accountHolderLabel,
              controller: _holderController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
            ProfileTextField(
              label: s.bankLabel,
              controller: _bankController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
            ProfileTextField(
              label: s.accountNoLabel,
              controller: _accountController,
              enabled: _editing,
              keyboardType: TextInputType.number,
            ),
            ProfileTextField(
              label: s.ifscLabel,
              controller: _ifscController,
              enabled: _editing,
              textCapitalization: TextCapitalization.characters,
              maxLength: 11,
            ),
            ProfileTextField(
              label: s.upiIdLabel,
              controller: _upiController,
              enabled: _editing,
              textCapitalization: TextCapitalization.none,
            ),
          ],
        ),
        ProfileFieldCard(
          title: s.payoutSettings,
          fields: [
            ProfileTextField(
              label: s.payoutMode,
              controller: _modeController,
              enabled: _editing,
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
      ],
    );
  }
}
