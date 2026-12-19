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
  test('guesses categories from merchant names', () {
    const cats = ['Food', 'Transport', 'Utilities', 'Shopping', 'Other'];
    expect(guessCategory('TALABAT COM', cats), 'Food');
    expect(guessCategory('Noon Food LLC', cats), 'Food');
    expect(guessCategory('CARREFOUR DALMA MALL', cats), 'Food');
    expect(guessCategory('DU Monthly Plan', cats), 'Utilities');
    expect(guessCategory('AMAZON AE', cats), 'Shopping');
    expect(guessCategory('Perfect Way Vending Ma', cats), 'Food');
    expect(guessCategory('Some Unknown Place', cats), 'Other');
  });

  test('renamed categories fall back safely', () {
    const cats = ['Eating Out', 'Other'];
    expect(guessCategory('TALABAT COM', cats), 'Other');
  });
  test('extracts account last 4', () {
    final p = BankAlertParser.parse(
      'Al Hilal Transaction Notification',
      '65.63 AED debited from account ending with 1234 at MERCHANT Dubai AE. Balance: 1000.00 AED.',
    );
    expect(p!.accountLast4, '1234');
  });

  test('generic pattern catches other banks wording', () {
    final p = BankAlertParser.parse(
      'Transaction Alert',
      'AED 120.50 spent at CARREFOUR using card ending 5678. Balance AED 2,000.00',
    );
    expect(p, isNotNull);
    expect(p!.amount, 120.50);
    expect(p.accountLast4, '5678');
    expect(p.isIncome, false);
  });
  test('parses Al Hilal transfer out', () {
    final p = BankAlertParser.parse(
      'Al Hilal Transaction Notification',
      'Transfer of 100.00 AED made from your account ending with 1234. New balance: 1,000.00 AED.',
    );
    expect(p, isNotNull);
    expect(p!.amount, 100.00);
    expect(p.isIncome, false);
    expect(p.isTransfer, true);
    expect(p.accountLast4, '1234');
  });

  test('parses Al Hilal transfer in', () {
    final p = BankAlertParser.parse(
      'A new transaction',
      'Transfer, From: SOME NAME of 100.00 AED was credited to your account',
    );
    expect(p, isNotNull);
    expect(p!.amount, 100.00);
    expect(p.isIncome, true);
    expect(p.isTransfer, true);
  });
}
