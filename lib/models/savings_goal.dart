import 'package:flutter/material.dart';

enum SavingsGoalType {
  buyItem,   // Bir şey almak için (Araba, telefon, ev vb.)
  saveMoney, // Tasarruf etmek / birikim yapmak için
}

extension SavingsGoalTypeExt on SavingsGoalType {
  String get displayName {
    switch (this) {
      case SavingsGoalType.buyItem:
        return 'Satın Alma Hedefi';
      case SavingsGoalType.saveMoney:
        return 'Tasarruf Hedefi';
    }
  }
}

class SavingsGoal {
  final String id;
  final String title;
  final SavingsGoalType goalType;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final String iconName;

  SavingsGoal({
    required this.id,
    required this.title,
    this.goalType = SavingsGoalType.saveMoney,
    required this.targetAmount,
    this.currentAmount = 0.0,
    required this.targetDate,
    this.iconName = 'savings',
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
  double get remainingAmount => (targetAmount - currentAmount).clamp(0.0, double.infinity);
  bool get isCompleted => targetAmount > 0 && currentAmount >= targetAmount;

  int get remainingDays {
    final diff = targetDate.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
  }

  IconData get iconData => iconFromName(iconName);

  static IconData iconFromName(String name) {
    switch (name) {
      case 'directions_car':
        return Icons.directions_car;
      case 'home':
        return Icons.home;
      case 'phone_iphone':
        return Icons.phone_iphone;
      case 'laptop':
        return Icons.laptop_mac;
      case 'flight':
        return Icons.flight_takeoff;
      case 'security':
        return Icons.security;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'school':
        return Icons.school;
      case 'savings':
      default:
        return Icons.savings;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'goalType': goalType.name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'targetDate': targetDate.toIso8601String(),
      'iconName': iconName,
    };
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id'] as String,
      title: json['title'] as String,
      goalType: SavingsGoalType.values.firstWhere(
        (e) => e.name == json['goalType'],
        orElse: () => SavingsGoalType.saveMoney,
      ),
      targetAmount: (json['targetAmount'] as num).toDouble(),
      currentAmount: (json['currentAmount'] as num).toDouble(),
      targetDate: DateTime.parse(json['targetDate'] as String),
      iconName: (json['iconName'] as String?) ?? 'savings',
    );
  }

  SavingsGoal copyWith({
    String? id,
    String? title,
    SavingsGoalType? goalType,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
    String? iconName,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      title: title ?? this.title,
      goalType: goalType ?? this.goalType,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
      iconName: iconName ?? this.iconName,
    );
  }
}
