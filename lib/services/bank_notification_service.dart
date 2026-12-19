import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:notification_listener/notification_listener.dart';

/// Captures bank push notifications (Android only).
/// Stage 1: store raw alerts so we can see the bank's exact wording.
class BankNotificationService extends ChangeNotifier {
  static const _boxName = 'bank_alerts_raw';
  static const bankPackages = <String>{
    'ae.ahb.digital', // Al Hilal Bank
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
      notifyListeners();
    });
  }

  Future<void> clear() async {
    await _box?.put('alerts', <String>[]);
    notifyListeners();
  }
}
