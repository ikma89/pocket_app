import 'package:hive/hive.dart';

part 'budget.g.dart';

@HiveType(typeId: 2)
class Budget extends HiveObject {
  @HiveField(0)
  String category;

  @HiveField(1)
  double monthlyLimit;

  @HiveField(2)
  int year;

  @HiveField(3)
  int month;

  @HiveField(4, defaultValue: 'main')
  String walletId;

  Budget({
    required this.category,
    required this.monthlyLimit,
    required this.year,
    required this.month,
    this.walletId = 'main',
  });
}
