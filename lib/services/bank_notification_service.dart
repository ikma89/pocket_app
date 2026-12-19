import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:notification_listener/notification_listener.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../utils/bank_alert_parser.dart';
import 'local_db.dart';

/// Captures bank push notifications (Android only).
/// Stage 1: store raw alerts so we can see the bank's exact wording.
class BankNotificationService extends ChangeNotifier {
  static const _boxName = 'bank_alerts_raw';
  static const bankPackages = <String>{
    'ae.ahb.digital', // Al Hilal Bank
    'com.emiratesnbd.android', // Emirates NBD (ENBD X)
    'me.livx.android', // Liv
    'com.vipera.ts.starter.MashreqAE', // Mashreq
    'com.fab.personalbanking', // FAB
    'com.adcb.nexgen', // ADCB
    'com.adib.mobile', // ADIB
    'com.dib.app', // Dubai Islamic Bank
    'com.emiratesislamic.android', // Emirates Islamic
    'com.rak', // RAKBANK
    'com.cbd.mobile', // Commercial Bank of Dubai
    'ae.hsbc.hsbcuae', // HSBC UAE
    'io.wio.retail', // Wio Personal
  };

  Box? _box;
  bool _listening = false;

  /// Raw captured alerts, newest first.
  List<Map<String, dynamic>> get alerts {
    final raw = _box?.get('alerts', defaultValue: <String>[]) as List;
    return raw
        .map((e) => jsonDecode(e as String) as Map<String, dynamic>)
        .toList()
        .reversed
        .toList();
  }

  Future<bool> isPermissionGranted() async {
    if (!Platform.isAndroid) return false;
    return AndroidNotificationListener.isGranted();
  }

  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    return AndroidNotificationListener.request();
  }

  /// Parsed transactions waiting for the user's review, newest first.
  List<Map<String, dynamic>> get pending {
    final raw = _box?.get('pending', defaultValue: <String>[]) as List;
    return raw
        .map((e) => jsonDecode(e as String) as Map<String, dynamic>)
        .toList()
        .reversed
        .toList();
  }

  void _savePending(List<Map<String, dynamic>> items) {
    _box!.put('pending', items.map(jsonEncode).toList());
    notifyListeners();
  }

  /// Turn a pending alert into a real expense/income in the active wallet.
  Future<void> confirm(LocalDb db, String id, String category) async {
    final items = pending.reversed.toList();
    final item = items.firstWhere((e) => e['id'] == id);
    final date = DateTime.parse(item['time'] as String);
    final last4 = (item['accountLast4'] as String?) ?? '';
    final linked =
        db.wallets.where((w) => w.accountLast4 == last4 && last4.isNotEmpty);
    final walletId = linked.isNotEmpty ? linked.first.id : db.activeWalletId;
    if (item['isIncome'] == true) {
      await db.addIncome(Income(
        id: id,
        amount: (item['amount'] as num).toDouble(),
        source: item['merchant'] as String,
        date: date,
        walletId: db.activeWalletId,
      ));
    } else {
      await db.addExpense(Expense(
        id: id,
        amount: (item['amount'] as num).toDouble(),
        category: category,
        note: item['merchant'] as String,
        date: date,
        walletId: db.activeWalletId,
      ));
    }
    items.removeWhere((e) => e['id'] == id);
    _savePending(items);
  }

  void dismiss(String id) {
    final items = pending.reversed.toList()..removeWhere((e) => e['id'] == id);
    _savePending(items);
  }

  Future<void> start() async {
    if (!Platform.isAndroid || _listening) return;
    _box ??= await Hive.openBox(_boxName);
    _listening = true;
    AndroidNotificationListener.accessStream.listen((event) {
      if (event.hasRemoved == true) return;
      if (!bankPackages.contains(event.packageName)) return;
      final entry = <String, dynamic>{
        'package': event.packageName,
        'title': event.title ?? '',
        'content': event.content ?? '',
        'time': DateTime.now().toIso8601String(),
      };
      final raw = List<String>.from(
          _box!.get('alerts', defaultValue: <String>[]) as List);
      // Dedupe: same title+content within the last entry.
      if (raw.isNotEmpty) {
        final last = jsonDecode(raw.last) as Map<String, dynamic>;
        if (last['title'] == entry['title'] &&
            last['content'] == entry['content']) {
          return;
        }
      }
      raw.add(jsonEncode(entry));
      _box!.put('alerts', raw);

      final parsed = BankAlertParser.parse(
          entry['title'] as String, entry['content'] as String);
      if (parsed != null) {
        final items = pending.reversed.toList();
        items.add({
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'amount': parsed.amount,
          'merchant': parsed.merchant,
          'isIncome': parsed.isIncome,
          'isIncome': parsed.isIncome,
          'accountLast4': parsed.accountLast4,
          'isTransfer': parsed.isTransfer,
          'time': entry['time'],
          'time': entry['time'],
        });
        _savePending(items);
      } else {
        notifyListeners();
      }
    });
  }

  Future<void> clear() async {
    await _box?.put('alerts', <String>[]);
    notifyListeners();
  }
}
