import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../services/auth_provider.dart';
import '../services/bank_notification_service.dart';
import '../utils/bank_alert_parser.dart';
import 'package:app_settings/app_settings.dart';
import '../services/local_db.dart';
import '../utils/pdf_service.dart';
import '../utils/csv_exporter.dart';
import '../utils/backup_service.dart';
import 'manage_categories_screen.dart';
import 'manage_wallets_screen.dart';
import 'budget_screen.dart';
import 'about_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>(); // NEW
    final bankAlerts = context.watch<BankNotificationService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- CUSTOMIZATION ---
          _sectionTitle('Customization'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.pie_chart, color: Colors.orange),
                  title: const Text('Manage Budgets'),
                  subtitle:
                      const Text('Set monthly limits for your categories'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const BudgetScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category, color: Colors.blue),
                  title: const Text('Manage Categories'),
                  subtitle:
                      const Text('Add, edit, or delete expense categories'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManageCategoriesScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet,
                      color: Colors.purple),
                  title: const Text('Manage Wallets'),
                  subtitle: const Text('Cash, Bank, Credit Card, etc.'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManageWalletsScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- REPORTS & DATA ---
          // --- BANK ALERTS ---
          _sectionTitle('Bank Alerts'),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.notifications_active, color: Colors.teal),
              title: const Text('Bank Notification Capture'),
              subtitle: Text(bankAlerts.pending.isEmpty
                  ? '${bankAlerts.alerts.length} raw alert(s) captured'
                  : '${bankAlerts.pending.length} transaction(s) waiting for review'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () async {
                final granted = await bankAlerts.isPermissionGranted();
                if (!granted) {
                  await bankAlerts.requestPermission();
                  return;
                }
                if (!context.mounted) return;
                final db = context.read<LocalDb>();
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Review Bank Transactions'),
                    content: SizedBox(
                      width: double.maxFinite,
                      child: bankAlerts.pending.isEmpty
                          ? Text(bankAlerts.alerts.isEmpty
                              ? 'No alerts captured yet. Make a transaction and check again.'
                              : 'No transactions waiting. ${bankAlerts.alerts.length} raw alert(s) captured.')
                          : ListView(
                              shrinkWrap: true,
                              children: bankAlerts.pending
                                  .map((p) => ListTile(
                                        title: Text(
                                            '${p['isIncome'] == true ? '+' : '-'} AED ${(p['amount'] as num).toStringAsFixed(2)}'),
                                        subtitle: Text(
                                            '${p['merchant']} • ${p['isTransfer'] == true ? 'Transfer — dismiss if between your own accounts' : p['isIncome'] == true ? 'Income' : guessCategory(p['merchant'] as String, db.categories)}'),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.close,
                                                  color: Colors.red),
                                              tooltip: 'Dismiss',
                                              onPressed: () {
                                                bankAlerts
                                                    .dismiss(p['id'] as String);
                                                Navigator.pop(context);
                                              },
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.check,
                                                  color: Colors.green),
                                              tooltip: 'Add to Pocket',
                                              onPressed: () async {
                                                await bankAlerts.confirm(
                                                    db,
                                                    p['id'] as String,
                                                    guessCategory(
                                                        p['merchant'] as String,
                                                        db.categories));
                                                if (context.mounted) {
                                                  Navigator.pop(context);
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                      ))
                                  .toList(),
                            ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.battery_saver, color: Colors.green),
                  title: const Text('Battery: No Restrictions'),
                  subtitle:
                      const Text('So Android does not stop bank alert capture'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(
                      type: AppSettingsType.batteryOptimization),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.power_settings_new,
                      color: Colors.deepOrange),
                  title: const Text('Autostart / App Info'),
                  subtitle: const Text(
                      'Enable Autostart for Pocket if your phone shows it'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications, color: Colors.blue),
                  title: const Text('Notification Settings'),
                  subtitle: const Text(
                      'Allow Pocket notifications and check alert access'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(
                      type: AppSettingsType.notification),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle('Reports & Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                  title: const Text('Export Monthly PDF'),
                  subtitle: const Text('Generate a report for this month'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    PdfService.generateMonthlyReport(
                        context.read<LocalDb>(), DateTime.now());
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart, color: Colors.green),
                  title: const Text('Export Data (CSV/Excel)'),
                  subtitle:
                      const Text('Backup all transactions to a spreadsheet'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    CsvExporter.exportData(context.read<LocalDb>());
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_upload, color: Colors.blue),
                  title: const Text('Backup App Data (JSON)'),
                  subtitle: const Text(
                      'Save a complete backup file to restore later'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    BackupService.exportBackup(context.read<LocalDb>());
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.cloud_download, color: Colors.orange),
                  title: const Text('Restore App Data (JSON)'),
                  subtitle: const Text('Load data from a previous backup file'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Restore Data?'),
                        content: const Text(
                            'Warning: This will overwrite all current data in the app with the data from the backup file.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel')),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Restore'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && context.mounted) {
                      final success = await BackupService.importBackup(
                          context.read<LocalDb>(), context);
                      if (success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('✅ Data restored successfully!'),
                              backgroundColor: Colors.green),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- PREFERENCES ---
          _sectionTitle('Preferences'),
          Card(
            child: Column(
              children: [
                // NEW: App Lock Enable/Disable Toggle
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: const Text('App Lock (PIN)'),
                  subtitle:
                      const Text('Ask for PIN/Biometrics when opening the app'),
                  value: auth.isLockEnabled,
                  onChanged: (val) async {
                    await auth.setLockEnabled(val);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('Recovery Code'),
                  subtitle: Text(auth.hasRecoveryCode
                      ? 'Generate a new code (the old one stops working)'
                      : 'Not set up yet — tap to create one'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final code = await auth.generateRecoveryCode();
                    if (!context.mounted) return;
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Your Recovery Code'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SelectableText(code,
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2)),
                            const SizedBox(height: 12),
                            const Text(
                                'Write this down somewhere safe. It is shown only once, and it can reset your PIN if you forget it. Anyone with this code can unlock the app.'),
                          ],
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('I saved it'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration),
                  title: const Text('Haptic Feedback'),
                  subtitle:
                      const Text('Vibrate on actions (save, delete, etc.)'),
                  value: settings.isHapticsEnabled,
                  onChanged: (val) => settings.setHaptics(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- THEME MODE ---
          _sectionTitle('Theme Mode'),
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: const Text('System Default'),
                  value: ThemeMode.system,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Light Mode'),
                  value: ThemeMode.light,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Dark Mode'),
                  value: ThemeMode.dark,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- APP COLOR ---
          _sectionTitle('App Color Theme'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  _colorCircle(
                      context, settings, const Color(0xFF2D6A4F)), // Green
                  _colorCircle(
                      context, settings, const Color(0xFF1976D2)), // Blue
                  _colorCircle(
                      context, settings, const Color(0xFF9C27B0)), // Purple
                  _colorCircle(
                      context, settings, const Color(0xFFE64A19)), // Orange
                  _colorCircle(
                      context, settings, const Color(0xFFD32F2F)), // Red
                  _colorCircle(
                      context, settings, const Color(0xFF00838F)), // Teal
                  _colorCircle(
                      context, settings, const Color(0xFFC2185B)), // Pink
                  _colorCircle(context, settings,
                      const Color(0xFF3F51B5)), // Deep Indigo
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // --- FONT SIZE ---
          _sectionTitle('Font Size'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Small', style: TextStyle(fontSize: 12)),
                      Text('Normal',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: settings.textScale == 1.0
                                  ? FontWeight.bold
                                  : null)),
                      const Text('Large', style: TextStyle(fontSize: 20)),
                    ],
                  ),
                  Slider(
                    value: settings.textScale,
                    min: 0.8,
                    max: 1.3,
                    divisions: 5,
                    onChanged: (val) => settings.setTextScale(val),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // --- ABOUT ---
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: Colors.blue),
              title: const Text('About Pocket'),
              subtitle: const Text('App version and information'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
    );
  }

  Widget _colorCircle(
      BuildContext context, SettingsProvider settings, Color color) {
    final isSelected = settings.seedColor.toARGB32() == color.toARGB32();
    return GestureDetector(
      onTap: () => settings.setSeedColor(color),
      child: CircleAvatar(
        backgroundColor: color,
        radius: 20,
        child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
      ),
    );
  }
}
