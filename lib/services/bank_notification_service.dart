import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_notification_listener_plus/flutter_notification_listener_plus.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/expense.dart';
import '../models/income.dart';
import '../utils/bank_alert_parser.dart';
import 'local_db.dart';

/// Bank app package names whose notifications Dirhami may capture.
/// Only these apps are ever read; everything else is ignored.
const bankPackages = <String>{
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

const _inboxFileName = 'bank_alerts_inbox.jsonl';

/// Runs in a background isolate, even if the Dirhami UI was swiped away.
/// Only appends bank alerts to an inbox file; the UI merges them into
/// Hive next time it runs. Hive is never touched from here, so the two
/// isolates cannot corrupt each other's storage.
@pragma('vm:entry-point')
void bankAlertBackgroundCallback(NotificationEvent event) async {
  DartPluginRegistrant.ensureInitialized();
  if (!bankPackages.contains(event.packageName)) return;
  final title = event.title ?? '';
  final content = event.text ?? '';
  if (title.isEmpty && content.isEmpty) return;
  try {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final file = File('${dir.path}/bank_alert_$stamp.json');
    await file.writeAsString(
      '${jsonEncode({
            'uniqueId': event.uniqueId,
            'package': event.packageName,
            'title': title,
            'content': content,
            'time': DateTime.now().toIso8601String(),
          })}\n',
      flush: true,
    );
  } catch (_) {
    // Never crash the listener service over one alert.
  }
}

class BankNotificationService extends ChangeNotifier {
  static const _boxName = 'bank_alerts_raw';

  late Box _box;
  bool _started = false;

  /// Raw captured alerts, newest first.
  List<Map<String, dynamic>> get alerts {
    final raw = _box.get('alerts', defaultValue: <dynamic>[]) as List;
    return raw
        .map((e) => Map<String, dynamic>.from(jsonDecode(e as String)))
        .toList()
        .reversed
        .toList();
  }

  /// Parsed transactions waiting for review, newest first.
  List<Map<String, dynamic>> get pending {
    final raw = _box.get('pending', defaultValue: <dynamic>[]) as List;
    return raw
        .map((e) => Map<String, dynamic>.from(jsonDecode(e as String)))
        .toList()
        .reversed
        .toList();
  }

  Future<bool> isPermissionGranted() async {
    if (!Platform.isAndroid) return false;
    return await NotificationsListener.hasPermission ?? false;
  }

  Future<void> requestPermission() async {
    if (!Platform.isAndroid) return;
    NotificationsListener.openPermissionSettings();
  }

  Future<void> start() async {
    _box = await Hive.openBox(_boxName);
    await _mergeInbox();
    if (!Platform.isAndroid || _started) return;
    _started = true;
    NotificationsListener.initialize(
        callbackHandle: bankAlertBackgroundCallback);
    NotificationsListener.receivePort?.listen((_) => _mergeInbox());
    await ensureServiceRunning();
  }

  /// Call when the app returns to the foreground.
  /// Start the watcher service if it is not running.
  /// Called at app start and every time Dirhami returns to the screen,
  /// so a killed service restarts itself.
  Future<void> ensureServiceRunning({bool forcePromote = false}) async {
    if (!Platform.isAndroid) return;
    NotificationsListener.initialize(
        callbackHandle: bankAlertBackgroundCallback);
    if (!await isPermissionGranted()) return;
    await Permission.notification.request();
    final running = await NotificationsListener.isRunning ?? false;
    if (!running) {
      await NotificationsListener.startService(
        foreground: true,
        title: 'Dirhami bank alerts',
        description: 'Watching for bank transactions to review',
      );
    } else if (forcePromote) {
      // Notification may have been swiped away; bring it back.
      await NotificationsListener.promoteToForeground(
        'Dirhami bank alerts',
        description: 'Watching for bank transactions to review',
      );
    }
  }

  Future<void> refreshInbox() async {
    await ensureServiceRunning(forcePromote: true);
    await _mergeInbox();
  }

