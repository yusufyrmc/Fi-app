import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../models/savings_goal.dart';
import 'storage_service.dart';

class SupabaseDbService {
  // Kullanıcının Harcamalarını Supabase'den Çek ve Yerel Önbellekle Eşitle
  static Future<({List<ExpenseItem> items, String? error})> fetchExpenses(String userId) async {
    if (!SupabaseConfig.isInitialized) {
      final local = await StorageService.loadExpenses(userId: userId);
      return (items: local, error: 'Supabase bağlantısı başlatılamadı (çevrimdışı mod).');
    }

    try {
      final List<dynamic> response = await SupabaseConfig.client
          .from('expenses')
          .select()
          .eq('user_id', userId)
          .order('expense_date', ascending: false);

      final List<ExpenseItem> remoteList = response.map((data) {
        final map = data as Map<String, dynamic>;
        return ExpenseItem(
          id: map['id'] as String,
          title: (map['title'] as String?) ?? '',
          storeName: (map['store_name'] as String?) ?? '',
          amount: (map['amount'] as num).toDouble(),
          date: DateTime.parse(map['expense_date'] as String),
          category: CategoryType.values.firstWhere(
            (e) => e.name == map['category'],
            orElse: () => CategoryType.other,
          ),
          paymentMethod: PaymentMethod.values.firstWhere(
            (e) => e.name == map['payment_method'],
            orElse: () => PaymentMethod.creditCard,
          ),
          isReceiptScanned: map['is_receipt_scanned'] as bool? ?? false,
          receiptImagePath: map['receipt_image_path'] as String?,
          receiptRawText: map['receipt_raw_text'] as String?,
          notes: map['notes'] as String?,
        );
      }).toList();

      if (remoteList.isNotEmpty) {
        await StorageService.saveExpenses(remoteList, userId: userId);
        return (items: remoteList, error: null);
      } else {
        // Bulutta henüz veri yoksa yereldeki (henüz yüklenmemiş) verileri kontrol et ve buluta gönder
        final localList = await StorageService.loadExpenses(userId: userId);
        if (localList.isNotEmpty && userId.isNotEmpty) {
          final syncRes = await syncLocalExpensesToCloud(localList, userId);
          return (items: localList, error: syncRes.error);
        }
        return (items: <ExpenseItem>[], error: null);
      }
    } on PostgrestException catch (e) {
      final errMsg = _translateError(e);
      // ignore: avoid_print
      print('Supabase veri çekme hatası: $errMsg');
      final local = await StorageService.loadExpenses(userId: userId);
      return (items: local, error: errMsg);
    } catch (e) {
      // ignore: avoid_print
      print('Supabase veri çekme hatası: $e');
      final local = await StorageService.loadExpenses(userId: userId);
      return (items: local, error: 'Supabase bağlantı hatası: $e');
    }
  }

