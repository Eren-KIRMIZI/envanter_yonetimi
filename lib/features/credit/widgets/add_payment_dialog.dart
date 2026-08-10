import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';

class AddPaymentDialog extends StatefulWidget {
  final double maxAmount;
  final String customerName;

  const AddPaymentDialog({
    super.key,
    required this.maxAmount,
    required this.customerName,
  });

  @override
  State<AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedMethod = 'cash';

  final List<Map<String, dynamic>> _paymentMethods = [
    {'value': 'cash', 'label': 'Nakit', 'icon': Icons.money},
    {'value': 'card', 'label': 'Kredi Kartı', 'icon': Icons.credit_card},
    {'value': 'transfer', 'label': 'Havale/EFT', 'icon': Icons.account_balance},
  ];

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.maxAmount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Row(
                children: [
                  _HeaderIcon(),
                  SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ödeme Al',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Tahsil edilecek tutarı girin',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Müşteri glass kartı
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppTheme.gradientCta,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66FD8B00),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTheme.base),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppTheme.base),
                      ),
                      child: const Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: AppTheme.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.customerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Kalan Borç',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₺${widget.maxAmount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Ödeme Tutarı
              const Text(
                'Ödeme Tutarı',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.sm),
              TextFormField(
                controller: _amountController,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  labelText: 'Tutar *',
                  prefixText: '₺ ',
                  prefixIcon: Icon(Icons.attach_money),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Tutar gerekli';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Geçerli bir tutar girin';
                  }
                  if (amount > widget.maxAmount) {
                    return 'Tutar kalan borçtan fazla olamaz';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Hızlı Tutar Butonları
              Wrap(
                spacing: AppTheme.sm,
                runSpacing: AppTheme.sm,
                children: [
                  _buildQuickAmountButton(widget.maxAmount),
                  if (widget.maxAmount > 100)
                    _buildQuickAmountButton(100),
                  if (widget.maxAmount > 500)
                    _buildQuickAmountButton(500),
                ],
              ),
              const SizedBox(height: 20),

              // Ödeme Yöntemi
              const Text(
                'Ödeme Yöntemi',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.sm),
              Wrap(
                spacing: AppTheme.sm,
                runSpacing: AppTheme.sm,
                children: _paymentMethods.map((method) {
                  final isSelected = _selectedMethod == method['value'];
                  return ChoiceChip(
                    avatar: Icon(
                      method['icon'] as IconData,
                      size: 18,
                      color: isSelected
                          ? AppTheme.onSecondaryContainer
                          : AppTheme.secondaryContainer,
                    ),
                    label: Text(method['label'] as String),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedMethod = method['value'] as String);
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Notlar
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Not (Opsiyonel)',
                  hintText: 'Ödeme ile ilgili not...',
                  prefixIcon: Icon(Icons.note),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('İptal'),
              ),
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              flex: 2,
              child: GradientButton(
                label: 'Ödemeyi Kaydet',
                onPressed: _submitPayment,
                icon: Icons.check_circle,
                pill: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAmountButton(double amount) {
    final isActive = _amountController.text == amount.toStringAsFixed(2);
    return GestureDetector(
      onTap: () => setState(() => _amountController.text = amount.toStringAsFixed(2)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.secondaryContainer
              : AppTheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(
            color: isActive
                ? AppTheme.secondaryContainer
                : const Color(0xFFC4C6CF),
          ),
        ),
        child: Text(
          '₺${amount.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive
                ? AppTheme.onSecondaryContainer
                : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  void _submitPayment() {
    if (_formKey.currentState!.validate()) {
      final amount = double.parse(_amountController.text);
      Navigator.pop(context, {
        'amount': amount,
        'method': _selectedMethod,
        'notes': _notesController.text.trim(),
      });
    }
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.base),
      decoration: BoxDecoration(
        color: AppTheme.secondaryContainer.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTheme.base),
      ),
      child: const Icon(
        Icons.payment,
        color: AppTheme.secondaryContainer,
        size: 22,
      ),
    );
  }
}
