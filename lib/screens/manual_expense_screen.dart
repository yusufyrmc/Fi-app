import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../theme/app_theme.dart';

class ManualExpenseScreen extends StatefulWidget {
  final Function(ExpenseItem) onExpenseAdded;

  const ManualExpenseScreen({super.key, required this.onExpenseAdded});

  @override
  State<ManualExpenseScreen> createState() => _ManualExpenseScreenState();
}

class _ManualExpenseScreenState extends State<ManualExpenseScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _storeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  CategoryType _selectedCategory = CategoryType.market;
  PaymentMethod _selectedPayment = PaymentMethod.creditCard;
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _storeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addPresetAmount(double extra) {
    final current = double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0.0;
    final updated = current + extra;
    _amountController.text = updated.toStringAsFixed(updated.truncateToDouble() == updated ? 0 : 2);
    setState(() {});
  }

  void _submitExpense() {
    final amountText = _amountController.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen geçerli bir harcama tutarı girin!'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    final categoryObj = ExpenseCategory.getByType(_selectedCategory);
    final title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : '${categoryObj.name} Harcaması';

    const uuid = Uuid();
    final expense = ExpenseItem(
      id: uuid.v4(),
      title: title,
      storeName: _storeController.text.trim(),
      amount: amount,
      date: _selectedDate,
      category: _selectedCategory,
      paymentMethod: _selectedPayment,
      isReceiptScanned: false,
      notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
    );

    widget.onExpenseAdded(expense);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${expense.amount.toStringAsFixed(2)} ₺ tutarındaki gider kaydedildi.'),
        backgroundColor: AppTheme.financeEmerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Klavyeden Tutar & Gider Girişi'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Büyük Tutar Giriş Kartı (Klavyeden Hızlı Giriş)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.financeBlue.withValues(alpha: 0.3), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.financeBlue.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.keyboard, size: 16, color: AppTheme.financeBlue),
                      const SizedBox(width: 6),
                      Text(
                        'Harcama Tutarı (Klavyeden Girin)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '₺',
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.financeBlue),
                      ),
                      const SizedBox(width: 8),
                      IntrinsicWidth(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          autofocus: true,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.financeBlue,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0,00',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Hızlı Tutar Ekleme Butonları
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [50.0, 100.0, 250.0, 500.0, 1000.0].map((val) {
                      final primary = Theme.of(context).colorScheme.primary;
                      return ActionChip(
                        label: Text(
                          '+${val.toStringAsFixed(0)} ₺',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary),
                        ),
                        backgroundColor: primary.withValues(alpha: 0.12),
                        side: BorderSide(color: primary.withValues(alpha: 0.3)),
                        onPressed: () => _addPresetAmount(val),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kategori Seçimi
            const Text(
              'Gider Kategorisi',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 85,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ExpenseCategory.defaultCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final cat = ExpenseCategory.defaultCategories[index];
                  final isSelected = cat.type == _selectedCategory;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = cat.type),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 80,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? cat.color.withValues(alpha: 0.18)
                            : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? cat.color : AppTheme.borderLight,
                          width: isSelected ? 1.8 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(cat.icon, color: cat.color, size: 24),
                          const SizedBox(height: 6),
                          Text(
                            cat.name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? cat.color : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Harcama Adı ve Mağaza
            const Text('Harcama Bilgileri', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.edit_outlined),
                labelText: 'Harcama Başlığı',
                hintText: 'Örn: Haftalık Market Alışverişi',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _storeController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.storefront_outlined),
                labelText: 'Mağaza / Firma Adı',
                hintText: 'Örn: BİM, Migros, Getir, Shell',
              ),
            ),
            const SizedBox(height: 16),

            // Tarih ve Ödeme Yöntemi
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).inputDecorationTheme.fillColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('dd.MM.yyyy').format(_selectedDate),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<PaymentMethod>(
                    value: _selectedPayment,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                    items: PaymentMethod.values.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(p.displayName, style: const TextStyle(fontSize: 12)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedPayment = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Notlar
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.note_alt_outlined),
                labelText: 'Notlar',
                hintText: 'Harcama hakkında ek açıklama...',
              ),
            ),
            const SizedBox(height: 28),

            // Kaydet Butonu
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Gideri Sisteme Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.financeBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: _submitExpense,
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
