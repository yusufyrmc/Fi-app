import 'package:flutter/material.dart';
import '../models/expense_item.dart';
import '../services/analytics_service.dart';
import '../widgets/custom_charts.dart';
import '../widgets/expense_card.dart';

class AnalyticsScreen extends StatefulWidget {
  final List<ExpenseItem> expenses;
  final Function(String) onDeleteExpense;

  const AnalyticsScreen({
    super.key,
    required this.expenses,
    required this.onDeleteExpense,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  PeriodType _selectedPeriod = PeriodType.monthly;

  @override
  Widget build(BuildContext context) {
    final summary = AnalyticsService.calculateSummary(widget.expenses, _selectedPeriod);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gider Analizi & Raporlar'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Periyot Seçici (Günlük / Haftalık / Aylık)
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: PeriodType.values.map((p) {
                  final isSelected = p == _selectedPeriod;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedPeriod = p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Text(
                          p.displayName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Ana İstatistik Kartları Grid
            Row(
              children: [
                // Toplam Gider
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet, size: 16, color: Color(0xFF0D9488)),
                            const SizedBox(width: 6),
                            Text(
                              'Toplam Gider',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${summary.totalExpense.toStringAsFixed(2)} ₺',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              summary.isSpendingIncreased ? Icons.arrow_upward : Icons.arrow_downward,
                              size: 13,
                              color: summary.isSpendingIncreased ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '%${summary.changePercentage.abs().toStringAsFixed(1)} ${summary.isSpendingIncreased ? 'artış' : 'tasarruf'}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: summary.isSpendingIncreased ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Günlük Ortalama
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.speed, size: 16, color: Color(0xFF3B82F6)),
                            const SizedBox(width: 6),
                            Text(
                              'Günlük Ortalama',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${summary.dailyAverage.toStringAsFixed(2)} ₺',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${summary.itemCount} harcama kaydı',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Haftalık Dağılım Grafiği (Son 7 Günlük Trend)
            if (_selectedPeriod == PeriodType.weekly || _selectedPeriod == PeriodType.monthly) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Son 7 Günlük Harcama Dağılımı',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    WeeklyBarChart(dailyBreakdowns: summary.dailyBreakdowns),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Kategori Dağılım Donut Grafiği
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kategori Bazlı Gider Dağılımı',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  CategoryDonutChart(
                    breakdowns: summary.categoryBreakdowns,
                    totalAmount: summary.totalExpense,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kategori Çubuk Detay Listesi
            if (summary.categoryBreakdowns.isNotEmpty) ...[
              const Text(
                'Kategori Kırılımları',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...summary.categoryBreakdowns.map((cat) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(cat.category.icon, size: 18, color: cat.category.color),
                          const SizedBox(width: 8),
                          Text(cat.category.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          const Spacer(),
                          Text(
                            '${cat.totalAmount.toStringAsFixed(2)} ₺',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(%${cat.percentage.toStringAsFixed(1)})',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: cat.percentage / 100.0,
                          minHeight: 6,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(cat.category.color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
            ],

            // Bu Dönemdeki Harcamalar Listesi
            Text(
              '${_selectedPeriod.displayName} Harcama Kayıtları (${summary.items.length})',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (summary.items.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text('Bu periyotta henüz kayıt bulunmuyor.', style: TextStyle(color: Colors.grey.shade500)),
                ),
              )
            else
              ...summary.items.map((item) {
                return ExpenseCard(
                  item: item,
                  onDelete: () => widget.onDeleteExpense(item.id),
                );
              }),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
