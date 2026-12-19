import 'package:hive/hive.dart';

part 'wallet.g.dart';

@HiveType(typeId: 6)
class Wallet extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  /// Last 4 digits of the linked bank account, e.g. '9003'.
  /// Used to route bank notification alerts to this wallet.
  @HiveField(2, defaultValue: '')
  String accountLast4;

  Wallet({required this.id, required this.name, this.accountLast4 = ''});
}
