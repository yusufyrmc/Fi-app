import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../services/ai_receipt_service.dart';
import '../services/receipt_scanner_service.dart';
import '../theme/app_theme.dart';
import 'manual_expense_screen.dart';

class ReceiptScannerScreen extends StatefulWidget {
  final Function(ExpenseItem) onReceiptSaved;

  const ReceiptScannerScreen({super.key, required this.onReceiptSaved});

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen>
    with SingleTickerProviderStateMixin {
  final ReceiptScannerService _scannerService = ReceiptScannerService();
  late AnimationController _scanAnimController;
  bool _isProcessing = false;
  String _processingMessage = 'Yapay zeka fişi inceliyor...';
  bool _hasApiKey = false;

  @override
  void initState() {
    super.initState();
    _scanAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _checkApiKeyStatus();
  }

  Future<void> _checkApiKeyStatus() async {
    final key = await AiReceiptService.getApiKey();
    setState(() {
      _hasApiKey = key != null && key.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _scanAnimController.dispose();
    super.dispose();
  }

  // Kameradan Fiş Çek ve Yapay Zeka API'sine Gönder
  Future<void> _captureFromCamera() async {
    final file = await _scannerService.pickReceiptImage(ImageSource.camera);
    if (file != null) {
      await _analyzeReceiptWithAi(file);
    }
  }

  // Galeriden Fiş Seç ve Yapay Zeka API'sine Gönder
  Future<void> _pickFromGallery() async {
    final file = await _scannerService.pickReceiptImage(ImageSource.gallery);
    if (file != null) {
      await _analyzeReceiptWithAi(file);
    }
  }

  // Görseli Yapay Zeka API'sine Gönderme ve Analiz Etme
  Future<void> _analyzeReceiptWithAi(XFile file) async {
    setState(() {
      _isProcessing = true;
      _processingMessage = 'Fiş fotoğrafı yapay zekaya aktarılıyor...\nMağaza, tarih ve tutar ayıklanıyor...';
    });

    try {
      final bytes = await file.readAsBytes();
      final aiResult = await AiReceiptService.analyzeReceipt(
        imageBytes: bytes,
        imagePath: file.path,
        mimeType: file.mimeType ?? 'image/jpeg',
      );

      setState(() => _isProcessing = false);
      if (!mounted) return;
      _showReceiptConfirmAndEditDialog(aiResult);
    } catch (e) {
      setState(() => _isProcessing = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Analiz sırasında hata oluştu: $e'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  // Yapay Zeka Tarafından Ayıklanan Bilgileri Gösterme ve Klavyeden Düzenleme Penceresi
  void _showReceiptConfirmAndEditDialog(AiReceiptResult result) {
    // Klavyeden girilebilir ve düzenlenebilir controller'lar
    final TextEditingController amountController = TextEditingController(
      text: result.totalAmount > 0 ? result.totalAmount.toStringAsFixed(2) : '',
    );
    final TextEditingController storeController = TextEditingController(text: result.storeName);
    final TextEditingController titleController = TextEditingController(
      text: '${result.storeName} Fişi',
    );
    final TextEditingController notesController = TextEditingController(
      text: result.notes ?? '',
    );

    CategoryType selectedCategory = result.category;
    PaymentMethod selectedPayment = PaymentMethod.creditCard;
    DateTime selectedDate = result.date;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.90,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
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

                    // Üst Bilgi ve Yapay Zeka Rozeti
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.financeEmerald.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome, color: AppTheme.financeEmerald, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Yapay Zeka Ayıkladı',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: result.isFromLiveAi
                                          ? AppTheme.financeBlue.withValues(alpha: 0.15)
                                          : AppTheme.financeEmerald.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      result.isFromLiveAi ? 'Gemini AI' : 'Akıllı OCR',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: result.isFromLiveAi ? AppTheme.financeBlue : AppTheme.financeEmerald,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Bilgiler otomatik dolduruldu. İsteğe bağlı klavyeden değiştirebilirsiniz.',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // 1. KLAVYEDEN DÜZENLENEBİLİR FİŞ TUTARI (KULLANICININ İSTEDİĞİ ÖZELLİK)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.financeBlue.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.keyboard, size: 16, color: AppTheme.financeBlue),
                                  SizedBox(width: 6),
                                  Text(
                                    'Fiş Harcama Tutarı (Klavyeden Girilebilir)',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.financeBlue),
                                  ),
                                ],
                              ),
                              Text(
                                'İsteğe Bağlı Düzenle',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: amountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.financeBlue,
                            ),
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.currency_lira, color: AppTheme.financeBlue, size: 28),
                              suffixText: 'TL',
                              suffixStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.financeBlue),
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 4),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                            onChanged: (_) => setModalState(() {}),
                          ),
                          // Hızlı Tutar Düzeltme Butonları
                          Row(
                            children: [
                              Text('Hızlı Düzelt:', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                              const SizedBox(width: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  _quickAmountChip(
                                    label: 'Temizle',
                                    onTap: () {
                                      amountController.clear();
                                      setModalState(() {});
                                    },
                                  ),
                                  _quickAmountChip(
                                    label: '+10₺',
                                    onTap: () {
                                      final cur = double.tryParse(amountController.text.replaceAll(',', '.')) ?? 0;
                                      amountController.text = (cur + 10).toStringAsFixed(2);
                                      setModalState(() {});
                                    },
                                  ),
                                  _quickAmountChip(
                                    label: '+50₺',
                                    onTap: () {
                                      final cur = double.tryParse(amountController.text.replaceAll(',', '.')) ?? 0;
                                      amountController.text = (cur + 50).toStringAsFixed(2);
                                      setModalState(() {});
                                    },
                                  ),
                                  _quickAmountChip(
                                    label: 'Yuvarla',
                                    onTap: () {
                                      final cur = double.tryParse(amountController.text.replaceAll(',', '.')) ?? 0;
                                      amountController.text = cur.round().toStringAsFixed(2);
                                      setModalState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. MAĞAZA ADI (Klavyeden Düzenlenebilir)
                    const Text('Mağaza / Firma Adı', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: storeController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.storefront_outlined),
                        hintText: 'Örn: BİM, Migros, Starbucks, Shell',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. HARCAMA KATEGORİSİ
                    const Text('Harcama Kategorisi (Yapay Zeka Tarafından Belirlendi)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<CategoryType>(
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: ExpenseCategory.defaultCategories.map((c) {
                        return DropdownMenuItem(
                          value: c.type,
                          child: Row(
                            children: [
                              Icon(c.icon, size: 18, color: c.color),
                              const SizedBox(width: 8),
                              Text(c.name),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // 4. TARİH VE ÖDEME YÖNTEMİ
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Fiş Tarihi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    setModalState(() => selectedDate = picked);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).inputDecorationTheme.fillColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppTheme.borderLight),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today, size: 16),
                                      const SizedBox(width: 8),
                                      Text(
                                        DateFormat('dd.MM.yyyy').format(selectedDate),
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Ödeme Yöntemi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<PaymentMethod>(
                                value: selectedPayment,
                                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                items: PaymentMethod.values.map((p) {
                                  return DropdownMenuItem(
                                    value: p,
                                    child: Text(p.displayName, style: const TextStyle(fontSize: 12)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setModalState(() => selectedPayment = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 5. AYIKLANAN FİŞ KALEMLERİ
                    if (result.items.isNotEmpty) ...[
                      const Text(
                        'Yapay Zekanın Okuduğu Ürünler & Fiyatlar',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: result.items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_outline, size: 14, color: AppTheme.financeEmerald),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(item, style: const TextStyle(fontSize: 12)),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Notlar
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.notes),
                        labelText: 'Ek Notlar',
                        hintText: 'Harcama hakkında isteğe bağlı not...',
                      ),
                    ),
                    const SizedBox(height: 24),

                    // SİSTEME KAYDET BUTONU
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Fişi Sisteme Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.financeEmerald,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final parsedAmount = double.tryParse(
                                amountController.text.replaceAll(',', '.'),
                              ) ??
                              result.totalAmount;

                          if (parsedAmount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Lütfen geçerli bir fiş tutarı girin!'),
                                backgroundColor: AppTheme.danger,
                              ),
                            );
                            return;
                          }

                          const uuid = Uuid();
                          final newExpense = ExpenseItem(
                            id: uuid.v4(),
                            title: titleController.text.trim().isNotEmpty
                                ? titleController.text.trim()
                                : '${storeController.text.trim()} Fişi',
                            storeName: storeController.text.trim(),
                            amount: parsedAmount,
                            date: selectedDate,
                            category: selectedCategory,
                            paymentMethod: selectedPayment,
                            isReceiptScanned: true,
                            receiptImagePath: result.imagePath,
                            receiptRawText: result.rawResponse,
                            notes: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
                          );

                          widget.onReceiptSaved(newExpense);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${newExpense.amount.toStringAsFixed(2)} ₺ tutarındaki fiş sisteme kaydedildi!'),
                              backgroundColor: AppTheme.financeEmerald,
                            ),
                          );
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

  Widget _quickAmountChip({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppTheme.financeBlue.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.financeBlue),
        ),
      ),
    );
  }

  // Yapay Zeka API Anahtarı Ayarları Modalı
  void _showAiSettingsDialog() {
    final keyController = TextEditingController();
    AiReceiptService.getApiKey().then((val) {
      if (val != null) keyController.text = val;
    });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppTheme.financeBlue),
            SizedBox(width: 8),
            Text('Yapay Zeka API Ayarı'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fiş fotoğraflarını Google Gemini Vision API ile okumak için API anahtarınızı girebilirsiniz.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'Google Gemini API Key',
                hintText: 'AIzaSy...',
                prefixIcon: Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '💡 API anahtarı boş bırakılırsa dahili akıllı OCR ayrıştırıcı motoru çalışmaya devam eder.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await AiReceiptService.setApiKey(keyController.text);
              await _checkApiKeyStatus();
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Yapay Zeka API ayarları güncellendi!'),
                    backgroundColor: AppTheme.financeEmerald,
                  ),
                );
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yapay Zeka ile Fiş Tara'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.smart_toy_outlined,
              color: _hasApiKey ? AppTheme.financeEmerald : Colors.grey,
            ),
            tooltip: 'Yapay Zeka API Ayarları',
            onPressed: _showAiSettingsDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Yapay Zeka Bilgilendirme Kartı
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.financeBlue.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: AppTheme.financeBlue, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _hasApiKey
                              ? 'Google Gemini Vision AI devrede: Fişteki mağaza adı, tarih, kategori ve tutar otomatik taranıp ayrıştırılır.'
                              : 'Fişinizi çekin. Yapay zeka ve akıllı OCR motorumuz fişteki mağaza, tarih ve tutarı otomatik olarak sisteme aktarır.',
                          style: const TextStyle(fontSize: 12, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Kamera Tarama Vizörü
                Container(
                  height: 250,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.financeNavy,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.financeBlue, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.financeBlue.withValues(alpha: 0.25),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        margin: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white30, width: 1.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long, size: 48, color: Colors.white54),
                              SizedBox(height: 8),
                              Text(
                                'Fişi çerçevenin içine hizalayın',
                                style: TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Hareketli Lazer Tarama Çizgisi
                      AnimatedBuilder(
                        animation: _scanAnimController,
                        builder: (context, child) {
                          return Positioned(
                            top: 30 + (190 * _scanAnimController.value),
                            left: 30,
                            right: 30,
                            child: Container(
                              height: 3,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.transparent, AppTheme.financeEmerald, Colors.transparent],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Ana Aksiyon Butonları (Kamera & Galeri)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Kamerayla Çek'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.financeBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: _captureFromCamera,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library, color: AppTheme.financeBlue),
                        label: const Text('Galeriden Yükle', style: TextStyle(color: AppTheme.financeBlue)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppTheme.financeBlue, width: 1.5),
                        ),
                        onPressed: _pickFromGallery,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // KULLANICININ İSTEDİĞİ SEÇENEK: İsteğe Bağlı Fotoğrafsız Klavyeden Tutar Gir
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    icon: const Icon(Icons.keyboard, size: 18, color: AppTheme.financeEmerald),
                    label: const Text(
                      'Fiş Fotoğrafı Olmadan Sadece Klavyeden Tutar Gir',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.financeEmerald),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ManualExpenseScreen(onExpenseAdded: widget.onReceiptSaved),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // Yapay Zeka Yükleniyor Göstergesi
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.75),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppTheme.financeEmerald),
                      const SizedBox(height: 20),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome, color: AppTheme.financeBlue, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Yapay Zeka Analiz Ediyor',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _processingMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
