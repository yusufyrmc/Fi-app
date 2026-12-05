import '../models/expense_category.dart';
import '../models/expense_item.dart';

enum PeriodType {
  daily,
  weekly,
  monthly,
}

extension PeriodTypeExt on PeriodType {
  String get displayName {
    switch (this) {
      case PeriodType.daily:
        return 'Günlük';
      case PeriodType.weekly:
        return 'Haftalık';
      case PeriodType.monthly:
        return 'Aylık';
    }
  }
}

class CategorySpending {
  final ExpenseCategory category;
  final double totalAmount;
  final int count;
  final double percentage; // Toplam gider içerisindeki payı %

  CategorySpending({
    required this.category,
    required this.totalAmount,
    required this.count,
    required this.percentage,
  });
}

class DaySpending {
  final String dayName;
  final DateTime date;
  final double amount;

  DaySpending({
    required this.dayName,
    required this.date,
    required this.amount,
  });
}

class PeriodSummary {
  final PeriodType periodType;
  final double totalExpense;
  final double previousPeriodTotal;
  final double changePercentage; // % değişim (+ artış, - azalış)
  final int itemCount;
  final double dailyAverage;
  final List<CategorySpending> categoryBreakdowns;
  final List<DaySpending> dailyBreakdowns;
  final ExpenseItem? highestExpense;
  final List<ExpenseItem> items;

  PeriodSummary({
    required this.periodType,
    required this.totalExpense,
    required this.previousPeriodTotal,
    required this.changePercentage,
    required this.itemCount,
    required this.dailyAverage,
    required this.categoryBreakdowns,
    required this.dailyBreakdowns,
    this.highestExpense,
    required this.items,
  });

  bool get isSpendingIncreased => changePercentage > 0;
}

class AnalyticsService {
  // Verilen periyot için kapsamlı özet hesaplama
  static PeriodSummary calculateSummary(List<ExpenseItem> allExpenses, PeriodType period, {DateTime? customDate}) {
    final now = customDate ?? DateTime.now();

    List<ExpenseItem> currentItems = [];
    List<ExpenseItem> previousItems = [];
    int daysInPeriod = 1;

    switch (period) {
      case PeriodType.daily:
        daysInPeriod = 1;
        final startOfToday = DateTime(now.year, now.month, now.day);
        final endOfToday = startOfToday.add(const Duration(days: 1));
        final startOfYesterday = startOfToday.subtract(const Duration(days: 1));

        currentItems = allExpenses.where((e) => e.date.isAfter(startOfToday.subtract(const Duration(seconds: 1))) && e.date.isBefore(endOfToday)).toList();
        previousItems = allExpenses.where((e) => e.date.isAfter(startOfYesterday.subtract(const Duration(seconds: 1))) && e.date.isBefore(startOfToday)).toList();
        break;

      case PeriodType.weekly:
        daysInPeriod = 7;
        // Son 7 gün
        final weekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
        final prevWeekStart = weekStart.subtract(const Duration(days: 7));

        currentItems = allExpenses.where((e) => e.date.isAfter(weekStart.subtract(const Duration(seconds: 1))) && e.date.isBefore(now.add(const Duration(days: 1)))).toList();
        previousItems = allExpenses.where((e) => e.date.isAfter(prevWeekStart.subtract(const Duration(seconds: 1))) && e.date.isBefore(weekStart)).toList();
        break;

      case PeriodType.monthly:
        daysInPeriod = now.day;
        final monthStart = DateTime(now.year, now.month, 1);
        final nextMonthStart = (now.month == 12)
            ? DateTime(now.year + 1, 1, 1)
            : DateTime(now.year, now.month + 1, 1);
        final prevMonthStart = (now.month == 1)
            ? DateTime(now.year - 1, 12, 1)
            : DateTime(now.year, now.month - 1, 1);

        currentItems = allExpenses.where((e) => e.date.isAfter(monthStart.subtract(const Duration(seconds: 1))) && e.date.isBefore(nextMonthStart)).toList();
        previousItems = allExpenses.where((e) => e.date.isAfter(prevMonthStart.subtract(const Duration(seconds: 1))) && e.date.isBefore(monthStart)).toList();
        break;
    }

    final double currentTotal = currentItems.fold(0.0, (sum, item) => sum + item.amount);
    final double prevTotal = previousItems.fold(0.0, (sum, item) => sum + item.amount);

    double changePercent = 0.0;
    if (prevTotal > 0) {
      changePercent = ((currentTotal - prevTotal) / prevTotal) * 100.0;
    } else if (currentTotal > 0) {
      changePercent = 100.0;
    }

    // Günlük ortalama
    final double dailyAvg = daysInPeriod > 0 ? (currentTotal / daysInPeriod) : 0.0;

    // Kategori kırılımları
    final Map<CategoryType, double> catTotals = {};
    final Map<CategoryType, int> catCounts = {};

    for (final item in currentItems) {
      catTotals[item.category] = (catTotals[item.category] ?? 0.0) + item.amount;
      catCounts[item.category] = (catCounts[item.category] ?? 0) + 1;
    }

    final List<CategorySpending> categoryBreakdowns = [];
    catTotals.forEach((catType, total) {
      final percentage = currentTotal > 0 ? (total / currentTotal) * 100.0 : 0.0;
      categoryBreakdowns.add(
        CategorySpending(
          category: ExpenseCategory.getByType(catType),
          totalAmount: total,
          count: catCounts[catType] ?? 0,
          percentage: percentage,
        ),
      );
    });

    categoryBreakdowns.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    // Haftalık / Günlük Kırılım (Son 7 gün için bar chart verisi)
    final List<DaySpending> dailyBreakdowns = [];
    final trDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

    for (int i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final nextDay = day.add(const Duration(days: 1));
      final dayTotal = allExpenses
          .where((e) => e.date.isAfter(day.subtract(const Duration(seconds: 1))) && e.date.isBefore(nextDay))
          .fold(0.0, (sum, item) => sum + item.amount);

      final dayName = trDays[day.weekday - 1];
      dailyBreakdowns.add(DaySpending(dayName: dayName, date: day, amount: dayTotal));
    }

    // En yüksek tekil harcama
    ExpenseItem? highest;
    if (currentItems.isNotEmpty) {
      highest = currentItems.reduce((curr, next) => curr.amount > next.amount ? curr : next);
    }

    return PeriodSummary(
      periodType: period,
      totalExpense: currentTotal,
      previousPeriodTotal: prevTotal,
      changePercentage: changePercent,
      itemCount: currentItems.length,
      dailyAverage: dailyAvg,
      categoryBreakdowns: categoryBreakdowns,
      dailyBreakdowns: dailyBreakdowns,
      highestExpense: highest,
      items: currentItems,
    );
  }
}
