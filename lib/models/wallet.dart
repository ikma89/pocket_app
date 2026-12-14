import 'package:hive/hive.dart';

part 'wallet.g.dart';

@HiveType(typeId: 6)
class Wallet extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  Wallet({required this.id, required this.name});
}
