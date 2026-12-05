import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../theme/app_theme.dart';
import '../widgets/expense_card.dart';

class ReceiptHistoryScreen extends StatefulWidget {
  final List<ExpenseItem> expenses;
  final Function(String) onDeleteExpense;
  final VoidCallback? onAddExpense;

  const ReceiptHistoryScreen({
    super.key,
    required this.expenses,
    required this.onDeleteExpense,
    this.onAddExpense,
  });

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  String _searchQuery = '';
  String _filterType = 'all'; // all, scanned, manual
  CategoryType? _selectedCategory;

  Future<bool> _confirmAndDelete(ExpenseItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: AppTheme.danger),
            SizedBox(width: 8),
            Text('Kaydı Sil'),
          ],
        ),
        content: Text(
          '"${item.title}" (${item.amount.toStringAsFixed(2)} ₺) kaydını silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Evet, Sil'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.onDeleteExpense(item.id);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Filtreleme
    final filtered = widget.expenses.where((item) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = item.title.toLowerCase().contains(q) ||
            item.storeName.toLowerCase().contains(q) ||
            item.amount.toString().contains(q) ||
            (item.notes?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }

      if (_filterType == 'scanned' && !item.isReceiptScanned) return false;
      if (_filterType == 'manual' && item.isReceiptScanned) return false;

      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }

      return true;
    }).toList();

    final totalFiltered = filtered.fold(0.0, (sum, i) => sum + i.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tüm Fişler & Giderler'),
        actions: [
          if (widget.onAddExpense != null)
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: AppTheme.financeBlue),
              tooltip: 'Yeni Harcama Ekle',
              onPressed: widget.onAddExpense,
            ),
        ],
      ),
      floatingActionButton: widget.onAddExpense != null
          ? FloatingActionButton.extended(
              onPressed: widget.onAddExpense,
              backgroundColor: AppTheme.financeBlue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Ekle', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      body: Column(
        children: [
          // Arama Çubuğu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Mağaza, başlık veya tutar ara...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
          ),

          // Filtre Butonları
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tümü'),
                  selected: _filterType == 'all' && _selectedCategory == null,
                  onSelected: (_) => setState(() {
                    _filterType = 'all';
                    _selectedCategory = null;
                  }),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.document_scanner, size: 14),
                  label: const Text('Fişler'),
                  selected: _filterType == 'scanned',
                  onSelected: (_) => setState(() => _filterType = _filterType == 'scanned' ? 'all' : 'scanned'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.edit_note, size: 14),
                  label: const Text('Elle Girilenler'),
                  selected: _filterType == 'manual',
                  onSelected: (_) => setState(() => _filterType = _filterType == 'manual' ? 'all' : 'manual'),
                ),
                const SizedBox(width: 8),
                ...ExpenseCategory.defaultCategories.map((c) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(c.name),
                      selected: _selectedCategory == c.type,
                      onSelected: (_) => setState(() {
                        _selectedCategory = _selectedCategory == c.type ? null : c.type;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),

          // Toplam Sonuç Bilgisi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filtered.length} Kayıt Bulundu',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  'Toplam: ${totalFiltered.toStringAsFixed(2)} ₺',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0D9488),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Liste
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 54, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'Kriterlere uygun harcama kaydı bulunamadı.',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => _confirmAndDelete(item),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.only(right: 20),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: AppTheme.danger,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sil',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.delete, color: Colors.white),
                            ],
                          ),
                        ),
                        child: ExpenseCard(
                          item: item,
                          onTap: () => _showReceiptDetails(item),
                          onDelete: () => _confirmAndDelete(item),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showReceiptDetails(ExpenseItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final dateFormat = DateFormat('dd MMMM yyyy, HH:mm', 'tr_TR');
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${item.amount.toStringAsFixed(2)} ₺',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                dateFormat.format(item.date),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const Divider(height: 24),
              _detailRow('Mağaza / Firma:', item.storeName.isNotEmpty ? item.storeName : '-'),
              const SizedBox(height: 8),
              _detailRow('Kategori:', item.categoryInfo.name),
              const SizedBox(height: 8),
              _detailRow('Ödeme Türü:', item.paymentMethod.displayName),
              const SizedBox(height: 8),
              _detailRow('Kayıt Şekli:', item.isReceiptScanned ? '📷 Kamera / Fiş Taraması' : '✍️ Elle Giriş'),
              if (item.notes != null && item.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _detailRow('Notlar:', item.notes!),
              ],
              if (item.receiptRawText != null && item.receiptRawText!.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('Fiş OCR Metni:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.receiptRawText!,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                    maxLines: 8,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Bu Harcamayı Sil', style: TextStyle(color: Colors.red)),
                  onPressed: () {
                    widget.onDeleteExpense(item.id);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
