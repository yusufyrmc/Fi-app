import 'package:flutter/material.dart';
import '../models/expense_item.dart';
import '../models/user_model.dart';
import '../services/analytics_service.dart';
import '../services/supabase_auth_service.dart';
import '../services/supabase_db_service.dart';
import '../services/mock_data_service.dart';
import '../services/savings_coach_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_charts.dart';
import '../widgets/expense_card.dart';
import 'analytics_screen.dart';
import 'manual_expense_screen.dart';
import 'receipt_history_screen.dart';
import 'receipt_scanner_screen.dart';
import 'savings_coach_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  late UserModel _currentUser;
  List<ExpenseItem> _expenses = [];
  double _monthlyBudget = 25000.0;
  double _monthlySalary = 0.0;
  bool _isPremium = false;
  bool _isLoading = true;
  String? _cloudError;
  PeriodType _selectedPeriod = PeriodType.monthly;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final result = await SupabaseDbService.fetchExpenses(_currentUser.id);
    final profileSettings = await SupabaseDbService.fetchProfileSettings(_currentUser.id);

    if (!mounted) return;
    setState(() {
      _expenses = result.items;
      _monthlyBudget = profileSettings.monthlyBudget;
      _monthlySalary = profileSettings.monthlySalary;
      _isPremium = profileSettings.isPremium;
      _cloudError = result.error;
      _isLoading = false;
    });

    // Sadece demo hesabında başlangıçta örnek veri yoksa otomatik doldur
    if (result.items.isEmpty && _currentUser.id == 'demo-user-1') {
      await _loadMockExpenses();
    }
  }

  Future<void> _loadMockExpenses() async {
    final mockList = MockDataService.generateMockExpenses();
    await StorageService.saveExpenses(mockList, userId: widget.user.id);
    if (!mounted) return;
    setState(() {
      _expenses = mockList;
    });
    if (widget.user.id.isNotEmpty) {
      final syncRes = await SupabaseDbService.syncLocalExpensesToCloud(mockList, widget.user.id);
      if (mounted) {
        setState(() {
          _cloudError = syncRes.error;
        });
      }
    }
  }

  Future<void> _syncNow() async {
    final syncRes = await SupabaseDbService.syncLocalExpensesToCloud(_expenses, widget.user.id);
    if (!mounted) return;
    setState(() {
      _cloudError = syncRes.error;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          syncRes.success
              ? 'Tüm veriler Supabase bulutuna senkronize edildi!'
              : (syncRes.error ?? 'Senkronizasyon başarısız.'),
        ),
        backgroundColor: syncRes.success ? AppTheme.financeEmerald : AppTheme.danger,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _onExpenseAdded(ExpenseItem item) async {
    setState(() {
      _expenses.insert(0, item);
    });
    final res = await SupabaseDbService.insertExpense(item, widget.user.id);
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
    if (!res.cloudSynced && res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Yerel kaydedildi ama Supabase\'e yazılamadı: ${res.error}'),
          backgroundColor: AppTheme.danger,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _onExpenseDeleted(String id) async {
    setState(() {
      _expenses.removeWhere((item) => item.id == id);
    });
    final res = await SupabaseDbService.deleteExpense(id, widget.user.id);
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.cloudSynced
              ? 'Harcama kaydı Supabase\'den ve cihazdan silindi.'
              : 'Harcama cihazdan silindi (${res.error ?? "bulut senkronizasyonu bekliyor"}).',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onBudgetChanged(double newBudget) async {
    setState(() {
      _monthlyBudget = newBudget;
    });
    final res = await SupabaseDbService.updateMonthlyBudget(newBudget, _currentUser.id);
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
  }

  Future<void> _onSalaryAndBudgetChanged(double salary, double budget) async {
    setState(() {
      _monthlySalary = salary;
      _monthlyBudget = budget;
    });
    final res = await SupabaseDbService.updateSalaryAndBudget(
      salary: salary,
      budget: budget,
      userId: _currentUser.id,
    );
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
  }

  Future<void> _onPremiumChanged(bool isPremium) async {
    setState(() {
      _isPremium = isPremium;
    });
    final res = await SupabaseDbService.updatePremiumStatus(
      isPremium: isPremium,
      userId: _currentUser.id,
    );
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
  }

  Future<void> _onProfileNameChanged(String newName) async {
    final updated = await SupabaseAuthService.updateCachedUserName(_currentUser, newName);
    if (!mounted) return;
    setState(() {
      _currentUser = updated;
    });
    final res = await SupabaseDbService.updateProfileName(
      fullName: newName,
      userId: _currentUser.id,
    );
    if (!mounted) return;
    setState(() {
      _cloudError = res.error;
    });
  }

  Future<void> _handleLogout() async {
    await SupabaseAuthService.signOut();
    widget.onLogout();
  }

  // Hızlı Ekleme Menüsü
  void _openAddOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const Text(
                'Yeni Gider Ekle',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.financeEmerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt, color: AppTheme.financeEmerald),
                ),
                title: const Text('Kamerayla Fiş Çek & Oku', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Fişteki tutar, mağaza ve tarih anında taranır.'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReceiptScannerScreen(onReceiptSaved: _onExpenseAdded),
                    ),
                  );
                },
              ),
              const Divider(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.financeBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.edit_note, color: AppTheme.financeBlue),
                ),
                title: const Text('İsteğe Bağlı Elle Tutar Gir', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Tutar, kategori, açıklama ve ödeme türünü kendiniz belirleyin.'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ManualExpenseScreen(onExpenseAdded: _onExpenseAdded),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.financeBlue)),
      );
    }

    final pages = [
      _buildDashboardView(),
      AnalyticsScreen(
        expenses: _expenses,
        onDeleteExpense: _onExpenseDeleted,
      ),
      ReceiptScannerScreen(onReceiptSaved: _onExpenseAdded),
      SavingsCoachScreen(
        userId: _currentUser.id,
        expenses: _expenses,
        monthlyBudget: _monthlyBudget,
        monthlySalary: _monthlySalary,
        isPremium: _isPremium,
        onBudgetChanged: _onBudgetChanged,
        onOpenSettings: () => setState(() => _currentIndex = 5),
      ),
      ReceiptHistoryScreen(
        expenses: _expenses,
        onDeleteExpense: _onExpenseDeleted,
        onAddExpense: _openAddOptions,
      ),
      SettingsScreen(
        user: _currentUser,
        expenses: _expenses,
        monthlySalary: _monthlySalary,
        monthlyBudget: _monthlyBudget,
        isPremium: _isPremium,
        onSalaryAndBudgetChanged: _onSalaryAndBudgetChanged,
        onPremiumChanged: _onPremiumChanged,
        onProfileNameChanged: _onProfileNameChanged,
        onLogout: _handleLogout,
      ),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddOptions,
              backgroundColor: AppTheme.financeBlue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Harcama Ekle', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppTheme.financeBlue),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights, color: AppTheme.financeBlue),
            label: 'Giderler',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt, color: AppTheme.financeEmerald),
            label: 'Fiş Tara',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings, color: AppTheme.financeEmerald),
            label: 'Tasarruf',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: AppTheme.financeBlue),
            label: 'Geçmiş',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: AppTheme.financeBlue),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }

  // Modern FişApp Dashboard Ana Paneli
  Widget _buildDashboardView() {
    final dailySummary = AnalyticsService.calculateSummary(_expenses, PeriodType.daily);
    final weeklySummary = AnalyticsService.calculateSummary(_expenses, PeriodType.weekly);
    final monthlySummary = AnalyticsService.calculateSummary(_expenses, PeriodType.monthly);

    final currentSummary = _selectedPeriod == PeriodType.daily
        ? dailySummary
        : (_selectedPeriod == PeriodType.weekly ? weeklySummary : monthlySummary);

    final analysis = SavingsCoachService.analyzeExpenses(
      allExpenses: _expenses,
      monthlyBudget: _monthlyBudget,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppTheme.blueGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.receipt_long, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 8),
            const Row(
              children: [
                Text(
                  'Fiş',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppTheme.financeBlue),
                ),
                Text(
                  'App',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppTheme.financeEmerald),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Kullanıcı Karşılama Rozeti & Çıkış Menüsü
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.financeBlue.withValues(alpha: 0.15),
                    child: Text(
                      _currentUser.initials,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.financeBlue),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _currentUser.name.split(' ').first,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const Icon(Icons.keyboard_arrow_down, size: 16),
                ],
              ),
            ),
            onSelected: (val) async {
              if (val == 'settings') {
                setState(() => _currentIndex = 5);
              } else if (val == 'mock') {
                await _loadMockExpenses();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Örnek Türk fişleri yüklendi!')),
                  );
                }
              } else if (val == 'logout') {
                await _handleLogout();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text(
                  _currentUser.email,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Profil & Maaş Ayarları'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'mock',
                child: Row(
                  children: [
                    Icon(Icons.refresh, size: 18),
                    SizedBox(width: 8),
                    Text('Örnek Verileri Yenile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Çıkış Yap', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitialData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Karşılama ve Finansal Durum Başlığı
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Merhaba, ${_currentUser.name} 👋',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Giderlerinizi kontrol altında tutun ve tasarruf edin.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_cloudError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.danger.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: AppTheme.danger, size: 18),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Supabase Bulut Kaydı Engellendi',
                              style: TextStyle(
                                color: AppTheme.danger,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _syncNow,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Tekrar Dene', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _cloudError!,
                        style: const TextStyle(fontSize: 11, color: AppTheme.danger),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 2. TEK BAKIŞTA GİDER ÖZETİ (GÜNLÜK, HAFTALIK, AYLIK 3'LÜ KPI KARTLARI)
              Row(
                children: [
                  // Günlük Kart
                  Expanded(
                    child: _buildPeriodKpiCard(
                      title: 'Bugün',
                      amount: dailySummary.totalExpense,
                      count: dailySummary.itemCount,
                      icon: Icons.today,
                      isSelected: _selectedPeriod == PeriodType.daily,
                      activeColor: AppTheme.financeBlue,
                      onTap: () => setState(() => _selectedPeriod = PeriodType.daily),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Haftalık Kart
                  Expanded(
                    child: _buildPeriodKpiCard(
                      title: 'Bu Hafta',
                      amount: weeklySummary.totalExpense,
                      count: weeklySummary.itemCount,
                      icon: Icons.calendar_view_week,
                      isSelected: _selectedPeriod == PeriodType.weekly,
                      activeColor: AppTheme.financeBlue,
                      onTap: () => setState(() => _selectedPeriod = PeriodType.weekly),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Aylık Kart
                  Expanded(
                    child: _buildPeriodKpiCard(
                      title: 'Bu Ay',
                      amount: monthlySummary.totalExpense,
                      count: monthlySummary.itemCount,
                      icon: Icons.calendar_month,
                      isSelected: _selectedPeriod == PeriodType.monthly,
                      activeColor: AppTheme.financeEmerald,
                      onTap: () => setState(() => _selectedPeriod = PeriodType.monthly),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. SEÇİLEN PERİYOT BÜYÜK FİNANS HERO KARTI (Finans Mavisi & Yeşili)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.financeBlue.withValues(alpha: 0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_selectedPeriod.displayName.toUpperCase()} GİDER ÖZETİ',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${currentSummary.itemCount} İşlem Kaydı',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${currentSummary.totalExpense.toStringAsFixed(2)} ₺',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Günlük Hız: ${currentSummary.dailyAverage.toStringAsFixed(0)} ₺/gün',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                          Row(
                            children: [
                              Icon(
                                currentSummary.isSpendingIncreased ? Icons.arrow_upward : Icons.arrow_downward,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '%${currentSummary.changePercentage.abs().toStringAsFixed(0)} ${currentSummary.isSpendingIncreased ? 'artış' : 'tasarruf'}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. AYLIK BÜTÇE & MAAŞ İLERLEME GÖSTERGESİ
              BudgetProgressBar(
                totalSpent: monthlySummary.totalExpense,
                monthlyBudget: _monthlyBudget,
                monthlySalary: _monthlySalary,
                onTap: () => setState(() => _currentIndex = 5),
              ),
              if (_monthlySalary <= 0) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(() => _currentIndex = 5),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Maaşınızı ekleyin, bütçe takibiniz otomatik hesaplansın',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 13, color: Theme.of(context).colorScheme.primary),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // 5. YAPAY ZEKA TASARRUF KOÇU VAAT BANNERI
              InkWell(
                onTap: () => setState(() => _currentIndex = 3),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.financeEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.financeEmerald.withValues(alpha: 0.4), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.financeEmerald,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.financeEmerald.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.savings, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Text(
                                  'Yapay Zeka Tasarruf Vaadi',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.financeEmerald,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.auto_awesome, size: 12, color: AppTheme.financeEmerald),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Ayda ${analysis.potentialMonthlySavings.toStringAsFixed(0)} TL Tasarruf Edin!',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Giderlerinize göre şuradan kısabilirsiniz 👉',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.financeEmerald),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 6. HIZLI EYLEM BUTONLARI (Kamerayla Fiş Tara / Elle Gir)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.camera_alt, size: 18),
                      label: const Text('Fiş Tara'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.financeBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReceiptScannerScreen(onReceiptSaved: _onExpenseAdded),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit_note, size: 18, color: AppTheme.financeBlue),
                      label: const Text('Elle Tutar Gir', style: TextStyle(color: AppTheme.financeBlue)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppTheme.financeBlue, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ManualExpenseScreen(onExpenseAdded: _onExpenseAdded),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 7. SON HARCAMALAR & FİŞLER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Son Fişler & Harcamalar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _currentIndex = 4),
                    child: const Text(
                      'Tümünü Gör',
                      style: TextStyle(color: AppTheme.financeBlue, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (_expenses.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Icon(Icons.receipt_long, size: 40, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        const Text('Henüz kaydedilmiş harcama yok.'),
                        TextButton(
                          onPressed: _loadMockExpenses,
                          child: const Text('Örnek Verileri Yükle'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._expenses.take(5).map((item) {
                  return ExpenseCard(
                    item: item,
                    onDelete: () => _onExpenseDeleted(item.id),
                  );
                }),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  // 3'lü Günlük, Haftalık, Aylık KPI Mini Kartı
  Widget _buildPeriodKpiCard({
    required String title,
    required double amount,
    required int count,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? activeColor : AppTheme.borderLight,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: isSelected ? activeColor : Colors.grey),
                const SizedBox(width: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? activeColor : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${amount.toStringAsFixed(0)} ₺',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: isSelected ? activeColor : Theme.of(context).colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              '$count fiş',
              style: TextStyle(
                fontSize: 10,
                color: isSelected
                    ? activeColor.withValues(alpha: 0.8)
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
