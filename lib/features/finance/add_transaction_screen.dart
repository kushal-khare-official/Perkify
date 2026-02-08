import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/data/repositories/transaction_repository.dart';
import 'package:perkify/features/finance/widgets/category_picker_sheet.dart';
import 'package:perkify/providers/finance_providers.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _accountController = TextEditingController();

  TransactionType _transactionType = TransactionType.debit;
  SpendCategory _category = SpendCategory.other;
  int? _customCategoryId;
  String? _customCategoryLabel;
  PaymentMethod _paymentMethod = PaymentMethod.other;
  DateTime _date = DateTime.now();

  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Transaction Type Toggle
              Text(
                'Transaction Type',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.debit,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded),
                  ),
                  ButtonSegment(
                    value: TransactionType.credit,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded),
                  ),
                  ButtonSegment(
                    value: TransactionType.investment,
                    label: Text('Investment'),
                    icon: Icon(Icons.trending_up_rounded),
                  ),
                ],
                selected: {_transactionType},
                onSelectionChanged: (selected) {
                  setState(() {
                    _transactionType = selected.first;
                    // Auto-select appropriate category
                    if (_transactionType == TransactionType.investment) {
                      _category = SpendCategory.investments;
                      _customCategoryId = null;
                      _customCategoryLabel = null;
                    } else if (_transactionType == TransactionType.credit &&
                        _category == SpendCategory.investments) {
                      _category = SpendCategory.salary;
                    }
                  });
                },
              ),
              const SizedBox(height: 24),

              // Amount
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Merchant/Description
              TextFormField(
                controller: _merchantController,
                decoration: InputDecoration(
                  labelText: 'Merchant / Description',
                  hintText: 'e.g. Amazon, Swiggy, Rent',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Category
              Text(
                'Category',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectCategory,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _getCategoryIcon(),
                        color: _getCategoryColor(),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _customCategoryLabel ?? _category.label,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Date
              Text(
                'Date',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _formatDate(_date),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Payment Method
              Text(
                'Payment Method',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PaymentMethod.values.map((method) {
                  final isSelected = _paymentMethod == method;
                  return ChoiceChip(
                    label: Text(_paymentMethodLabel(method)),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _paymentMethod = method);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Account Info (optional)
              TextFormField(
                controller: _accountController,
                decoration: InputDecoration(
                  labelText: 'Account (last 4 digits)',
                  hintText: 'Optional',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
              ),
              const SizedBox(height: 32),

              // Save Button
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveTransaction,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(_isSaving ? 'Saving...' : 'Save Transaction'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectCategory() async {
    final result = await showCategoryPickerSheet(
      context,
      ref,
      currentCategory: _customCategoryId == null ? _category : null,
    );
    if (result == null) return;

    setState(() {
      if (result.builtIn != null) {
        _category = result.builtIn!;
        _customCategoryId = null;
        _customCategoryLabel = null;
      } else if (result.customCategoryId != null) {
        _customCategoryId = result.customCategoryId;
        _customCategoryLabel = result.label;
      }
    });
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final amount = double.parse(_amountController.text);
      final merchant = _merchantController.text.trim();
      final accountInfo = _accountController.text.trim();

      final txn = FinancialTransaction(
        amount: amount,
        merchant: merchant,
        category: _category,
        transactionType: _transactionType,
        accountInfo: accountInfo.isNotEmpty ? accountInfo : null,
        paymentMethod: _paymentMethod,
        date: _date,
        createdAt: DateTime.now(),
        customCategoryId: _customCategoryId,
        smsId: null, // Manual entry has no SMS source
      );

      await ref.read(transactionRepositoryProvider).addTransaction(txn);

      // Refresh finance data
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(monthlySpendProvider);
      ref.invalidate(monthlyIncomeProvider);
      ref.invalidate(monthlyInvestmentProvider);
      ref.invalidate(spendByCategoryProvider);
      ref.invalidate(topMerchantsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaction added'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  IconData _getCategoryIcon() {
    if (_customCategoryId != null) return Icons.category_rounded;
    return switch (_category) {
      SpendCategory.food => Icons.restaurant_rounded,
      SpendCategory.shopping => Icons.shopping_bag_rounded,
      SpendCategory.transport => Icons.directions_car_rounded,
      SpendCategory.bills => Icons.receipt_long_rounded,
      SpendCategory.entertainment => Icons.movie_rounded,
      SpendCategory.health => Icons.local_hospital_rounded,
      SpendCategory.travel => Icons.flight_rounded,
      SpendCategory.transfers => Icons.swap_horiz_rounded,
      SpendCategory.subscriptions => Icons.subscriptions_rounded,
      SpendCategory.investments => Icons.trending_up_rounded,
      SpendCategory.salary => Icons.account_balance_wallet_rounded,
      SpendCategory.creditCardBill => Icons.credit_card_rounded,
      SpendCategory.investmentWithdrawal => Icons.savings_rounded,
      SpendCategory.other => Icons.category_rounded,
    };
  }

  Color _getCategoryColor() {
    if (_customCategoryId != null) return const Color(0xFF90A4AE);
    return switch (_category) {
      SpendCategory.food => const Color(0xFFFF9100),
      SpendCategory.shopping => const Color(0xFF00C853),
      SpendCategory.transport => const Color(0xFF2979FF),
      SpendCategory.bills => const Color(0xFF546E7A),
      SpendCategory.entertainment => const Color(0xFFFF4081),
      SpendCategory.health => const Color(0xFF00BCD4),
      SpendCategory.travel => const Color(0xFF7C4DFF),
      SpendCategory.transfers => const Color(0xFF78909C),
      SpendCategory.subscriptions => const Color(0xFFE040FB),
      SpendCategory.investments => const Color(0xFF6200EA),
      SpendCategory.salary => const Color(0xFF00E676),
      SpendCategory.creditCardBill => const Color(0xFFD50000),
      SpendCategory.investmentWithdrawal => const Color(0xFF00897B),
      SpendCategory.other => const Color(0xFF90A4AE),
    };
  }

  String _paymentMethodLabel(PaymentMethod m) => switch (m) {
        PaymentMethod.upi => 'UPI',
        PaymentMethod.card => 'Card',
        PaymentMethod.netbanking => 'NetBanking',
        PaymentMethod.wallet => 'Wallet',
        PaymentMethod.cash => 'Cash',
        PaymentMethod.other => 'Other',
      };

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}
