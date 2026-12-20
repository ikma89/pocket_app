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
  test('common bank phrasings parse', () {
    expect(
        BankAlertParser.parse('Alert',
                'Purchase of AED 75.00 at SPINNEYS. Balance AED 500.00')!
            .amount,
        75.00);
    expect(
        BankAlertParser.parse('Alert',
                'Your card ending 1234 was charged AED 40.00 at CAREEM.')!
            .merchant,
        'CAREEM');
    expect(
        BankAlertParser.parse(
                'Alert', 'Salary of AED 10,000.00 credited to your account')!
            .isIncome,
        true);
    expect(
        BankAlertParser.parse('Alert', 'Refund of AED 25.00 from AMAZON AE.')!
            .isIncome,
        true);
    expect(
        BankAlertParser.parse(
                'Alert', 'ATM withdrawal of AED 500.00 from your account')!
            .merchant,
        'ATM withdrawal');
  });

  test('holds, declines, reminders and promos are ignored', () {
    expect(
        BankAlertParser.parse(
            'Alert', 'Authorization hold AED 100.00 at HOTEL'),
        isNull);
    expect(
        BankAlertParser.parse(
            'Alert', 'Transaction declined AED 100.00 at STORE'),
        isNull);
    expect(
        BankAlertParser.parse(
            'Alert', 'Credit card payment due AED 1,000.00 by 25 Dec'),
        isNull);
    expect(
        BankAlertParser.parse(
            'Alert', 'Spend AED 500 and win a chance to win prizes'),
        isNull);
  });
  test('parses Al Hilal transfer-to alert as a transfer', () {
    final result = BankAlertParser.parse(
      'Al Hilal Bank',
      'Transfer of 1.00 AED to Sara Ahmed from account ending with 1234. '
          'New balance: 500.00 AED',
    );
    expect(result, isNotNull);
    expect(result!.amount, 1.00);
    expect(result.merchant, 'Transfer to Sara Ahmed');
    expect(result.isIncome, isFalse);
    expect(result.isTransfer, isTrue);
    expect(result.accountLast4, '1234');
  });
}
