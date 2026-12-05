import 'package:flutter/material.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../models/savings_advice.dart';
import '../models/savings_goal.dart';
import 'analytics_service.dart';

class SavingsCoachAnalysis {
  final double totalMonthlyExpense;
  final double monthlyBudget;
  final double potentialMonthlySavings; // Vaat edilen toplam tasarruf tutarı
  final List<SavingsAdvice> generatedAdvices;
  final String primaryPromise; // Ana tasarruf vaadi başlığı
  final String spendingVelocityStatus; // Harcama hızı değerlendirmesi
  final double budgetUsagePercentage;

  SavingsCoachAnalysis({
    required this.totalMonthlyExpense,
    required this.monthlyBudget,
    required this.potentialMonthlySavings,
    required this.generatedAdvices,
    required this.primaryPromise,
    required this.spendingVelocityStatus,
    required this.budgetUsagePercentage,
  });
}

class SavingsCoachService {
  // Giderleri analiz edip kişiselleştirilmiş tasarruf vaatleri üretir
  static SavingsCoachAnalysis analyzeExpenses({
    required List<ExpenseItem> allExpenses,
    required double monthlyBudget,
    List<SavingsGoal> goals = const [],
  }) {
    final now = DateTime.now();
    final summary = AnalyticsService.calculateSummary(allExpenses, PeriodType.monthly, customDate: now);
    final totalExpense = summary.totalExpense;
    final budgetUsage = monthlyBudget > 0 ? (totalExpense / monthlyBudget) * 100.0 : 0.0;

    final List<SavingsAdvice> advices = [];
    double totalPotentialSavings = 0.0;

    // Kategori bazlı harcamaları bul
    final Map<CategoryType, double> categorySums = {};
    for (final item in summary.items) {
      categorySums[item.category] = (categorySums[item.category] ?? 0.0) + item.amount;
    }

    // 1. Restoran & Dışarıda Yeme Analizi
    final diningExpense = categorySums[CategoryType.foodAndDining] ?? 0.0;
    if (diningExpense > 1000) {
      final monthlySaving = (diningExpense * 0.40); // %40 kısma vaadi
      totalPotentialSavings += monthlySaving;
      advices.add(
        SavingsAdvice(
          id: 'advice_dining',
          title: 'Dışarıda Yemeği Azalt, Ev Lezzetine Geç',
          promise: 'Aylık ${monthlySaving.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Bu ay restoran ve kafe harcamanız ${diningExpense.toStringAsFixed(0)} TL oldu. Haftada 2 akşam dışarıdan sipariş yerine evde yemek pişirerek ve kahvenizi termosta taşıyarak bütçenizi anında rahatlatabilirsiniz.',
          estimatedMonthlySaving: monthlySaving,
          category: CategoryType.foodAndDining,
          urgency: diningExpense > (monthlyBudget * 0.20) ? AdviceUrgency.high : AdviceUrgency.medium,
          icon: Icons.restaurant,
          actionableTips: [
            'Haftalık akşam yemeği menüsü planlayın ve toplu pişirin.',
            'Dışarı çıkarken termosunuza kahve alarak günde ~80 TL tasarruf edin.',
            'Yemek sipariş uygulamalarını haftada en fazla 1 güne düşürün.',
          ],
        ),
      );
    }

    // 2. Market & Gıda Harcaması Analizi
    final marketExpense = categorySums[CategoryType.market] ?? 0.0;
    if (marketExpense > 2000) {
      final monthlySaving = (marketExpense * 0.18); // %18 tasarruf vaadi
      totalPotentialSavings += monthlySaving;
      advices.add(
        SavingsAdvice(
          id: 'advice_market',
          title: 'Akıllı Liste ile Market Sepetini Hafiflet',
          promise: 'Aylık ${monthlySaving.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Market harcamalarınız toplam bütçenizin önemli bir bölümünü (${marketExpense.toStringAsFixed(0)} TL) oluşturuyor. Markete sadece liste ile ve tok karnına giderek plansız sepet harcamalarını hemen önleyin.',
          estimatedMonthlySaving: monthlySaving,
          category: CategoryType.market,
          urgency: marketExpense > (monthlyBudget * 0.35) ? AdviceUrgency.high : AdviceUrgency.medium,
          icon: Icons.shopping_cart,
          actionableTips: [
            'Asla alışveriş listesi olmadan ve aç karnına markete gitmeyin.',
            'Temel gıdalarda market markalarını (private label) tercih ederek %20 kazanın.',
            'Haftalık sebze-meyve ihtiyacını yerel semt pazarından karşılayın.',
          ],
        ),
      );
    }

    // 3. Giyim & Alışveriş Analizi
    final shoppingExpense = categorySums[CategoryType.shopping] ?? 0.0;
    if (shoppingExpense > 1000) {
      final monthlySaving = (shoppingExpense * 0.45); // %45 tasarruf vaadi
      totalPotentialSavings += monthlySaving;
      advices.add(
        SavingsAdvice(
          id: 'advice_shopping',
          title: '48 Saat Kuralı ile Dürtüsel Alışverişi Durdur',
          promise: 'Aylık ${monthlySaving.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Giyim ve keyfi alışverişe bu ay ${shoppingExpense.toStringAsFixed(0)} TL harcadınız. Beğendiğiniz bir ürünü sepete ekledikten sonra 48 saat bekleyerek gereksiz harcamaların %45\'inden kurtulabilirsiniz.',
          estimatedMonthlySaving: monthlySaving,
          category: CategoryType.shopping,
          urgency: AdviceUrgency.medium,
          icon: Icons.checkroom,
          actionableTips: [
            'Acil olmayan giyim harcamalarında 48 saat bekleme kuralı uygulayın.',
            'Alışveriş sitelerindeki kayıtlı kart bilgilerinizi silerek anlık alımları zorlaştırın.',
            'Mevcut gardırobunuzu gözden geçirin, ihtiyacınız olmayan parçaları almayın.',
          ],
        ),
      );
    }

    // 4. Ulaşım & Yakıt Analizi
    final transportExpense = categorySums[CategoryType.transportation] ?? 0.0;
    if (transportExpense > 1500) {
      final monthlySaving = (transportExpense * 0.22); // %22 tasarruf vaadi
      totalPotentialSavings += monthlySaving;
      advices.add(
        SavingsAdvice(
          id: 'advice_transport',
          title: 'Ulaşım Rotalarını Optimize Et',
          promise: 'Aylık ${monthlySaving.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Ulaşım ve yakıt harcamanız ${transportExpense.toStringAsFixed(0)} TL seviyesinde. Haftada 1-2 gün toplu taşıma, ekonomik sürüş tekniği veya paylaşımlı araç kullanarak yakıt masrafınızı kısabilirsiniz.',
          estimatedMonthlySaving: monthlySaving,
          category: CategoryType.transportation,
          urgency: AdviceUrgency.low,
          icon: Icons.directions_car,
          actionableTips: [
            'Haftada en az 1 gün aracınız yerine raylı sistem/otobüs kullanın.',
            'Agresif hızlanma ve frenlemeden kaçınarak yakıt tüketimini %15 düşürün.',
            'Kısa mesafeleri yürüyerek hem sağlığınızı hem cebinizi koruyun.',
          ],
        ),
      );
    }

    // 5. Faturalar & Abonelikler Analizi
    final billsExpense = categorySums[CategoryType.bills] ?? 0.0;
    if (billsExpense > 1200) {
      final monthlySaving = (billsExpense * 0.15); // %15 tasarruf vaadi
      totalPotentialSavings += monthlySaving;
      advices.add(
        SavingsAdvice(
          id: 'advice_bills',
          title: 'Görünmez Abonelik & Fatura Kaçaklarını Yakala',
          promise: 'Aylık ${monthlySaving.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Sabit faturalar ve abonelikler aylık ${billsExpense.toStringAsFixed(0)} TL tutuyor. Kullanmadığınız streaming, spor salonu veya bulut aboneliklerini iptal ederek bütçenizde anında yer açın.',
          estimatedMonthlySaving: monthlySaving,
          category: CategoryType.bills,
          urgency: AdviceUrgency.low,
          icon: Icons.receipt_long,
          actionableTips: [
            'Kredi kartı ekstrelerindeki otomatik yinelenen abonelikleri listeleyin.',
            'Kullanmadığınız dijital platform üyeliklerini durdurun.',
            'Elektrik ve su kullanımında tasarruflu başlık ve zamanlayıcı kullanın.',
          ],
        ),
      );
    }

    // Eğer harcama yoksa veya az ise genel tasarruf vaadi ekle
    if (advices.isEmpty) {
      totalPotentialSavings = monthlyBudget * 0.15;
      advices.add(
        SavingsAdvice(
          id: 'advice_general',
          title: 'Fişlerini Düzenli Tara & %15 Tasarruf Et',
          promise: 'Aylık ${totalPotentialSavings.toStringAsFixed(0)} TL Tasarruf Vaadi',
          description: 'Yaptığınız tüm harcamaların fişlerini taratarak paranızın nereye gittiğini görün. Bilinçli takip yapan kullanıcılar ay sonunda harcamalarını ortalama %15 oranında düşürmektedir.',
          estimatedMonthlySaving: totalPotentialSavings,
          category: CategoryType.other,
          urgency: AdviceUrgency.medium,
          icon: Icons.auto_awesome,
          actionableTips: [
            'Her alışverişten sonra fişinizi kamerayla anında kaydedin.',
            'Haftalık gider özetinizi pazar akşamları kontrol edin.',
            'Kalan bütçenizi gün gün takip ederek aşımı engelleyin.',
          ],
        ),
      );
    }

    // Harcama Hızı ve Bütçe Durumu
    String velocityStatus = 'Bütçeniz dengeli ilerliyor.';
    final currentDay = now.day;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final monthProgress = currentDay / daysInMonth;

    if (budgetUsage > 90) {
      velocityStatus = 'Kritik Seviye: Bütçenizin %${budgetUsage.toStringAsFixed(0)}\'ini tükettiniz! Acil olmayan tüm harcamaları durdurun.';
    } else if (budgetUsage > (monthProgress * 100 + 20)) {
      velocityStatus = 'Hızlı Harcama Uyarısı: Ayın henüz ortasında bütçenizin %${budgetUsage.toStringAsFixed(0)}\'i bitti. Günlük harcama limitinizi düşürün.';
    } else if (budgetUsage < 40 && currentDay > 15) {
      velocityStatus = 'Tebrikler! Mükemmel tasarruf performansı sergiliyorsunuz.';
    }

    final primaryPromise = 'Bu Ay Alışkanlıklarınızı Değiştirerek Toplam ${totalPotentialSavings.toStringAsFixed(0)} TL Tasarruf Edebilirsiniz!';

    return SavingsCoachAnalysis(
      totalMonthlyExpense: totalExpense,
      monthlyBudget: monthlyBudget,
      potentialMonthlySavings: totalPotentialSavings,
      generatedAdvices: advices,
      primaryPromise: primaryPromise,
      spendingVelocityStatus: velocityStatus,
      budgetUsagePercentage: budgetUsage,
    );
  }
}
