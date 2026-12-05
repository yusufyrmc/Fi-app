import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense_item.dart';
import '../models/savings_goal.dart';

class StorageService {
  static const String _keyExpenses = 'fisapp_expenses_v1';
  static const String _keyMonthlyBudget = 'fisapp_monthly_budget_v1';
  static const String _keyMonthlySalary = 'fisapp_monthly_salary_v1';
  static const String _keyIsPremium = 'fisapp_is_premium_v1';
  static const String _keySavingsGoals = 'fisapp_savings_goals_v1';

  static String _expensesKey(String? userId) {
    if (userId == null || userId.isEmpty) return _keyExpenses;
    return '${_keyExpenses}_$userId';
  }

  static String _budgetKey(String? userId) {
    if (userId == null || userId.isEmpty) return _keyMonthlyBudget;
    return '${_keyMonthlyBudget}_$userId';
  }

  static String _salaryKey(String? userId) {
    if (userId == null || userId.isEmpty) return _keyMonthlySalary;
    return '${_keyMonthlySalary}_$userId';
  }

  static String _premiumKey(String? userId) {
    if (userId == null || userId.isEmpty) return _keyIsPremium;
    return '${_keyIsPremium}_$userId';
  }

  static String _goalsKey(String? userId) {
    if (userId == null || userId.isEmpty) return _keySavingsGoals;
    return '${_keySavingsGoals}_$userId';
  }

  // Harcamaları Kaydet
  static Future<bool> saveExpenses(List<ExpenseItem> items, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((e) => e.toJson()).toList();
    return await prefs.setString(_expensesKey(userId), jsonEncode(jsonList));
  }

  // Harcamaları Yükle
  static Future<List<ExpenseItem>> loadExpenses({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_expensesKey(userId));
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((item) => ExpenseItem.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Harcamaları yükleme hatası: $e');
      return [];
    }
  }

  // Tek Harcama Ekle
  static Future<List<ExpenseItem>> addExpense(ExpenseItem item, {String? userId}) async {
    final current = await loadExpenses(userId: userId);
    current.removeWhere((e) => e.id == item.id);
    current.insert(0, item);
    await saveExpenses(current, userId: userId);
    return current;
  }

  // Harcama Sil
  static Future<List<ExpenseItem>> deleteExpense(String id, {String? userId}) async {
    final current = await loadExpenses(userId: userId);
    current.removeWhere((item) => item.id == id);
    await saveExpenses(current, userId: userId);
    return current;
  }

  // Aylık Bütçe Hedefini Al (Varsayılan 25.000 TL)
  static Future<double> getMonthlyBudget({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_budgetKey(userId)) ?? prefs.getDouble(_keyMonthlyBudget) ?? 25000.0;
  }

  // Aylık Bütçe Hedefini Kaydet
  static Future<bool> setMonthlyBudget(double budget, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setDouble(_budgetKey(userId), budget);
  }

  // Aylık Maaş Tutarını Al
  static Future<double> getMonthlySalary({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_salaryKey(userId)) ?? 0.0;
  }

  // Aylık Maaş Tutarını Kaydet
  static Future<bool> setMonthlySalary(double salary, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setDouble(_salaryKey(userId), salary);
  }

  // Premium Üyelik Durumunu Al
  static Future<bool> getIsPremium({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_premiumKey(userId)) ?? false;
  }

  // Premium Üyelik Durumunu Kaydet
  static Future<bool> setIsPremium(bool isPremium, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_premiumKey(userId), isPremium);
  }

  // Tasarruf Hedeflerini Yükle
  static Future<List<SavingsGoal>> loadSavingsGoals({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_goalsKey(userId));
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((item) => SavingsGoal.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  // Tasarruf Hedeflerini Kaydet
  static Future<bool> saveSavingsGoals(List<SavingsGoal> goals, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = goals.map((e) => e.toJson()).toList();
    return await prefs.setString(_goalsKey(userId), jsonEncode(jsonList));
  }

  // Tüm Verileri Temizle
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyExpenses);
    await prefs.remove(_keyMonthlyBudget);
    await prefs.remove(_keySavingsGoals);
  }
}

void debugPrint(String message) {
  // ignore: avoid_print
  print(message);
}
