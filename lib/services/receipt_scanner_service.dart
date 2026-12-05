import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../models/expense_category.dart';

class ScannedReceiptData {
  final String storeName;
  final double totalAmount;
  final DateTime date;
  final CategoryType category;
  final String rawText;
  final String? imagePath;
  final List<String> detectedItems;

  ScannedReceiptData({
    required this.storeName,
    required this.totalAmount,
    required this.date,
    required this.category,
    required this.rawText,
    this.imagePath,
    this.detectedItems = const [],
  });
}

class ReceiptScannerService {
  final ImagePicker _picker = ImagePicker();

  // Kameradan veya Galeriden Fotoğraf Çek/Seç
  Future<XFile?> pickReceiptImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      return image;
    } catch (e) {
      // ignore: avoid_print
      print('Kamera/Galeri erişim hatası: $e');
      return null;
    }
  }

  // Akıllı Fiş OCR Metin Ayrıştırma Motoru (Türkçe Fiş Formatlarına Özel)
  ScannedReceiptData parseReceiptText(String rawText, {String? imagePath}) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String detectedStore = '';
    double detectedTotal = 0.0;
    DateTime detectedDate = DateTime.now();
    List<String> items = [];

    // 1. Mağaza / Satıcı Tespiti
    detectedStore = _extractStoreName(lines);

    // 2. Tutar Tespiti (TOPLAM, TUTAR, KREDİ KARTI, NAKİT, TOP vb.)
    detectedTotal = _extractTotalAmount(lines, rawText);

    // 3. Tarih Tespiti
    final dateFound = _extractDate(rawText);
    if (dateFound != null) {
      detectedDate = dateFound;
    }

    // 4. Kategori Tahmini
    final category = ExpenseCategory.guessCategoryFromKeywords(
      '$detectedStore $rawText',
    ).type;

    // 5. Kalem Listesi Tespiti
    items = _extractLineItems(lines);

    return ScannedReceiptData(
      storeName: detectedStore.isNotEmpty ? detectedStore : 'Bilinmeyen Mağaza',
      totalAmount: detectedTotal,
      date: detectedDate,
      category: category,
      rawText: rawText,
      imagePath: imagePath,
      detectedItems: items,
    );
  }

  // Mağaza Adı Çıkarma
  String _extractStoreName(List<String> lines) {
    final knownStores = [
      'BİM BİRLEŞİK MAĞAZALAR',
      'BİM',
      'A101 YENİ MAĞAZACILIK',
      'A101',
      'MİGROS TİCARET A.Ş.',
      'MİGROS',
      'ŞOK MARKETLER',
      'ŞOK',
      'CARREFOURSA',
      'STARBUCKS COFFEE',
      'KAHVE DÜNYASI',
      'BURGER KING',
      'MCDONALD\'S',
      'ESPRESSOLAB',
      'SHELL & TURCAS',
      'SHELL',
      'OPET PETROLCÜLÜK',
      'OPET',
      'BP PETROLLERİ',
      'PETROL OFİSİ',
      'ZARA GİYİM',
      'LC WAIKIKI',
      'DEFACTO',
      'KOTON',
      'BOYNER',
      'WATSONS',
      'GRATİS',
      'ECZANE',
    ];

    // Önce ilk 6 satırda bilinen mağazaları ara
    final searchLines = lines.take(6).toList();
    for (final line in searchLines) {
      final upper = line.toUpperCase();
      for (final store in knownStores) {
        if (upper.contains(store)) {
          return store;
        }
      }
    }

    // Bilinen mağaza yoksa ilk anlamlı satırı mağaza adı kabul et
    for (final line in searchLines) {
      if (line.length > 2 &&
          !line.toUpperCase().contains('FİŞ') &&
          !line.toUpperCase().contains('TARİH') &&
          !RegExp(r'^\d+$').hasMatch(line)) {
        return line;
      }
    }

    return 'Perakende Mağaza';
  }

  // Fiş Toplam Tutarını Çıkarma
  double _extractTotalAmount(List<String> lines, String fullText) {
    // Öncelikli Anahtar Kelimeler: TOPLAM, TOTAL, TUTAR, KREDİ KARTI, NAKİT, ÖDENEN
    final totalPatterns = [
      RegExp(r'(?:TOPLAM|TOTAL|TUTAR|ÖDENEN|KREDİ\s*KARTI|NAKİT)\s*[:=]?\s*[*#]?\s*([0-9]{1,4}(?:[.,][0-9]{1,3})*(?:[.,][0-9]{2}))', caseSensitive: false),
      RegExp(r'TOPLAM\s*[:=]?\s*([0-9]+[.,][0-9]{2})', caseSensitive: false),
      RegExp(r'(\d+[\.,]\d{2})\s*(?:TL|₺)', caseSensitive: false),
      RegExp(r'[*#]\s*([0-9]+[.,][0-9]{2})'),
    ];

    for (final pattern in totalPatterns) {
      final match = pattern.firstMatch(fullText);
      if (match != null && match.groupCount >= 1) {
        final rawVal = match.group(1)!;
        final parsed = _parseTurkishNumber(rawVal);
        if (parsed > 0) return parsed;
      }
    }

    // Satır satır geriye doğru ara (genelde fişin altında olur)
    for (int i = lines.length - 1; i >= 0; i--) {
      final line = lines[i].toUpperCase();
      if (line.contains('TOPLAM') || line.contains('TUTAR') || line.contains('TOP')) {
        final numMatch = RegExp(r'([0-9]+(?:[.,][0-9]{2}))').firstMatch(line);
        if (numMatch != null) {
          final val = _parseTurkishNumber(numMatch.group(1)!);
          if (val > 0) return val;
        }
      }
    }

    // Genel fallback: Metindeki en yüksek mantıklı tutarı al
    final allNumbers = RegExp(r'\b([0-9]{1,4}[.,][0-9]{2})\b').allMatches(fullText);
    double maxVal = 0.0;
    for (final m in allNumbers) {
      final val = _parseTurkishNumber(m.group(1)!);
      if (val > maxVal && val < 100000) {
        maxVal = val;
      }
    }

    return maxVal > 0 ? maxVal : 0.0;
  }

  // Türkçe Sayı Formatını Double'a Çevir (1.250,50 veya 1250.50 veya 85,00)
  double _parseTurkishNumber(String raw) {
    try {
      String cleaned = raw.replaceAll(RegExp(r'[^\d,.]'), '');
      if (cleaned.contains(',') && cleaned.contains('.')) {
        // 1.250,50 formatı
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else if (cleaned.contains(',')) {
        // 85,50 formatı
        cleaned = cleaned.replaceAll(',', '.');
      }
      return double.tryParse(cleaned) ?? 0.0;
    } catch (_) {
      return 0.0;
    }
  }

  // Tarih Çıkarma (dd.MM.yyyy, dd/MM/yyyy)
  DateTime? _extractDate(String text) {
    final dateReg = RegExp(
      r'([0-3]?[0-9])[./-]([0-1]?[0-9])[./-](20[2-3][0-9]|[2-3][0-9])',
    );
    final match = dateReg.firstMatch(text);
    if (match != null) {
      try {
        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        var year = int.parse(match.group(3)!);
        if (year < 100) year += 2000;
        return DateTime(year, month, day);
      } catch (_) {}
    }
    return null;
  }

  // Fişteki Satır Kalemlerini Ayıkla
  List<String> _extractLineItems(List<String> lines) {
    final items = <String>[];
    for (final line in lines) {
      if (RegExp(r'(\d+[.,]\d{2})').hasMatch(line) &&
          !line.toUpperCase().contains('TOPLAM') &&
          !line.toUpperCase().contains('KDV') &&
          !line.toUpperCase().contains('TARİH') &&
          !line.toUpperCase().contains('FİŞ NO')) {
        items.add(line);
      }
    }
    return items.take(10).toList();
  }

  // Örnek Fiş Şablonları (Kullanıcının kamerası olmasa veya test etmek istese anında kullanabileceği zengin örnekler)
  static final List<ScannedReceiptData> sampleReceipts = [
    ScannedReceiptData(
      storeName: 'MİGROS TİCARET A.Ş.',
      totalAmount: 487.65,
      date: DateTime.now().subtract(const Duration(hours: 3)),
      category: CategoryType.market,
      rawText: '''
MİGROS TİCARET A.Ş.
KADIKÖY ŞUBESİ
TARİH: 28.11.2026 SAAT: 14:22
FİŞ NO: 0241
--------------------------------
SÜT YARIM YAĞLI 1L        32.50
YUMURTA 15Lİ ORGANİK      94.90
TAM BUĞDAY EKMEK          28.00
DOMATES SALKIM KG         45.50
DANA KIYMA 500G          225.00
POŞET                      0.25
TOPKDV                    38.90
TOPLAM                   *487.65
KREDİ KARTI              *487.65
TEŞEKKÜR EDERİZ
''',
      detectedItems: [
        'SÜT YARIM YAĞLI 1L - 32.50 TL',
        'YUMURTA 15Lİ ORGANİK - 94.90 TL',
        'TAM BUĞDAY EKMEK - 28.00 TL',
        'DOMATES SALKIM KG - 45.50 TL',
        'DANA KIYMA 500G - 225.00 TL',
      ],
    ),
    ScannedReceiptData(
      storeName: 'STARBUCKS COFFEE',
      totalAmount: 215.00,
      date: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      category: CategoryType.foodAndDining,
      rawText: '''
STARBUCKS COFFEE
CADDEBOSTAN ŞUBESİ
TARİH: 27.11.2026 SAAT: 11:15
--------------------------------
1 GR CAMELLATTE          110.00
1 BLUEBERRY MUFFIN       105.00
KDV DAHİL TUTAR          215.00
TOPLAM                   215.00 TL
ÖDEME: TEMASSIZ KART
İYİ GÜNLER DİLERİZ
''',
      detectedItems: [
        '1 GR CAMELLATTE - 110.00 TL',
        '1 BLUEBERRY MUFFIN - 105.00 TL',
      ],
    ),
    ScannedReceiptData(
      storeName: 'SHELL & TURCAS PETROL',
      totalAmount: 1450.00,
      date: DateTime.now().subtract(const Duration(days: 2)),
      category: CategoryType.transportation,
      rawText: '''
SHELL & TURCAS PETROL A.Ş.
İSTANBUL ANADOLU OTOYOL
TARİH: 26.11.2026 09:30
POMPA: 04  LİTRE: 32.22
SHELL V-POWER KURŞUNSUZ
BİRİM FİYAT: 45.00 TL
TOPLAM TUTAR            1450.00
KREDİ KARTI             1450.00
YİNE BEKLERİZ
''',
      detectedItems: [
        'SHELL V-POWER 32.22L - 1450.00 TL',
      ],
    ),
    ScannedReceiptData(
      storeName: 'ZARA GİYİM',
      totalAmount: 1890.00,
      date: DateTime.now().subtract(const Duration(days: 4)),
      category: CategoryType.shopping,
      rawText: '''
ZARA GİYİM İTHALAT A.Ş.
AKASYA AVM İSTANBUL
TARİH: 24.11.2026 18:45
--------------------------------
ÖRGÜ KAZAK TRİKO         990.00
PAMUKLU PANTOLON         900.00
KDV %10                  171.81
GENEL TOPLAM            1890.00 TL
KREDİ KARTI             1890.00
''',
      detectedItems: [
        'ÖRGÜ KAZAK TRİKO - 990.00 TL',
        'PAMUKLU PANTOLON - 900.00 TL',
      ],
    ),
  ];
}
