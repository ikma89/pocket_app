import 'package:hive/hive.dart';
part 'recurring_item.g.dart';

@HiveType(typeId: 3)
class RecurringItem extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  String description;
  @HiveField(2)
  double amount;
  @HiveField(3)
  bool isIncome;
  @HiveField(4)
  String frequency;
  @HiveField(5)
  bool isPaid;
  @HiveField(6)
  int triggerDay;
  @HiveField(7)
  DateTime? endDate;
  @HiveField(8)
  double? principal;
  @HiveField(9)
  double? interestRate;
  @HiveField(10)
  int? paymentCount;
  @HiveField(11)
  DateTime? startDate;
  @HiveField(12)
  double? totalAmount;
  @HiveField(13)
  int paymentsMade;
  @HiveField(14)
  bool autoRecord;
  @HiveField(15)
  String walletId; // NEW

  RecurringItem({
    required this.id,
    required this.description,
    required this.amount,
    required this.isIncome,
    required this.frequency,
    this.isPaid = false,
    this.triggerDay = 1,
    this.endDate,
    this.principal,
    this.interestRate,
    this.paymentCount,
    this.startDate,
    this.totalAmount,
    this.paymentsMade = 0,
    this.autoRecord = false,
    this.walletId = 'main',
  });
}
