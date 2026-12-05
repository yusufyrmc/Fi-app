import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense_item.dart';
import '../models/user_model.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel user;
  final List<ExpenseItem> expenses;
  final double monthlySalary;
  final double monthlyBudget;
  final bool isPremium;
  final Future<void> Function(double salary, double budget) onSalaryAndBudgetChanged;
  final Future<void> Function(bool isPremium) onPremiumChanged;
  final Future<void> Function(String newName) onProfileNameChanged;
  final Future<void> Function() onLogout;

  const SettingsScreen({
    super.key,
    required this.user,
    required this.expenses,
    required this.monthlySalary,
    required this.monthlyBudget,
    required this.isPremium,
    required this.onSalaryAndBudgetChanged,
    required this.onPremiumChanged,
    required this.onProfileNameChanged,
    required this.onLogout,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _salaryController;
  int _budgetPercentage = 100; // Maaşın % kaçı harcama bütçesi olsun
  bool _isSavingSalary = false;
  bool _isUpdatingPremium = false;

  @override
  void initState() {
    super.initState();
    _salaryController = TextEditingController(
      text: widget.monthlySalary > 0 ? widget.monthlySalary.toStringAsFixed(0) : '',
    );
    _budgetPercentage = _inferPercentage(widget.monthlySalary, widget.monthlyBudget);
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.monthlySalary != widget.monthlySalary) {
      _salaryController.text =
          widget.monthlySalary > 0 ? widget.monthlySalary.toStringAsFixed(0) : '';
      _budgetPercentage = _inferPercentage(widget.monthlySalary, widget.monthlyBudget);
    }
  }

  int _inferPercentage(double salary, double budget) {
    if (salary <= 0) return 100;
    final ratio = ((budget / salary) * 100).round();
    for (final option in [70, 80, 90, 100]) {
      if ((ratio - option).abs() <= 2) return option;
    }
    return 100;
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  double get _enteredSalary =>
      double.tryParse(_salaryController.text.trim().replaceAll(',', '.')) ?? 0.0;

  double get _calculatedBudget {
    if (_enteredSalary <= 0) return widget.monthlyBudget;
    return (_enteredSalary * _budgetPercentage) / 100.0;
  }

  Future<void> _saveSalaryAndBudget() async {
    final salary = _enteredSalary;
    if (salary <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen geçerli bir aylık maaş tutarı girin.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSavingSalary = true);
    final budget = (salary * _budgetPercentage) / 100.0;
    await widget.onSalaryAndBudgetChanged(salary, budget);
    if (!mounted) return;
    setState(() => _isSavingSalary = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Maaş (${salary.toStringAsFixed(0)} ₺) ve bütçe (${budget.toStringAsFixed(0)} ₺) kaydedildi!',
        ),
        backgroundColor: AppTheme.financeEmerald,
      ),
    );
  }

  void _showEditNameDialog() {
    final nameCtrl = TextEditingController(text: widget.user.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ad Soyad Düzenle'),
        content: TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Ad Soyad',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              final clean = nameCtrl.text.trim();
              if (clean.length < 2) return;
              Navigator.pop(ctx);
              await widget.onProfileNameChanged(clean);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showPremiumSheet() {
    String selectedPlan = 'yearly';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.workspace_premium, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FişApp Premium',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Akıllı finans yönetiminde tüm sınırları kaldırın',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _premiumFeatureRow(Icons.auto_awesome, 'Sınırsız Yapay Zeka Fiş Tarama'),
                  _premiumFeatureRow(Icons.insights, 'Gelişmiş Maaş & Tasarruf Projeksiyonları'),
                  _premiumFeatureRow(Icons.cloud_done, 'Otomatik Bulut Yedekleme & Çoklu Cihaz'),
                  _premiumFeatureRow(Icons.file_download_outlined, 'Aylık Excel / PDF Gider Raporları'),
                  const SizedBox(height: 18),

                  // Plan Seçenekleri
                  Row(
                    children: [
                      Expanded(
                        child: _planCard(
                          title: 'Aylık Plan',
                          price: '79,90 ₺',
                          subtitle: 'Her ay yenilenir',
                          isSelected: selectedPlan == 'monthly',
                          onTap: () => setModalState(() => selectedPlan = 'monthly'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _planCard(
                          title: 'Yıllık Plan',
                          price: '599,90 ₺',
                          subtitle: '%37 Avantajlı',
                          isSelected: selectedPlan == 'yearly',
                          badge: 'Önerilen',
                          onTap: () => setModalState(() => selectedPlan = 'yearly'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.workspace_premium),
                      label: Text(
                        selectedPlan == 'yearly'
                            ? 'Yıllık Premium\'a Geç (599,90 ₺)'
                            : 'Aylık Premium\'a Geç (79,90 ₺)',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _isUpdatingPremium
                          ? null
                          : () async {
                              Navigator.pop(ctx);
                              setState(() => _isUpdatingPremium = true);
                              await widget.onPremiumChanged(true);
                              if (!mounted) return;
                              setState(() => _isUpdatingPremium = false);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Tebrikler! FişApp Premium üyeliğiniz aktif edildi.'),
                                  backgroundColor: AppTheme.financeEmerald,
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.logout, color: AppTheme.danger),
            SizedBox(width: 8),
            Text('Çıkış Yap'),
          ],
        ),
        content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthlySummary = AnalyticsService.calculateSummary(widget.expenses, PeriodType.monthly);
    final totalAllTime = widget.expenses.fold(0.0, (sum, e) => sum + e.amount);
    final createdDateStr = DateFormat('dd.MM.yyyy').format(widget.user.createdAt);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar & Profil'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. KULLANICI PROFİL KARTI
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: widget.isPremium
                    ? const LinearGradient(
                        colors: [Color(0xFF1E3A8A), Color(0xFFD97706)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : AppTheme.heroGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.financeBlue.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    child: Text(
                      widget.user.initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.user.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: _showEditNameDialog,
                              child: Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.user.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: widget.isPremium
                                ? const Color(0xFFFBBF24)
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.isPremium ? Icons.workspace_premium : Icons.person,
                                size: 13,
                                color: widget.isPremium ? AppTheme.financeNavy : Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.isPremium ? 'FişApp Premium Üye' : 'Standart Üye',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: widget.isPremium ? AppTheme.financeNavy : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. AYLIK MAAŞ & BÜTÇE AYARLAMA
            const Text(
              'Maaş & Bütçe Ayarları',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.financeEmerald.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.account_balance_wallet, color: AppTheme.financeEmerald, size: 20),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aylık Maaşınızı Girin',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              'Bütçe takibiniz ve tasarruf hedefleriniz maaşınıza göre otomatik hesaplanır.',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _salaryController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.financeBlue,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Aylık Net Maaş (TL)',
                      hintText: 'Örn: 45000',
                      prefixIcon: Icon(Icons.currency_lira, color: AppTheme.financeBlue),
                      suffixText: '₺',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  // Hızlı Maaş Seçenekleri
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [22104, 35000, 50000, 75000, 100000].map((val) {
                      final primary = Theme.of(context).colorScheme.primary;
                      final isMatched = _enteredSalary.round() == val;
                      return ActionChip(
                        label: Text(
                          '$val ₺',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isMatched ? Colors.white : primary,
                          ),
                        ),
                        backgroundColor: isMatched ? primary : primary.withValues(alpha: 0.12),
                        side: BorderSide(color: primary.withValues(alpha: isMatched ? 1.0 : 0.35)),
                        onPressed: () {
                          _salaryController.text = val.toString();
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Maaşın Bütçe Olarak Ayrılacak Oranı:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [100, 90, 80, 70].map((pct) {
                      final isSelected = _budgetPercentage == pct;
                      final label = pct == 100 ? '%100 (Tamamı)' : '%$pct (${100 - pct}% Tasarruf)';
                      return ChoiceChip(
                        label: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        selected: isSelected,
                        checkmarkColor: Colors.white,
                        selectedColor: AppTheme.financeEmerald,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        side: BorderSide(
                          color: isSelected
                              ? AppTheme.financeEmerald
                              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.15),
                        ),
                        onSelected: (_) => setState(() => _budgetPercentage = pct),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.financeEmerald.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.financeEmerald.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Uygulanacak Aylık Bütçe:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${_calculatedBudget.toStringAsFixed(0)} ₺',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.financeEmerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: _isSavingSalary
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Maaşı Kaydet ve Bütçeyi Güncelle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.financeEmerald,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isSavingSalary ? null : _saveSalaryAndBudget,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3. PREMİUM GEÇİŞ KARTI
            const Text(
              'Üyelik & Premium',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: widget.isPremium
                    ? AppTheme.financeEmerald.withValues(alpha: 0.12)
                    : const Color(0xFFF59E0B).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: widget.isPremium
                      ? AppTheme.financeEmerald.withValues(alpha: 0.45)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.workspace_premium,
                        color: widget.isPremium ? AppTheme.financeEmerald : const Color(0xFFD97706),
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isPremium ? 'FişApp Premium Aktif' : 'FişApp Premium\'a Geçin',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              widget.isPremium
                                  ? 'Tüm yapay zeka ve gelişmiş raporlama özellikleriniz açık.'
                                  : 'Sınırsız AI fiş tarama, detaylı analizler ve bulut yedekleme.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!widget.isPremium)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isUpdatingPremium ? null : _showPremiumSheet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Premium Planları İncele ve Geç'),
                      ),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Plan: Premium Üyelik',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.financeEmerald),
                        ),
                        TextButton(
                          onPressed: _isUpdatingPremium
                              ? null
                              : () async {
                                  setState(() => _isUpdatingPremium = true);
                                  await widget.onPremiumChanged(false);
                                  if (!mounted) return;
                                  setState(() => _isUpdatingPremium = false);
                                },
                          child: const Text('Standart Plana Dön', style: TextStyle(fontSize: 12, color: Colors.red)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4. PROFİL HAKKINDA BİLGİLERİ
            const Text(
              'Profil Hakkında',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Column(
                children: [
                  _infoTile(
                    icon: Icons.badge_outlined,
                    title: 'Ad Soyad',
                    value: widget.user.name,
                    onTap: _showEditNameDialog,
                  ),
                  const Divider(height: 1),
                  _infoTile(
                    icon: Icons.email_outlined,
                    title: 'E-posta Adresi',
                    value: widget.user.email,
                  ),
                  const Divider(height: 1),
                  _infoTile(
                    icon: Icons.calendar_today_outlined,
                    title: 'Hesap Oluşturma Tarihi',
                    value: createdDateStr,
                  ),
                  const Divider(height: 1),
                  _infoTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Toplam İşlem / Fiş',
                    value: '${widget.expenses.length} kayıt (${totalAllTime.toStringAsFixed(0)} ₺)',
                  ),
                  const Divider(height: 1),
                  _infoTile(
                    icon: Icons.pie_chart_outline,
                    title: 'Bu Ayki Harcama',
                    value: '${monthlySummary.totalExpense.toStringAsFixed(2)} ₺',
                  ),
                  const Divider(height: 1),
                  _infoTile(
                    icon: Icons.fingerprint,
                    title: 'Kullanıcı Kimliği',
                    value: widget.user.id.length > 16
                        ? '${widget.user.id.substring(0, 16)}...'
                        : widget.user.id,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 5. ÇIKIŞ YAP BUTONU
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout, color: AppTheme.danger),
                label: const Text(
                  'Hesaptan Çıkış Yap',
                  style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.danger, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _confirmLogout,
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
    VoidCallback? onTap,
  }) {
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: Icon(icon, size: 20, color: AppTheme.financeBlue),
      title: Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      trailing: onTap != null ? const Icon(Icons.edit, size: 16, color: Colors.grey) : null,
    );
  }

  Widget _premiumFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.financeEmerald),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _planCard({
    required String title,
    required String price,
    required String subtitle,
    required bool isSelected,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFD97706).withValues(alpha: 0.16)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFD97706)
                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.15),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (badge != null)
              Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(price, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
