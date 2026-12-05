import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

// 1. Kategori Dağılım Donut Grafiği (Animasyonlu ve Dokunma Destekli)
class CategoryDonutChart extends StatelessWidget {
  final List<CategorySpending> breakdowns;
  final double totalAmount;

  const CategoryDonutChart({
    super.key,
    required this.breakdowns,
    required this.totalAmount,
  });

  @override
  Widget build(BuildContext context) {
    if (breakdowns.isEmpty || totalAmount <= 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            'Bu periyotta henüz harcama kaydı bulunmuyor.',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(180, 180),
                painter: _DonutChartPainter(
                  breakdowns: breakdowns,
                  totalAmount: totalAmount,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Toplam',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${totalAmount.toStringAsFixed(0)} ₺',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Kategori Göstergeleri
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: breakdowns.take(6).map((item) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: item.category.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${item.category.name} (%${item.percentage.toStringAsFixed(0)})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<CategorySpending> breakdowns;
  final double totalAmount;

  _DonutChartPainter({required this.breakdowns, required this.totalAmount});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 24.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    double startAngle = -math.pi / 2;

    for (final item in breakdowns) {
      final sweepAngle = (item.totalAmount / totalAmount) * 2 * math.pi;
      paint.color = item.category.color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.totalAmount != totalAmount || oldDelegate.breakdowns != breakdowns;
}

// 2. Haftalık Günlük Dağılım Çubuk Grafiği (Pzt - Paz)
class WeeklyBarChart extends StatelessWidget {
  final List<DaySpending> dailyBreakdowns;

  const WeeklyBarChart({super.key, required this.dailyBreakdowns});

  @override
  Widget build(BuildContext context) {
    if (dailyBreakdowns.isEmpty) return const SizedBox.shrink();

    final maxVal = dailyBreakdowns.fold(0.0, (max, d) => d.amount > max ? d.amount : max);
    final safeMax = maxVal > 0 ? maxVal : 100.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: dailyBreakdowns.map((day) {
        final double barRatio = (day.amount / safeMax).clamp(0.05, 1.0);
        final bool isToday = day.date.day == DateTime.now().day &&
            day.date.month == DateTime.now().month &&
            day.date.year == DateTime.now().year;

        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              day.amount > 0 ? '${day.amount.toStringAsFixed(0)}₺' : '',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: isToday ? Theme.of(context).colorScheme.primary : Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 22,
              height: 100 * barRatio,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isToday
                      ? [Theme.of(context).colorScheme.primary, const Color(0xFF10B981)]
                      : [Colors.grey.shade400, Colors.grey.shade300],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              day.dayName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                color: isToday
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

// 3. Aylık Bütçe & Maaş İlerleme Göstergesi
class BudgetProgressBar extends StatelessWidget {
  final double totalSpent;
  final double monthlyBudget;
  final double monthlySalary;
  final VoidCallback? onTap;

  const BudgetProgressBar({
    super.key,
    required this.totalSpent,
    required this.monthlyBudget,
    this.monthlySalary = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (monthlyBudget > 0 ? totalSpent / monthlyBudget : 0.0).clamp(0.0, 1.0);
    final remaining = (monthlyBudget - totalSpent).clamp(0.0, double.infinity);
    final isOverBudget = totalSpent > monthlyBudget;
    final hasSalary = monthlySalary > 0;

    Color barColor = const Color(0xFF10B981); // Yeşil
    if (ratio > 0.85) {
      barColor = const Color(0xFFEF4444); // Kırmızı
    } else if (ratio > 0.65) {
      barColor = const Color(0xFFF59E0B); // Sarı
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      hasSalary ? 'Maaş & Bütçe Takibi' : 'Aylık Bütçe Takibi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (onTap != null) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ],
                ),
                Text(
                  isOverBudget ? 'BÜTÇE AŞILDI!' : 'Kalan: ${remaining.toStringAsFixed(0)} ₺',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOverBudget ? const Color(0xFFEF4444) : barColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Harcandı: ${totalSpent.toStringAsFixed(0)} ₺',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  hasSalary
                      ? 'Maaş: ${monthlySalary.toStringAsFixed(0)} ₺ • Bütçe: ${monthlyBudget.toStringAsFixed(0)} ₺'
                      : 'Hedef Bütçe: ${monthlyBudget.toStringAsFixed(0)} ₺',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
