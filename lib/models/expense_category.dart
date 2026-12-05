import 'package:flutter/material.dart';

enum CategoryType {
  market,
  foodAndDining,
  transportation,
  bills,
  shopping,
  health,
  entertainment,
  education,
  other,
}

class ExpenseCategory {
  final CategoryType type;
  final String name;
  final IconData icon;
  final Color color;
  final double recommendedBudgetPercentage; // Tavsiye edilen bütçe oranı
  final String savingsTip; // Kategoriye özel tasarruf tüyosu

  const ExpenseCategory({
    required this.type,
    required this.name,
    required this.icon,
    required this.color,
    required this.recommendedBudgetPercentage,
    required this.savingsTip,
  });

  static const List<ExpenseCategory> defaultCategories = [
    ExpenseCategory(
      type: CategoryType.market,
      name: 'Market & Gıda',
      icon: Icons.shopping_cart_outlined,
      color: Color(0xFF10B981), // Emerald
      recommendedBudgetPercentage: 25.0,
      savingsTip: 'Alışveriş listesi hazırlayıp aç karnına gitmeyerek %15 tasarruf sağlayabilirsiniz.',
    ),
    ExpenseCategory(
      type: CategoryType.foodAndDining,
      name: 'Restoran & Kafe',
      icon: Icons.restaurant_outlined,
      color: Color(0xFFF59E0B), // Amber
      recommendedBudgetPercentage: 12.0,
      savingsTip: 'Haftada 2 gün dışarıdan yemek yerine evde hazırlayarak ayda 3.000 TL\'den fazla tasarruf edebilirsiniz.',
    ),
    ExpenseCategory(
      type: CategoryType.transportation,
      name: 'Ulaşım & Yakıt',
      icon: Icons.directions_car_outlined,
      color: Color(0xFF3B82F6), // Blue
      recommendedBudgetPercentage: 15.0,
      savingsTip: 'Toplu taşımayı veya paylaşımlı yolculukları tercih ederek yakıt masrafını %20 kısabilirsiniz.',
    ),
    ExpenseCategory(
      type: CategoryType.bills,
      name: 'Faturalar & Kira',
      icon: Icons.receipt_long_outlined,
      color: Color(0xFFEF4444), // Red
      recommendedBudgetPercentage: 30.0,
      savingsTip: 'Kullanmadığınız dijital abonelikleri iptal ederek ve tasarruflu ampullerle aylık 600 TL kurtarabilirsiniz.',
    ),
    ExpenseCategory(
      type: CategoryType.shopping,
      name: 'Giyim & Alışveriş',
      icon: Icons.checkroom_outlined,
      color: Color(0xFF8B5CF6), // Purple
      recommendedBudgetPercentage: 8.0,
      savingsTip: 'Acil olmayan alışverişlerde 48 saat bekleme kuralını uygulayarak dürtüsel harcamaları önleyin.',
    ),
    ExpenseCategory(
      type: CategoryType.health,
      name: 'Sağlık & Bakım',
      icon: Icons.local_hospital_outlined,
      color: Color(0xFFEC4899), // Pink
      recommendedBudgetPercentage: 5.0,
      savingsTip: 'Önleyici sağlık ve eşdeğer ilaç tercihleri uzun vadede bütçenizi korur.',
    ),
    ExpenseCategory(
      type: CategoryType.entertainment,
      name: 'Eğlence & Hobi',
      icon: Icons.sports_esports_outlined,
      color: Color(0xFF06B6D4), // Cyan
      recommendedBudgetPercentage: 5.0,
      savingsTip: 'Ücretsiz etkinlikleri ve kampanya günlerini takip ederek eğlence bütçesini yarıya indirebilirsiniz.',
    ),
    ExpenseCategory(
      type: CategoryType.education,
      name: 'Eğitim & Kitap',
      icon: Icons.school_outlined,
      color: Color(0xFF6366F1), // Indigo
      recommendedBudgetPercentage: 5.0,
      savingsTip: 'Kütüphaneleri ve online açık kaynak eğitimleri kullanarak eğitim bütçenizi optimize edin.',
    ),
    ExpenseCategory(
      type: CategoryType.other,
      name: 'Diğer Harcamalar',
      icon: Icons.more_horiz_outlined,
      color: Color(0xFF64748B), // Slate
      recommendedBudgetPercentage: 5.0,
      savingsTip: 'Beklenmedik harcamalar için her ay küçük bir acil durum payı ayırın.',
    ),
  ];

