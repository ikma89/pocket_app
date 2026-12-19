import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_app/utils/bank_alert_parser.dart';

void main() {
  test('parses Al Hilal card purchase', () {
    final p = BankAlertParser.parse(
      'Al Hilal Transaction Notification',
      '65.63 AED debited from account ending with 9003 at Noon Food LLC Dubai AE. Balance: 3177.60 AED.',
    );
    expect(p, isNotNull);
    expect(p!.amount, 65.63);
    expect(p.merchant, 'Noon Food LLC');
    expect(p.isIncome, false);
  });

  test('parses Al Hilal bill payment', () {
    final p = BankAlertParser.parse(
      'Al Hilal Transaction Notification',
      'Bill payment of 106.26 AED to DU Monthly Plan from account ending with 9003. Balance: 3,243.23 AED.',
    );
    expect(p, isNotNull);
    expect(p!.amount, 106.26);
    expect(p.merchant, 'DU Monthly Plan');
    expect(p.isIncome, false);
  });

  test('ignores OTP messages', () {
    final p = BankAlertParser.parse(
      'Al Hilal',
      'Your OTP is 123456. Do not share it with anyone.',
    );
    expect(p, isNull);
  });
}
