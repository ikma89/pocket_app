import 'package:hive/hive.dart';
part 'expense.g.dart';

@HiveType(typeId: 0)
class Expense extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  double amount;
  @HiveField(2)
  String category;
  @HiveField(3)
  String note;
  @HiveField(4)
  DateTime date;
  @HiveField(5)
  String walletId; // NEW
  @HiveField(6, defaultValue: false)
  bool countNextCycle;

  Expense(
      {required this.id,
      required this.amount,
      required this.category,
      required this.note,
      required this.date,
      this.walletId = 'main',
      this.countNextCycle = false});
}
