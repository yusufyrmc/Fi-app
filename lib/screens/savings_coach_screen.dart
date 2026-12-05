import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/expense_item.dart';
import '../models/savings_goal.dart';
import '../services/savings_coach_service.dart';
import '../services/supabase_db_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_charts.dart';
import '../widgets/savings_card.dart';

class SavingsCoachScreen extends StatefulWidget {
  final String userId;
  final List<ExpenseItem> expenses;
  final double monthlyBudget;
  final double monthlySalary;
  final bool isPremium;
  final Function(double) onBudgetChanged;
  final VoidCallback? onOpenSettings;

  const SavingsCoachScreen({
    super.key,
    this.userId = '',
    required this.expenses,
    required this.monthlyBudget,
    this.monthlySalary = 0.0,
    this.isPremium = false,
    required this.onBudgetChanged,
    this.onOpenSettings,
  });

  @override
  State<SavingsCoachScreen> createState() => _SavingsCoachScreenState();
}

class _SavingsCoachScreenState extends State<SavingsCoachScreen> {
  List<SavingsGoal> _goals = [];
  bool _isLoadingGoals = true;

  @override
  void initState() {
    super.initState();
    if (widget.isPremium) {
      _loadGoals();
    } else {
      _isLoadingGoals = false;
    }
  }

