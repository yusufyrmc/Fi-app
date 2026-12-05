import 'package:flutter/material.dart';
import 'expense_category.dart';

enum AdviceUrgency {
  low,
  medium,
  high,
}

class SavingsAdvice {
  final String id;
  final String title;
  final String promise; // Örn: "Ayda 3.200 TL Tasarruf Vaadi"
  final String description; // Açıklama ve kesinti yöntemi
  final double estimatedMonthlySaving; // Tahmini aylık tasarruf tutarı
  final CategoryType category;
  final AdviceUrgency urgency;
  final IconData icon;
  final List<String> actionableTips; // Somut adımlar

  const SavingsAdvice({
    required this.id,
    required this.title,
    required this.promise,
    required this.description,
    required this.estimatedMonthlySaving,
    required this.category,
    required this.urgency,
    required this.icon,
    required this.actionableTips,
  });

  Color get urgencyColor {
    switch (urgency) {
      case AdviceUrgency.high:
        return const Color(0xFFEF4444); // Kırmızı (Acil tasarruf fırsatı)
      case AdviceUrgency.medium:
        return const Color(0xFFF59E0B); // Turuncu (Orta tasarruf fırsatı)
      case AdviceUrgency.low:
        return const Color(0xFF10B981); // Yeşil (İyi alışkanlık / Kolay tasarruf)
    }
  }

  String get urgencyLabel {
    switch (urgency) {
      case AdviceUrgency.high:
        return 'Yüksek Tasarruf Potansiyeli';
      case AdviceUrgency.medium:
        return 'Önemli Tasarruf';
      case AdviceUrgency.low:
        return 'Pratik İpucu';
    }
  }
}