  static ExpenseCategory getByType(CategoryType type) {
    return defaultCategories.firstWhere(
      (c) => c.type == type,
      orElse: () => defaultCategories.last,
    );
  }

  static ExpenseCategory getByName(String name) {
    return defaultCategories.firstWhere(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
      orElse: () => defaultCategories.last,
    );
  }

  static ExpenseCategory guessCategoryFromKeywords(String text) {
    final lower = text.toLowerCase();
    
    // Market
    if (lower.contains('bim') ||
        lower.contains('a101') ||
        lower.contains('migros') ||
        lower.contains('şok') ||
        lower.contains('sok') ||
        lower.contains('carrefour') ||
        lower.contains('market') ||
        lower.contains('manav') ||
        lower.contains('kasap') ||
        lower.contains('fırın') ||
        lower.contains('unlu') ||
        lower.contains('gıda')) {
      return getByType(CategoryType.market);
    }

    // Yeme - İçme
    if (lower.contains('restoran') ||
        lower.contains('cafe') ||
        lower.contains('kafe') ||
        lower.contains('starbucks') ||
        lower.contains('burger') ||
        lower.contains('kahve') ||
        lower.contains('pizza') ||
        lower.contains('kebap') ||
        lower.contains('döner') ||
        lower.contains('lokanta') ||
        lower.contains('yemek')) {
      return getByType(CategoryType.foodAndDining);
    }

    // Ulaşım / Akaryakıt
    if (lower.contains('shell') ||
        lower.contains('opet') ||
        lower.contains('petrol') ||
        lower.contains('bp') ||
        lower.contains('total') ||
        lower.contains('otopark') ||
        lower.contains('taksi') ||
        lower.contains('uber') ||
        lower.contains('bilet') ||
        lower.contains('ulaşım') ||
        lower.contains('akaryakıt')) {
      return getByType(CategoryType.transportation);
    }

    // Faturalar
    if (lower.contains('elektrik') ||
        lower.contains('su') ||
        lower.contains('doğalgaz') ||
        lower.contains('dogalgaz') ||
        lower.contains('turkcell') ||
        lower.contains('vodafone') ||
        lower.contains('telekom') ||
        lower.contains('fatura') ||
        lower.contains('kira') ||
        lower.contains('aidat')) {
      return getByType(CategoryType.bills);
    }

    // Giyim / Mağaza
    if (lower.contains('zara') ||
        lower.contains('lcw') ||
        lower.contains('waikiki') ||
        lower.contains('defacto') ||
        lower.contains('koton') ||
        lower.contains('mavi') ||
        lower.contains('boyner') ||
        lower.contains('giyim') ||
        lower.contains('ayakkabı') ||
        lower.contains('tekstil')) {
      return getByType(CategoryType.shopping);
    }

    // Eczane / Sağlık
    if (lower.contains('eczane') ||
        lower.contains('sağlık') ||
        lower.contains('hastane') ||
        lower.contains('optik') ||
        lower.contains('medikal')) {
      return getByType(CategoryType.health);
    }

    // Eğlence
    if (lower.contains('sinema') ||
        lower.contains('biletix') ||
        lower.contains('tiyatro') ||
        lower.contains('konser') ||
        lower.contains('netflix') ||
        lower.contains('spotify') ||
        lower.contains('oyun')) {
      return getByType(CategoryType.entertainment);
    }

    // Kitap / Eğitim
    if (lower.contains('kitap') ||
        lower.contains('kırtasiye') ||
        lower.contains('kurs') ||
        lower.contains('okul') ||
        lower.contains('akademi') ||
        lower.contains('udemy')) {
      return getByType(CategoryType.education);
    }

    return getByType(CategoryType.other);
  }
}