  // Yeni Harcamayı Supabase'e Kaydet
  static Future<({bool cloudSynced, String? error})> insertExpense(
    ExpenseItem item,
    String userId,
  ) async {
    // 1. Yerel önbelleğe kaydet (Anında hızlı kullanıcı deneyimi)
    await StorageService.addExpense(item, userId: userId);

    // 2. Supabase aktifse buluta gönder
    if (!SupabaseConfig.isInitialized) {
      return (cloudSynced: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('expenses').upsert({
        'id': item.id,
        'user_id': userId,
        'title': item.title,
        'store_name': item.storeName,
        'amount': item.amount,
        'expense_date': item.date.toIso8601String(),
        'category': item.category.name,
        'payment_method': item.paymentMethod.name,
        'is_receipt_scanned': item.isReceiptScanned,
        'receipt_image_path': item.receiptImagePath,
        'receipt_raw_text': item.receiptRawText,
        'notes': item.notes,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return (cloudSynced: true, error: null);
    } on PostgrestException catch (e) {
      final errMsg = _translateError(e);
      // ignore: avoid_print
      print('Supabase harcama ekleme hatası: $errMsg');
      return (cloudSynced: false, error: errMsg);
    } catch (e) {
      // ignore: avoid_print
      print('Supabase harcama ekleme hatası: $e');
      return (cloudSynced: false, error: 'Bulut kayıt hatası: $e');
    }
  }

  // Harcamayı Supabase'den Sil
  static Future<({bool cloudSynced, String? error})> deleteExpense(
    String id,
    String userId,
  ) async {
    await StorageService.deleteExpense(id, userId: userId);

    if (!SupabaseConfig.isInitialized) {
      return (cloudSynced: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client
          .from('expenses')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);
      return (cloudSynced: true, error: null);
    } on PostgrestException catch (e) {
      final errMsg = _translateError(e);
      // ignore: avoid_print
      print('Supabase harcama silme hatası: $errMsg');
      return (cloudSynced: false, error: errMsg);
    } catch (e) {
      // ignore: avoid_print
      print('Supabase harcama silme hatası: $e');
      return (cloudSynced: false, error: 'Bulut silme hatası: $e');
    }
  }

  // Yereldeki Harcamaları Topluca Buluta Gönder (İlk Kurulum / Senkronizasyon)
  static Future<({bool success, String? error})> syncLocalExpensesToCloud(
    List<ExpenseItem> items,
    String userId,
  ) async {
    if (!SupabaseConfig.isInitialized) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }
    if (items.isEmpty) {
      return (success: true, error: null);
    }

    try {
      final nowIso = DateTime.now().toIso8601String();
      final rows = items
          .map((item) => {
                'id': item.id,
                'user_id': userId,
                'title': item.title,
                'store_name': item.storeName,
                'amount': item.amount,
                'expense_date': item.date.toIso8601String(),
                'category': item.category.name,
                'payment_method': item.paymentMethod.name,
                'is_receipt_scanned': item.isReceiptScanned,
                'receipt_image_path': item.receiptImagePath,
                'receipt_raw_text': item.receiptRawText,
                'notes': item.notes,
                'updated_at': nowIso,
              })
          .toList();

      await SupabaseConfig.client.from('expenses').upsert(rows);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      final errMsg = _translateError(e);
      // ignore: avoid_print
      print('Senkronizasyon hatası: $errMsg');
      return (success: false, error: errMsg);
    } catch (e) {
      // ignore: avoid_print
      print('Senkronizasyon hatası: $e');
      return (success: false, error: 'Senkronizasyon hatası: $e');
    }
  }

  // Kullanıcının Bütçe, Maaş ve Premium Ayarlarını Getir
  static Future<({double monthlyBudget, double monthlySalary, bool isPremium})> fetchProfileSettings(
    String userId,
  ) async {
    double budget = await StorageService.getMonthlyBudget(userId: userId);
    double salary = await StorageService.getMonthlySalary(userId: userId);
    bool isPremium = await StorageService.getIsPremium(userId: userId);

    if (SupabaseConfig.isInitialized && userId.isNotEmpty) {
      try {
        final profile = await SupabaseConfig.client
            .from('user_profiles')
            .select('monthly_budget, monthly_salary, is_premium')
            .eq('id', userId)
            .maybeSingle();
        if (profile != null) {
          if (profile['monthly_budget'] != null) {
            budget = (profile['monthly_budget'] as num).toDouble();
            await StorageService.setMonthlyBudget(budget, userId: userId);
          }
          if (profile['monthly_salary'] != null) {
            salary = (profile['monthly_salary'] as num).toDouble();
            await StorageService.setMonthlySalary(salary, userId: userId);
          }
          if (profile['is_premium'] != null) {
            isPremium = profile['is_premium'] as bool;
            await StorageService.setIsPremium(isPremium, userId: userId);
          }
        }
      } catch (_) {
        // Eski şemada yeni kolonlar henüz yoksa sadece monthly_budget dene
        try {
          final fallbackProfile = await SupabaseConfig.client
              .from('user_profiles')
              .select('monthly_budget')
              .eq('id', userId)
              .maybeSingle();
          if (fallbackProfile != null && fallbackProfile['monthly_budget'] != null) {
            budget = (fallbackProfile['monthly_budget'] as num).toDouble();
            await StorageService.setMonthlyBudget(budget, userId: userId);
          }
        } catch (_) {}
      }
    }

    return (monthlyBudget: budget, monthlySalary: salary, isPremium: isPremium);
  }

  // Kullanıcının Aylık Bütçesini Getir
  static Future<double> fetchMonthlyBudget(String userId) async {
    final settings = await fetchProfileSettings(userId);
    return settings.monthlyBudget;
  }

  // Aylık Maaş ve Bütçeyi Birlikte Buluta Kaydet
  static Future<({bool success, String? error})> updateSalaryAndBudget({
    required double salary,
    required double budget,
    required String userId,
  }) async {
    await StorageService.setMonthlySalary(salary, userId: userId);
    await StorageService.setMonthlyBudget(budget, userId: userId);

    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('user_profiles').update({
        'monthly_salary': salary,
        'monthly_budget': budget,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      // Eğer monthly_salary kolonu henüz eklenmemişse en azından monthly_budget güncelle
      if (e.code == '42703') {
        return await updateMonthlyBudget(budget, userId);
      }
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Maaş ve bütçe güncellenemedi: $e');
    }
  }

  // Premium Durumunu Buluta Kaydet
  static Future<({bool success, String? error})> updatePremiumStatus({
    required bool isPremium,
    required String userId,
  }) async {
    await StorageService.setIsPremium(isPremium, userId: userId);

    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('user_profiles').update({
        'is_premium': isPremium,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Premium durumu güncellenemedi: $e');
    }
  }

  // Profil Adını Güncelle
  static Future<({bool success, String? error})> updateProfileName({
    required String fullName,
    required String userId,
  }) async {
    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('user_profiles').update({
        'full_name': fullName.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Profil güncellenemedi: $e');
    }
  }

  // Aylık Bütçeyi Buluta Kaydet
  static Future<({bool success, String? error})> updateMonthlyBudget(
    double budget,
    String userId,
  ) async {
    await StorageService.setMonthlyBudget(budget, userId: userId);

    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('user_profiles').update({
        'monthly_budget': budget,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Bütçe güncellenemedi: $e');
    }
  }

  // Tasarruf / Satın Alma Hedeflerini Getir
  static Future<List<SavingsGoal>> fetchSavingsGoals(String userId) async {
    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return await StorageService.loadSavingsGoals(userId: userId);
    }

    try {
      final List<dynamic> response = await SupabaseConfig.client
          .from('savings_goals')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final remoteGoals = response.map((data) {
        final map = data as Map<String, dynamic>;
        return SavingsGoal(
          id: map['id'] as String,
          title: (map['title'] as String?) ?? '',
          goalType: SavingsGoalType.values.firstWhere(
            (e) => e.name == map['goal_type'],
            orElse: () => SavingsGoalType.saveMoney,
          ),
          targetAmount: (map['target_amount'] as num).toDouble(),
          currentAmount: ((map['current_amount'] as num?) ?? 0).toDouble(),
          targetDate: map['target_date'] != null
              ? DateTime.parse(map['target_date'] as String)
              : DateTime.now().add(const Duration(days: 180)),
          iconName: (map['icon_name'] as String?) ?? 'savings',
        );
      }).toList();

      if (remoteGoals.isNotEmpty) {
        await StorageService.saveSavingsGoals(remoteGoals, userId: userId);
        return remoteGoals;
      }

      final localGoals = await StorageService.loadSavingsGoals(userId: userId);
      if (localGoals.isNotEmpty) {
        for (final g in localGoals) {
          await upsertSavingsGoal(g, userId);
        }
      }
      return localGoals;
    } catch (_) {
      return await StorageService.loadSavingsGoals(userId: userId);
    }
  }

  // Hedef Ekle veya Güncelle (Birikim Miktarı Dahil)
  static Future<({bool success, String? error})> upsertSavingsGoal(
    SavingsGoal goal,
    String userId,
  ) async {
    final current = await StorageService.loadSavingsGoals(userId: userId);
    final idx = current.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      current[idx] = goal;
    } else {
      current.insert(0, goal);
    }
    await StorageService.saveSavingsGoals(current, userId: userId);

    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client.from('savings_goals').upsert({
        'id': goal.id,
        'user_id': userId,
        'title': goal.title,
        'goal_type': goal.goalType.name,
        'target_amount': goal.targetAmount,
        'current_amount': goal.currentAmount,
        'target_date': goal.targetDate.toIso8601String(),
        'icon_name': goal.iconName,
      });
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      // Eski tabloda goal_type kolonu yoksa goal_type olmadan tekrar dene
      if (e.code == '42703') {
        try {
          await SupabaseConfig.client.from('savings_goals').upsert({
            'id': goal.id,
            'user_id': userId,
            'title': goal.title,
            'target_amount': goal.targetAmount,
            'current_amount': goal.currentAmount,
            'target_date': goal.targetDate.toIso8601String(),
            'icon_name': goal.iconName,
          });
          return (success: true, error: null);
        } on PostgrestException catch (e2) {
          return (success: false, error: _translateError(e2));
        }
      }
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Hedef kaydedilemedi: $e');
    }
  }

  // Hedef Sil
  static Future<({bool success, String? error})> deleteSavingsGoal(
    String goalId,
    String userId,
  ) async {
    final current = await StorageService.loadSavingsGoals(userId: userId);
    current.removeWhere((g) => g.id == goalId);
    await StorageService.saveSavingsGoals(current, userId: userId);

    if (!SupabaseConfig.isInitialized || userId.isEmpty) {
      return (success: false, error: 'Supabase bağlantısı aktif değil.');
    }

    try {
      await SupabaseConfig.client
          .from('savings_goals')
          .delete()
          .eq('id', goalId)
          .eq('user_id', userId);
      return (success: true, error: null);
    } on PostgrestException catch (e) {
      return (success: false, error: _translateError(e));
    } catch (e) {
      return (success: false, error: 'Hedef silinemedi: $e');
    }
  }

  static String _translateError(PostgrestException e) {
    if (e.code == '42501') {
      return 'Supabase RLS izin engeli (42501). Lütfen supabase_schema.sql dosyasını Supabase SQL Editor\'de çalıştırın.';
    }
    if (e.code == '22P02' || e.code == '23503') {
      return 'Supabase tablo kolon/bağlantı uyumsuzluğu (${e.code}). Lütfen güncel supabase_schema.sql dosyasını SQL Editor\'de çalıştırın.';
    }
    if (e.code == '42P01') {
      return 'Supabase tabloları henüz oluşturulmamış (42P01). Lütfen supabase_schema.sql dosyasını SQL Editor\'de çalıştırın.';
    }
    return 'Supabase hatası (${e.code ?? ""}): ${e.message}';
  }
}