  @override
  void didUpdateWidget(covariant SavingsCoachScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isPremium && widget.isPremium) {
      setState(() => _isLoadingGoals = true);
      _loadGoals();
    }
  }

  Future<void> _loadGoals() async {
    final loaded = await SupabaseDbService.fetchSavingsGoals(widget.userId);
    if (!mounted) return;
    setState(() {
      _goals = loaded;
      _isLoadingGoals = false;
    });
  }

  Future<void> _saveGoal(SavingsGoal goal) async {
    setState(() {
      final idx = _goals.indexWhere((g) => g.id == goal.id);
      if (idx >= 0) {
        _goals[idx] = goal;
      } else {
        _goals.insert(0, goal);
      }
    });
    final res = await SupabaseDbService.upsertSavingsGoal(goal, widget.userId);
    if (!mounted) return;
    if (!res.success && res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Yerel kaydedildi ama bulut senkronizasyonu başarısız: ${res.error}'),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Future<void> _deleteGoal(SavingsGoal goal) async {
    setState(() {
      _goals.removeWhere((g) => g.id == goal.id);
    });
    await SupabaseDbService.deleteSavingsGoal(goal.id, widget.userId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${goal.title}" hedefi silindi.')),
    );
  }

  Future<void> _addContribution(SavingsGoal goal, double delta) async {
    final updatedAmount = (goal.currentAmount + delta).clamp(0.0, double.infinity);
    final updatedGoal = goal.copyWith(currentAmount: updatedAmount);
    await _saveGoal(updatedGoal);

    if (!mounted) return;
    if (updatedGoal.isCompleted && !goal.isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tebrikler! "${updatedGoal.title}" hedefinize ulaştınız!'),
          backgroundColor: AppTheme.financeEmerald,
        ),
      );
    }
  }

  void _showCustomContributionDialog(SavingsGoal goal) {
    final ctrl = TextEditingController();
    bool isSubtract = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: Text('${goal.title} - Birikim Güncelle'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mevcut birikim: ${goal.currentAmount.toStringAsFixed(0)} ₺ / ${goal.targetAmount.toStringAsFixed(0)} ₺',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Center(
                          child: Text(
                            'Para Ekle (+)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: !isSubtract ? Colors.white : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        selected: !isSubtract,
                        checkmarkColor: Colors.white,
                        selectedColor: AppTheme.financeEmerald,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        onSelected: (_) => setModalState(() => isSubtract = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: Center(
                          child: Text(
                            'Çıkar (-)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSubtract ? Colors.white : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        selected: isSubtract,
                        checkmarkColor: Colors.white,
                        selectedColor: AppTheme.danger,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        onSelected: (_) => setModalState(() => isSubtract = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Tutar (TL)',
                    hintText: 'Örn: 2500',
                    prefixIcon: Icon(Icons.currency_lira),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSubtract ? AppTheme.danger : AppTheme.financeEmerald,
                ),
                onPressed: () async {
                  final val = double.tryParse(ctrl.text.trim().replaceAll(',', '.')) ?? 0.0;
                  if (val <= 0) return;
                  Navigator.pop(ctx);
                  await _addContribution(goal, isSubtract ? -val : val);
                },
                child: Text(isSubtract ? 'Çıkar' : 'Birikime Ekle'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showChangeBudgetDialog() {
    final controller = TextEditingController(text: widget.monthlyBudget.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Aylık Bütçe Belirle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Aylık harcama bütçenizi girin. Tasarruf önerileri ve bütçe takibi bu limite göre hesaplanır.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.currency_lira),
                  suffixText: 'TL',
                ),
              ),
              if (widget.onOpenSettings != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onOpenSettings!();
                  },
                  icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                  label: const Text('Ayarlardan Maaşımı Gir'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () {
                final newBudget =
                    double.tryParse(controller.text.replaceAll(',', '.')) ?? widget.monthlyBudget;
                widget.onBudgetChanged(newBudget);
                Navigator.pop(ctx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
  }

  void _showGoalEditorSheet({
    SavingsGoal? existingGoal,
    SavingsGoalType initialType = SavingsGoalType.buyItem,
    String? presetTitle,
    String? presetIcon,
  }) {
    SavingsGoalType selectedType = existingGoal?.goalType ?? initialType;
    String selectedIcon =
        existingGoal?.iconName ?? presetIcon ?? (selectedType == SavingsGoalType.buyItem ? 'directions_car' : 'savings');

    final titleCtrl = TextEditingController(text: existingGoal?.title ?? presetTitle ?? '');
    final targetCtrl = TextEditingController(
      text: existingGoal != null && existingGoal.targetAmount > 0
          ? existingGoal.targetAmount.toStringAsFixed(0)
          : '',
    );
    final currentCtrl = TextEditingController(
      text: existingGoal != null && existingGoal.currentAmount > 0
          ? existingGoal.currentAmount.toStringAsFixed(0)
          : '0',
    );

    final buyPresets = <({String label, String icon})>[
      (label: 'Araba', icon: 'directions_car'),
      (label: 'Telefon', icon: 'phone_iphone'),
      (label: 'Bilgisayar', icon: 'laptop'),
      (label: 'Ev / Peşinat', icon: 'home'),
      (label: 'Tatil', icon: 'flight'),
    ];

    final savePresets = <({String label, String icon})>[
      (label: 'Acil Durum Fonu', icon: 'security'),
      (label: 'Aylık Tasarruf', icon: 'savings'),
      (label: 'Yatırım Kumbarası', icon: 'savings'),
      (label: 'Eğitim Fonu', icon: 'school'),
    ];

    final iconChoices = <({String name, String label, IconData icon})>[
      (name: 'directions_car', label: 'Araba', icon: Icons.directions_car),
      (name: 'home', label: 'Ev', icon: Icons.home),
      (name: 'phone_iphone', label: 'Telefon', icon: Icons.phone_iphone),
      (name: 'laptop', label: 'Laptop', icon: Icons.laptop_mac),
      (name: 'flight', label: 'Tatil', icon: Icons.flight_takeoff),
      (name: 'savings', label: 'Kumbara', icon: Icons.savings),
      (name: 'security', label: 'Güvence', icon: Icons.security),
      (name: 'shopping_bag', label: 'Diğer', icon: Icons.shopping_bag),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final activePresets =
                selectedType == SavingsGoalType.buyItem ? buyPresets : savePresets;

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      existingGoal == null
                          ? 'Yeni Birikim / Hedef Oluştur'
                          : 'Hedefi Düzenle',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Bir ürün satın almak için mi yoksa genel tasarruf yapmak için mi biriktiriyorsunuz?',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 14),

                    // Amaç Seçimi (2 Büyük Seçenek)
                    Row(
                      children: [
                        Expanded(
                          child: _goalTypeCard(
                            title: 'Bir Şey Almak İçin',
                            subtitle: 'Araba, telefon, ev vb.',
                            icon: Icons.shopping_bag_outlined,
                            isSelected: selectedType == SavingsGoalType.buyItem,
                            activeColor: AppTheme.financeBlue,
                            onTap: () {
                              setModalState(() {
                                selectedType = SavingsGoalType.buyItem;
                                if (selectedIcon == 'savings' || selectedIcon == 'security') {
                                  selectedIcon = 'directions_car';
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _goalTypeCard(
                            title: 'Tasarruf Etmek İçin',
                            subtitle: 'Kumbara, acil fon',
                            icon: Icons.savings_outlined,
                            isSelected: selectedType == SavingsGoalType.saveMoney,
                            activeColor: AppTheme.financeEmerald,
                            onTap: () {
                              setModalState(() {
                                selectedType = SavingsGoalType.saveMoney;
                                selectedIcon = 'savings';
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Hızlı Hazır Seçenekler
                    Text(
                      selectedType == SavingsGoalType.buyItem
                          ? 'Hızlı Seçim (Ne Alacaksınız?):'
                          : 'Hızlı Tasarruf Seçenekleri:',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: activePresets.map((p) {
                        final primary = Theme.of(context).colorScheme.primary;
                        return ActionChip(
                          avatar: Icon(SavingsGoal.iconFromName(p.icon), size: 15, color: primary),
                          label: Text(
                            p.label,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primary),
                          ),
                          backgroundColor: primary.withValues(alpha: 0.12),
                          side: BorderSide(color: primary.withValues(alpha: 0.28)),
                          onPressed: () {
                            setModalState(() {
                              titleCtrl.text = p.label;
                              selectedIcon = p.icon;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Hedef Adı
                    TextField(
                      controller: titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: selectedType == SavingsGoalType.buyItem
                            ? 'Almak İstediğiniz Şey (Örn: Araba)'
                            : 'Tasarruf Hedefi Adı (Örn: Acil Durum Fonu)',
                        hintText: selectedType == SavingsGoalType.buyItem
                            ? 'Örn: Araba, Telefon, Ev'
                            : 'Örn: Kenara Para Koyma',
                        prefixIcon: Icon(SavingsGoal.iconFromName(selectedIcon)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Hedef Fiyat / Tutar & Başlangıç Birikimi
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: targetCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: selectedType == SavingsGoalType.buyItem
                                  ? 'Fiyat / Hedef (₺)'
                                  : 'Hedef Tutar (₺)',
                              hintText: 'Örn: 750000',
                              prefixIcon: const Icon(Icons.flag_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: currentCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Mevcut Birikim (₺)',
                              hintText: '0',
                              prefixIcon: Icon(Icons.savings_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Simge Seçici
                    const Text('Simge Seçin:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: iconChoices.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final item = iconChoices[idx];
                          final isSel = selectedIcon == item.name;
                          return InkWell(
                            onTap: () => setModalState(() => selectedIcon = item.name),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: isSel ? AppTheme.financeBlue.withValues(alpha: 0.14) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSel ? AppTheme.financeBlue : AppTheme.borderLight,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(item.icon, size: 18, color: isSel ? AppTheme.financeBlue : Colors.grey),
                                  const SizedBox(width: 6),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(
                          existingGoal == null ? 'Hedefi Oluştur ve Başla' : 'Değişiklikleri Kaydet',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.financeEmerald,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          final target = double.tryParse(targetCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
                          final current = double.tryParse(currentCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Lütfen hedef adını yazın (örn: Araba).'),
                                backgroundColor: AppTheme.danger,
                              ),
                            );
                            return;
                          }
                          if (target <= 0) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Lütfen geçerli bir hedef fiyat/tutar girin.'),
                                backgroundColor: AppTheme.danger,
                              ),
                            );
                            return;
                          }

                          final goal = SavingsGoal(
                            id: existingGoal?.id ?? const Uuid().v4(),
                            title: title,
                            goalType: selectedType,
                            targetAmount: target,
                            currentAmount: current < 0 ? 0 : current,
                            targetDate: existingGoal?.targetDate ??
                                DateTime.now().add(const Duration(days: 180)),
                            iconName: selectedIcon,
                          );

                          Navigator.pop(ctx);
                          await _saveGoal(goal);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPremium) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tasarruf & Hedefler'),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.45), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.workspace_premium, color: Colors.white, size: 42),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Bu Bölüm Premium Üyelere Özeldir',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tasarruf koçu, hedef belirleme ve akıllı kısıntı önerilerini açmak için FişApp Premium üyeliğine geçin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _lockedFeatureItem('Araba, telefon, ev gibi satın alma hedefleri oluşturun'),
                  _lockedFeatureItem('Tasarruf kumbarası ile birikim ve süre tahmini alın'),
                  _lockedFeatureItem('Harcamalarınıza göre "Nerelerden Kısabilirsiniz?" analizini görün'),
                  _lockedFeatureItem('Maaşınıza göre canlı bütçe takibi yapın'),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.workspace_premium),
                      label: const Text(
                        'Premium\'a Geç (Ayarlar)',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: widget.onOpenSettings,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final analysis = SavingsCoachService.analyzeExpenses(
      allExpenses: widget.expenses,
      monthlyBudget: widget.monthlyBudget,
      goals: _goals,
    );

    final totalSavedInGoals = _goals.fold(0.0, (sum, g) => sum + g.currentAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasarruf & Hedefler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Bütçeyi Düzenle',
            onPressed: _showChangeBudgetDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TASARRUF & BİRİKİM HERO KARTI
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF10B981)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'Akıllı Tasarruf Özeti',
                            style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      if (_goals.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Biriken: ${totalSavedInGoals.toStringAsFixed(0)} ₺',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aylık ${analysis.potentialMonthlySavings.toStringAsFixed(0)} TL Tasarruf Potansiyeli',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    analysis.spendingVelocityStatus,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 2. BÜTÇE TAKİBİ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bütçe Takibi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: widget.onOpenSettings ?? _showChangeBudgetDialog,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: Text(
                    widget.monthlySalary > 0 ? 'Maaş / Bütçe Ayarla' : 'Maaş & Bütçe Ekle',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            BudgetProgressBar(
              totalSpent: analysis.totalMonthlyExpense,
              monthlyBudget: widget.monthlyBudget,
              monthlySalary: widget.monthlySalary,
              onTap: widget.onOpenSettings ?? _showChangeBudgetDialog,
            ),
            const SizedBox(height: 22),

            // 3. BİRİKİM & SATIN ALMA HEDEFLERİ (NE İÇİN BİRİKTİRİYORSUNUZ?)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Birikim & Hedefleriniz',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: () => _showGoalEditorSheet(),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Hedef Ekle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.financeBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // İki Net Amaç Butonu (Bir Şey Almak İçin / Tasarruf Etmek İçin)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _showGoalEditorSheet(initialType: SavingsGoalType.buyItem),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.directions_car, color: Theme.of(context).colorScheme.primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bir Şey Alacağım',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const Text(
                                  'Araba, telefon vb.',
                                  style: TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _showGoalEditorSheet(initialType: SavingsGoalType.saveMoney),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.financeEmerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.financeEmerald.withValues(alpha: 0.35)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.savings, color: AppTheme.financeEmerald, size: 22),
                          SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tasarruf Edeceğim',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.financeEmerald),
                                ),
                                Text(
                                  'Kenara para at',
                                  style: TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_isLoadingGoals)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_goals.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  children: [
                    Icon(Icons.flag_outlined, size: 36, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    const Text(
                      'Henüz bir birikim hedefiniz yok',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Almak istediğiniz bir ürünü (örn: Araba) ve fiyatını yazın ya da tasarruf kumbarası oluşturun.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ..._goals.map((goal) {
                return _buildGoalCard(goal, analysis.potentialMonthlySavings);
              }),

            const SizedBox(height: 22),

            // 4. NERELERDEN KISABİLİRSİNİZ?
            const Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 20, color: Color(0xFFF59E0B)),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nerelerden Kısabilirsiniz?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Harcamalarınıza göre kısabileceğiniz alanlar ve tasarruf miktarları',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...analysis.generatedAdvices.map((advice) {
              return SavingsCard(advice: advice);
            }),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _lockedFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 18, color: AppTheme.financeEmerald),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(SavingsGoal goal, double monthlySavingsRate) {
    final isBuy = goal.goalType == SavingsGoalType.buyItem;
    final accent = isBuy ? AppTheme.financeBlue : AppTheme.financeEmerald;
    final pct = (goal.progress * 100).toStringAsFixed(0);
    final monthsNeeded = monthlySavingsRate > 0
        ? (goal.remainingAmount / monthlySavingsRate).ceil()
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: goal.isCompleted
              ? AppTheme.financeEmerald.withValues(alpha: 0.6)
              : accent.withValues(alpha: 0.25),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(goal.iconData, color: accent, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        goal.goalType.displayName,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: accent),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'edit') {
                    _showGoalEditorSheet(existingGoal: goal);
                  } else if (val == 'delete') {
                    _deleteGoal(goal);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Düzenle'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Sil', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Biriken: ${goal.currentAmount.toStringAsFixed(0)} ₺',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accent),
              ),
              Text(
                'Hedef: ${goal.targetAmount.toStringAsFixed(0)} ₺ (%$pct)',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 10,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                goal.isCompleted ? AppTheme.financeEmerald : accent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            goal.isCompleted
                ? 'Tebrikler! Hedefinize ulaştınız!'
                : 'Kalan: ${goal.remainingAmount.toStringAsFixed(0)} ₺${monthsNeeded > 0 ? " • Aylık ${monthlySavingsRate.toStringAsFixed(0)} ₺ tasarrufla ~$monthsNeeded ayda tamamlanır" : ""}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: goal.isCompleted ? AppTheme.financeEmerald : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),

          // Hızlı Birikim Ekleme Butonları
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _quickDepositChip('+500 ₺', () => _addContribution(goal, 500), accent),
              _quickDepositChip('+1.000 ₺', () => _addContribution(goal, 1000), accent),
              _quickDepositChip('+5.000 ₺', () => _addContribution(goal, 5000), accent),
              ActionChip(
                avatar: Icon(Icons.add_circle_outline, size: 15, color: accent),
                label: Text('Tutar Gir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent)),
                backgroundColor: accent.withValues(alpha: 0.1),
                side: BorderSide(color: accent.withValues(alpha: 0.25)),
                onPressed: () => _showCustomContributionDialog(goal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickDepositChip(String label, VoidCallback onTap, Color color) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide(color: color.withValues(alpha: 0.25)),
      onPressed: onTap,
    );
  }

  Widget _goalTypeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? activeColor : AppTheme.borderLight,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: isSelected ? activeColor : Colors.grey, size: 22),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? activeColor : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
