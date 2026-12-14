import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import '../services/local_db.dart';

class BackupService {
  static Future<void> exportBackup(LocalDb db) async {
    final data = db.generateBackup();
    final jsonString = jsonEncode(data);

    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/Pocket_Backup.json';
    final file = File(path);
    await file.writeAsString(jsonString);

    await Share.shareXFiles(
      [XFile(path)],
      subject: 'Pocket App Backup',
      text: 'Keep this file safe to restore your data later.',
    );
  }

  static Future<bool> importBackup(LocalDb db, BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType
            .any, // Use 'any' to ensure .json is pickable across all Android versions
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final Map<String, dynamic> data = jsonDecode(jsonString);

        await db.restoreBackup(data);
        return true;
      }
      return false;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('❌ Restore failed: $e'),
              backgroundColor: Colors.red),
        );
      }
      return false;
    }
  }
}
