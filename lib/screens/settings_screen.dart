import 'package:flutter/material.dart';
import '../utils/strings.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../services/auth_provider.dart';
import '../services/bank_notification_service.dart';
import '../utils/bank_alert_parser.dart';
import 'package:app_settings/app_settings.dart';
import '../widgets/bank_review_dialog.dart';
import '../services/local_db.dart';
import '../utils/pdf_service.dart';
import '../utils/csv_exporter.dart';
import '../utils/backup_service.dart';
import 'manage_categories_screen.dart';
import 'manage_wallets_screen.dart';
import 'budget_screen.dart';
import 'about_screen.dart';
import 'rent_cheques_screen.dart';
import 'zakat_screen.dart';
import 'remittances_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Future<bool> _confirmWithPin(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter your PIN to confirm'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
    final correct =
        await context.read<AuthProvider>().loginWithPin(ctrl.text.trim());
    if (!correct && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wrong PIN. Reset cancelled.')),
      );
    }
    return correct;
  }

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
          _sectionTitle(S.tr(settings.isArabic, 'money')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.pie_chart, color: Colors.orange),
                  title: Text(S.tr(settings.isArabic, 'manageBudgets')),
                  subtitle:
                      const Text('Set monthly limits for your categories'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const BudgetScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category, color: Colors.blue),
                  title: Text(S.tr(settings.isArabic, 'manageCategories')),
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
                  title: Text(S.tr(settings.isArabic, 'manageWallets')),
                  subtitle: const Text('Cash, Bank, Credit Card, etc.'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManageWalletsScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: Text(S.tr(settings.isArabic, 'salaryDay')),
                  subtitle: Text(
                      'Salary cycle starts on day ${context.watch<LocalDb>().salaryDay}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final db = context.read<LocalDb>();
                    final picked = await showDialog<int>(
                      context: context,
                      builder: (ctx) => SimpleDialog(
                        title: const Text('Salary day'),
                        children: [
                          for (var d = 1; d <= 31; d++)
                            SimpleDialogOption(
                              onPressed: () => Navigator.pop(ctx, d),
                              child: Text(d == 1 ? '1 (calendar month)' : '$d'),
                            ),
                        ],
                      ),
                    );
                    if (picked != null) db.setSalaryDay(picked);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.home_work_outlined),
                  title: Text(S.tr(settings.isArabic, 'rentCheques')),
                  subtitle: const Text('Track yearly rent cheques'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RentChequesScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.volunteer_activism_outlined),
                  title: Text(S.tr(settings.isArabic, 'zakat')),
                  subtitle: const Text('2.5% above nisab'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ZakatScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.send_outlined),
                  title: Text(S.tr(settings.isArabic, 'sentAbroad')),
                  subtitle: const Text('Remittance tracking'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RemittancesScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(S.tr(settings.isArabic, 'language')),
                  subtitle: Text(settings.isArabic ? 'العربية' : 'English'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    settings.setLanguage(settings.isArabic ? 'en' : 'ar');
                  },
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
              onTap: () => showBankReviewDialog(context),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_active,
                      color: Colors.teal),
                  title: const Text('Notification Access'),
                  subtitle: const Text('Allow Pocket to read bank app alerts'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => bankAlerts.requestPermission(),
                ),
                const Divider(height: 1),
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
          _sectionTitle('Data & Reports'),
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
                      const Icon(Icons.folder_outlined, color: Colors.teal),
                  title: const Text('Save Backup to Files'),
                  subtitle: const Text(
                      'Choose a folder on your phone to save the backup'),
                  onTap: () async {
                    final saved = await BackupService.saveBackupToFiles(
                        context.read<LocalDb>());
                    if (saved && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Backup saved.')),
                      );
                    }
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
          _sectionTitle('Security & Preferences'),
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
                          TextButton.icon(
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Copy'),
                            onPressed: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: code));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Recovery code copied. Paste it somewhere safe.')),
                                );
                              }
                            },
                          ),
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
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Shake to Hide Amounts'),
                  subtitle:
                      const Text('Shake the phone to hide/show all amounts'),
                  value: settings.shakeToHide,
                  onChanged: (val) => settings.setShakeToHide(val),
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

          // --- APP THEME ---
          _sectionTitle('App Theme'),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  secondary:
                      const Icon(Icons.auto_awesome, color: Color(0xFFC9A227)),
                  title: const Text('Dirham'),
                  subtitle: const Text('Navy & gold with background'),
                  value: 'dirham',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  secondary: const Icon(Icons.circle_outlined,
                      color: Color(0xFF0F766E)),
                  title: const Text('Minimal'),
                  subtitle: const Text('Plain black & white, teal accent'),
                  value: 'minimal',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  secondary: const Icon(Icons.wb_sunny_outlined,
                      color: Color(0xFFB08968)),
                  title: const Text('Sand'),
                  subtitle: const Text('Warm desert tones'),
                  value: 'sand',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
              ],
            ),
          ),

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
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.restart_alt, color: Colors.orange),
                  title: const Text('Reset Numbers Only'),
                  subtitle: const Text(
                      'Delete expenses, income, budgets, goals and bills. Wallets and categories stay.'),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset numbers?'),
                        content: const Text(
                            'All expenses, income, budgets, goals, recurring items and reminders will be deleted. Wallets, categories and your PIN stay. This cannot be undone.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Reset',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (ok == true &&
                        context.mounted &&
                        await _confirmWithPin(context) &&
                        context.mounted) {
                      await context.read<LocalDb>().resetNumbers();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Numbers reset.')),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.warning_amber, color: Colors.red),
                  title: const Text('Factory Reset'),
                  subtitle: const Text(
                      'Delete everything, including custom categories, wallets and PIN. Like a fresh install.'),
                  onTap: () async {
                    final first = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Factory reset?'),
                        content: const Text(
                            'EVERYTHING will be deleted: all numbers, custom categories, extra wallets, your PIN and recovery code. The app returns to first-time setup. This cannot be undone.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Continue',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (first != true || !context.mounted) return;
                    final second = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Are you absolutely sure?'),
                        content: const Text(
                            'Last chance. There is no undo and no backup unless you made one.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Delete everything',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (second == true &&
                        context.mounted &&
                        await _confirmWithPin(context) &&
                        context.mounted) {
                      await context.read<LocalDb>().resetAllData();
                      if (context.mounted) {
                        await context.read<AuthProvider>().factoryReset();
                      }
                    }
                  },
                ),
              ],
            ),
          ),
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
