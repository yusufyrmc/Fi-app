import 'package:uuid/uuid.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';

class MockDataService {
  static List<ExpenseItem> generateMockExpenses() {
    final now = DateTime.now();
    const uuid = Uuid();

    return [
      // Bugün
      ExpenseItem(
        id: uuid.v4(),
        title: 'Haftalık Market Alışverişi',
        storeName: 'MİGROS TİCARET A.Ş.',
        amount: 845.50,
        date: now.subtract(const Duration(hours: 2)),
        category: CategoryType.market,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
        notes: 'Temel gıda, kahvaltılık ve meyve',
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Öğle Yemeği & Kahve',
        storeName: 'STARBUCKS COFFEE',
        amount: 195.00,
        date: now.subtract(const Duration(hours: 5)),
        category: CategoryType.foodAndDining,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      // Dün
      ExpenseItem(
        id: uuid.v4(),
        title: 'Benzin Dolumu',
        storeName: 'SHELL PETROL',
        amount: 1250.00,
        date: now.subtract(const Duration(days: 1, hours: 3)),
        category: CategoryType.transportation,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Akşam Yemeği',
        storeName: 'KÖŞEBAŞI RESTORAN',
        amount: 720.00,
        date: now.subtract(const Duration(days: 1, hours: 6)),
        category: CategoryType.foodAndDining,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: false,
      ),
      // 3 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Eczane & Vitamin',
        storeName: 'ŞİFA ECZANESİ',
        amount: 380.00,
        date: now.subtract(const Duration(days: 3, hours: 4)),
        category: CategoryType.health,
        paymentMethod: PaymentMethod.debitCard,
        isReceiptScanned: true,
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Kahve & Sandviç',
        storeName: 'ESPRESSOLAB',
        amount: 165.00,
        date: now.subtract(const Duration(days: 3, hours: 7)),
        category: CategoryType.foodAndDining,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      // 5 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Giyim Alışverişi',
        storeName: 'ZARA GİYİM',
        amount: 1890.00,
        date: now.subtract(const Duration(days: 5, hours: 2)),
        category: CategoryType.shopping,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Sinema & Mısır',
        storeName: 'PARIBU CINEVERSE',
        amount: 340.00,
        date: now.subtract(const Duration(days: 5, hours: 8)),
        category: CategoryType.entertainment,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: false,
      ),
      // 7 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Ara Market İhtiyaçları',
        storeName: 'BİM BİRLEŞİK MAĞAZALAR',
        amount: 325.40,
        date: now.subtract(const Duration(days: 7, hours: 3)),
        category: CategoryType.market,
        paymentMethod: PaymentMethod.cash,
        isReceiptScanned: true,
      ),
      // 10 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Elektrik Faturası',
        storeName: 'ENERJİSA ELEKTRİK',
        amount: 680.00,
        date: now.subtract(const Duration(days: 10)),
        category: CategoryType.bills,
        paymentMethod: PaymentMethod.bankTransfer,
        isReceiptScanned: false,
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Doğalgaz Faturası',
        storeName: 'İGDAŞ DOĞALGAZ',
        amount: 850.00,
        date: now.subtract(const Duration(days: 11)),
        category: CategoryType.bills,
        paymentMethod: PaymentMethod.bankTransfer,
        isReceiptScanned: false,
      ),
      // 14 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Kitap & Kırtasiye',
        storeName: 'D&R MAĞAZASI',
        amount: 420.00,
        date: now.subtract(const Duration(days: 14)),
        category: CategoryType.education,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      ExpenseItem(
        id: uuid.v4(),
        title: 'Haftalık Market',
        storeName: 'A101 MARKET',
        amount: 610.80,
        date: now.subtract(const Duration(days: 15)),
        category: CategoryType.market,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      // 18 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Dışarıda Aile Yemeği',
        storeName: 'NUSR-ET BURGER',
        amount: 1450.00,
        date: now.subtract(const Duration(days: 18)),
        category: CategoryType.foodAndDining,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      // 22 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'Spor Ayakkabı',
        storeName: 'BOYNER MAĞAZACILIK',
        amount: 2200.00,
        date: now.subtract(const Duration(days: 22)),
        category: CategoryType.shopping,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: true,
      ),
      // 25 Gün Önce
      ExpenseItem(
        id: uuid.v4(),
        title: 'İnternet & Cep Telefonu',
        storeName: 'TURKCELL İLETİŞİM',
        amount: 540.00,
        date: now.subtract(const Duration(days: 25)),
        category: CategoryType.bills,
        paymentMethod: PaymentMethod.creditCard,
        isReceiptScanned: false,
      ),
    ];
  }
}