  /// Move alerts captured in the background into Hive, parse them,
  /// and queue transactions for review.
  Future<void> _mergeInbox() async {
    try {
      // Give the background callback time to finish writing.
      await Future.delayed(const Duration(milliseconds: 800));
      final dir = await getApplicationDocumentsDirectory();
      final files = dir
          .listSync()
          .whereType<File>()
          .where(
              (f) => f.path.contains('bank_alert_') && f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      if (files.isEmpty) return;
      final lines = <String>[];
      for (final f in files) {
        try {
          lines.add(await f.readAsString());
        } catch (_) {}
        try {
          await f.delete();
        } catch (_) {}
      }
      if (lines.isEmpty) return;

      final stored = List<dynamic>.from(_box.get('alerts', defaultValue: []));
      final queue = List<dynamic>.from(_box.get('pending', defaultValue: []));
      var changed = false;

      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        final alert = Map<String, dynamic>.from(jsonDecode(line) as Map);
        // Dedupe: same title + content as the last stored alert.
        if (stored.isNotEmpty) {
          final last = Map<String, dynamic>.from(
              jsonDecode(stored.last as String) as Map);
          if (last['title'] == alert['title'] &&
              last['content'] == alert['content']) {
            continue;
          }
        }
        stored.add(jsonEncode(alert));
        changed = true;

        final parsed = BankAlertParser.parse(
          alert['title'] as String? ?? '',
          alert['content'] as String? ?? '',
        );
        if (parsed != null) {
          queue.add(jsonEncode({
            'id': DateTime.now().microsecondsSinceEpoch.toString(),
            'amount': parsed.amount,
            'merchant': parsed.merchant,
            'isIncome': parsed.isIncome,
            'isTransfer': parsed.isTransfer,
            'accountLast4': parsed.accountLast4,
            'time': alert['time'],
          }));
        }
      }

      if (changed) {
        await _box.put('alerts', stored);
        await _box.put('pending', queue);
        notifyListeners();
      }
    } catch (_) {
      // A corrupt inbox line must never block app startup.
    }
  }

  /// Category the user chose for this merchant before, if any.
  String? learnedCategory(String merchant) {
    final map = _box.get('merchant_categories', defaultValue: {});
    return (map as Map)[merchant.toLowerCase()] as String?;
  }

  Future<void> _learnCategory(String merchant, String category) async {
    final map = Map<String, dynamic>.from(
        _box.get('merchant_categories', defaultValue: {}));
    map[merchant.toLowerCase()] = category;
    await _box.put('merchant_categories', map);
  }

  Future<void> confirm(LocalDb db, String id, String category,
      {bool countNextCycle = false}) async {
    final queue = List<dynamic>.from(_box.get('pending', defaultValue: []));
    final index =
        queue.indexWhere((e) => (jsonDecode(e as String) as Map)['id'] == id);
    if (index == -1) return;
    final item = Map<String, dynamic>.from(jsonDecode(queue[index] as String));
    final amount = (item['amount'] as num).toDouble();
    final merchant = item['merchant'] as String;
    final last4 = item['accountLast4'] as String? ?? '';

    // Route to the wallet linked to this bank account, if any.
    var walletId = db.activeWalletId;
    if (last4.isNotEmpty) {
      for (final w in db.wallets) {
        if (w.accountLast4 == last4) {
          walletId = w.id;
          break;
        }
      }
    }

    if (item['isIncome'] as bool) {
      await db.addIncome(Income(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        source: merchant,
        date: DateTime.now(),
        walletId: walletId,
        countNextCycle: countNextCycle,
      ));
    } else {
      await db.addExpense(Expense(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        category: category,
        note: merchant,
        date: DateTime.now(),
        walletId: walletId,
        countNextCycle: countNextCycle,
      ));
    }
    queue.removeAt(index);
    if (!(item['isIncome'] as bool)) {
      await _learnCategory(merchant, category);
    }
    await _box.put('pending', queue);
    notifyListeners();
  }

  Future<void> dismiss(String id) async {
    final queue = List<dynamic>.from(_box.get('pending', defaultValue: []));
    queue.removeWhere((e) => (jsonDecode(e as String) as Map)['id'] == id);
    await _box.put('pending', queue);
    notifyListeners();
  }

  Future<void> clear() async {
    await _box.put('alerts', <dynamic>[]);
    notifyListeners();
  }
}
