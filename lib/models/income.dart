import 'package:hive/hive.dart';
part 'income.g.dart';

@HiveType(typeId: 4)
class Income extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  double amount;
  @HiveField(2)
  String source;
  @HiveField(3)
  DateTime date;
  @HiveField(4)
  bool isRecurring;
  @HiveField(5)
  String frequency;
  @HiveField(6)
  DateTime? endDate;
  @HiveField(7)
  String walletId; // NEW
  @HiveField(8, defaultValue: false)
  bool countNextCycle;

  Income(
      {required this.id,
      required this.amount,
      required this.source,
      required this.date,
      this.isRecurring = false,
      this.frequency = 'Monthly',
      this.endDate,
      this.walletId = 'main',
      this.countNextCycle = false});
}
