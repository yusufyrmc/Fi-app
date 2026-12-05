import 'expense_category.dart';

enum PaymentMethod {
  creditCard,
  cash,
  debitCard,
  bankTransfer,
}

extension PaymentMethodExt on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.creditCard:
        return 'Kredi Kartı';
      case PaymentMethod.cash:
        return 'Nakit';
      case PaymentMethod.debitCard:
        return 'Banka Kartı';
      case PaymentMethod.bankTransfer:
        return 'Havale / EFT';
    }
  }
}

class ExpenseItem {
  final String id;
  final String title;
  final String storeName;
  final double amount;
  final DateTime date;
  final CategoryType category;
  final PaymentMethod paymentMethod;
  final bool isReceiptScanned;
  final String? receiptImagePath;
  final String? receiptRawText;
  final String? notes;

  ExpenseItem({
    required this.id,
    required this.title,
    required this.storeName,
    required this.amount,
    required this.date,
    required this.category,
    this.paymentMethod = PaymentMethod.creditCard,
    this.isReceiptScanned = false,
    this.receiptImagePath,
    this.receiptRawText,
    this.notes,
  });

  ExpenseCategory get categoryInfo => ExpenseCategory.getByType(category);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'storeName': storeName,
      'amount': amount,
      'date': date.toIso8601String(),
      'category': category.name,
      'paymentMethod': paymentMethod.name,
      'isReceiptScanned': isReceiptScanned,
      'receiptImagePath': receiptImagePath,
      'receiptRawText': receiptRawText,
      'notes': notes,
    };
  }

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    return ExpenseItem(
      id: json['id'] as String,
      title: json['title'] as String,
      storeName: (json['storeName'] as String?) ?? '',
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      category: CategoryType.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => CategoryType.other,
      ),
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == json['paymentMethod'],
        orElse: () => PaymentMethod.creditCard,
      ),
      isReceiptScanned: json['isReceiptScanned'] as bool? ?? false,
      receiptImagePath: json['receiptImagePath'] as String?,
      receiptRawText: json['receiptRawText'] as String?,
      notes: json['notes'] as String?,
    );
  }

  ExpenseItem copyWith({
    String? id,
    String? title,
    String? storeName,
    double? amount,
    DateTime? date,
    CategoryType? category,
    PaymentMethod? paymentMethod,
    bool? isReceiptScanned,
    String? receiptImagePath,
    String? receiptRawText,
    String? notes,
  }) {
    return ExpenseItem(
      id: id ?? this.id,
      title: title ?? this.title,
      storeName: storeName ?? this.storeName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isReceiptScanned: isReceiptScanned ?? this.isReceiptScanned,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      receiptRawText: receiptRawText ?? this.receiptRawText,
      notes: notes ?? this.notes,
    );
  }
}
