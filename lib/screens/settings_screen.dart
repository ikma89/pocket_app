import 'package:flutter/material.dart';
import '../utils/strings.dart';
import 'statement_import_screen.dart';
import 'tour_screen.dart';
import 'faq_screen.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/settings_provider.dart';
import '../services/auth_provider.dart';
import '../services/bank_notification_service.dart';
import '../utils/bank_alert_parser.dart';
import 'package:app_settings/app_settings.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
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
        title: Text(S.of(context, 'enterYourPinToConfirm')),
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
            child: Text(S.of(context, 'cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(S.of(context, 'confirm'),
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
    final correct =
        await context.read<AuthProvider>().loginWithPin(ctrl.text.trim());
    if (!correct && context.mounted) {
      ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
        SnackBar(content: Text(S.of(context, 'wrongPinResetCancelled'))),
      );
    }
    return correct;
  }

  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>(); // NEW
    final bankAlerts = context.watch<BankNotificationService>();

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundImage: settings.avatarPath != null &&
                        File(settings.avatarPath!).existsSync()
                    ? FileImage(File(settings.avatarPath!))
                    : null,
                child: settings.avatarPath == null
                    ? Text(auth.userName.isEmpty
                        ? '?'
                        : auth.userName[0].toUpperCase())
                    : null,
              ),
              title: Text(auth.userName),
              subtitle: Text(S.of(context, 'profilePhoto')),
              trailing: settings.avatarPath == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: S.of(context, 'removePhoto'),
                      onPressed: () => settings.setAvatar(null),
                    ),
              onTap: () async {
                final picked = await ImagePicker()
                    .pickImage(source: ImageSource.gallery);
                if (picked == null) return;
                final dir = await getApplicationDocumentsDirectory();
                final dest =
                    '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
                await File(picked.path).copy(dest);
                settings.setAvatar(dest);
              },
            ),
          ),
          const SizedBox(height: 20),
          // --- CUSTOMIZATION ---
          _sectionTitle(S.tr(settings.isArabic, 'money')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.pie_chart, color: Colors.orange),
                  title: Text(S.tr(settings.isArabic, 'manageBudgets')),
                  subtitle:
                      Text(S.of(context, 'setMonthlyLimitsForYourCategories')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const BudgetScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category, color: Colors.blue),
                  title: Text(S.tr(settings.isArabic, 'manageCategories')),
                  subtitle:
                      Text(S.of(context, 'addEditOrDeleteExpenseCategories')),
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
                  subtitle: Text(S.of(context, 'cashBankCreditCardEtc')),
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
                  subtitle: Text(settings.isArabic
                      ? 'تبدأ دورة الراتب في اليوم ${context.watch<LocalDb>().salaryDay}'
                      : 'Salary cycle starts on day ${context.watch<LocalDb>().salaryDay}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final db = context.read<LocalDb>();
                    final picked = await showDialog<int>(
                      context: context,
                      builder: (ctx) => SimpleDialog(
                        title: Text(S.of(context, 'salaryDay')),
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
                  leading: const Icon(Icons.language),
                  title: Text(S.tr(settings.isArabic, 'language')),
                  subtitle: Text(settings.isArabic ? 'العربية' : 'English'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final toArabic = !settings.isArabic;
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(S.of(context, 'changeLanguage')),
                        content: Text(S.of(context,
                            toArabic ? 'changeToArabic' : 'changeToEnglish')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(S.of(context, 'cancel')),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(S.of(context, 'change')),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      settings.setLanguage(toArabic ? 'ar' : 'en');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- REPORTS & DATA ---
          // --- BANK ALERTS ---
          _sectionTitle(S.of(context, 'bankAlerts')),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.notifications_active, color: Colors.teal),
              title: Text(S.of(context, 'bankNotificationCapture')),
              subtitle: Text(bankAlerts.pending.isEmpty
                  ? settings.isArabic
                      ? 'تم التقاط ${bankAlerts.alerts.length} تنبيه'
                      : '${bankAlerts.alerts.length} raw alert(s) captured'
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
                  title: Text(S.of(context, 'notificationAccess')),
                  subtitle:
                      Text(S.of(context, 'allowDirhamiToReadBankAppAlerts')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => bankAlerts.requestPermission(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.battery_saver, color: Colors.green),
                  title: Text(S.of(context, 'batteryNoRestrictions')),
                  subtitle: Text(
                      S.of(context, 'soAndroidDoesNotStopBankAlertCapture')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(
                      type: AppSettingsType.batteryOptimization),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.power_settings_new,
                      color: Colors.deepOrange),
                  title: Text(S.of(context, 'autostartAppInfo')),
                  subtitle: Text(S.of(
                      context, 'enableAutostartForDirhamiIfYourPhoneShowsIt')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications, color: Colors.blue),
                  title: Text(S.of(context, 'notificationSettings')),
                  subtitle: Text(S.of(
                      context, 'allowDirhamiNotificationsAndCheckAlertAccess')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => AppSettings.openAppSettings(
                      type: AppSettingsType.notification),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm, color: Colors.deepPurple),
                  title: Text(S.of(context, 'alarmsReminders')),
                  subtitle: Text(S.of(context, 'allowDirhamiToNotifyYouOnTime')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Permission.scheduleExactAlarm.request(),
                ),
                const Divider(height: 1),
                _soundTile(context, settings, 'bank', 'bankSound',
                    settings.bankSound),
                const Divider(height: 1),
                _soundTile(context, settings, 'reminder', 'reminderSound',
                    settings.reminderSound),
                const Divider(height: 1),
                _soundTile(context, settings, 'budget', 'budgetSound',
                    settings.budgetSound),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(S.of(context, 'dataReports')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file, color: Colors.teal),
                  title: Text(S.of(context, 'importStatement')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StatementImportScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.ios_share, color: Colors.red),
                  title: Text(S.of(context, 'exportOptions')),
                  subtitle: Text(S.of(context, 'exportPeriod')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showExportSheet(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_upload, color: Colors.blue),
                  title: Text(S.of(context, 'backupAppDataJson')),
                  subtitle: Text(
                      S.of(context, 'saveACompleteBackupFileToRestoreLater')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    BackupService.exportBackup(context.read<LocalDb>());
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.folder_outlined, color: Colors.teal),
                  title: Text(S.of(context, 'saveBackupToFiles')),
                  subtitle: Text(
                    settings.isArabic
                        ? 'اختر مجلداً في هاتفك لحفظ النسخة الاحتياطية'
                        : 'Choose a folder on your phone to save the backup',
                  ),
                  onTap: () async {
                    final saved = await BackupService.saveBackupToFiles(
                        context.read<LocalDb>());
                    if (saved && context.mounted) {
                      ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
                        SnackBar(content: Text(S.of(context, 'backupSaved'))),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.cloud_download, color: Colors.orange),
                  title: Text(S.of(context, 'restoreAppDataJson')),
                  subtitle:
                      Text(S.of(context, 'loadDataFromAPreviousBackupFile')),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(S.of(context, 'restoreData')),
                        content: const Text(
                            'Warning: This will overwrite all current data in the app with the data from the backup file.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(S.of(context, 'cancel'))),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(S.of(context, 'restore')),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && context.mounted) {
                      final success = await BackupService.importBackup(
                          context.read<LocalDb>(), context);
                      if (success && context.mounted) {
                        ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
                          SnackBar(
                              content: Text(
                                  S.of(context, 'dataRestoredSuccessfully')),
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
          _sectionTitle(S.of(context, 'securityPreferences')),
          Card(
            child: Column(
              children: [
                // NEW: App Lock Enable/Disable Toggle
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: Text(S.of(context, 'appLockPin')),
                  subtitle: Text(
                      S.of(context, 'askForPinBiometricsWhenOpeningTheApp')),
                  value: auth.isLockEnabled,
                  onChanged: (val) async {
                    await auth.setLockEnabled(val);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: Text(S.of(context, 'recoveryCode')),
                  subtitle: Text(auth.hasRecoveryCode
                      ? (settings.isArabic
                          ? 'إنشاء رمز جديد (القديم سيتوقف عن العمل)'
                          : 'Generate a new code (the old one stops working)')
                      : 'Not set up yet — tap to create one'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final code = await auth.generateRecoveryCode();
                    if (!context.mounted) return;
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(S.of(context, 'yourRecoveryCode')),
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
                            label: Text(S.of(context, 'copy')),
                            onPressed: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: code));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Recovery code copied. Paste it somewhere safe.')),
                                );
                              }
                            },
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(S.of(context, 'iSavedIt')),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration),
                  title: Text(S.of(context, 'hapticFeedback')),
                  subtitle:
                      Text(S.of(context, 'vibrateOnActionsSaveDeleteEtc')),
                  value: settings.isHapticsEnabled,
                  onChanged: (val) => settings.setHaptics(val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: Text(S.of(context, 'shakeToHideAmounts')),
                  subtitle:
                      Text(S.of(context, 'shakeThePhoneToHideShowAllAmounts')),
                  value: settings.shakeToHide,
                  onChanged: (val) => settings.setShakeToHide(val),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // --- THEME MODE ---
          _sectionTitle(S.of(context, 'themeMode')),
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: Text(S.of(context, 'systemDefault')),
                  value: ThemeMode.system,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
                RadioListTile<ThemeMode>(
                  title: Text(S.of(context, 'lightMode')),
                  value: ThemeMode.light,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
                RadioListTile<ThemeMode>(
                  title: Text(S.of(context, 'darkMode')),
                  value: ThemeMode.dark,
                  groupValue: settings.themeMode,
                  onChanged: (val) => settings.setThemeMode(val!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- APP THEME ---
          _sectionTitle(S.of(context, 'appTheme')),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  secondary:
                      const Icon(Icons.auto_awesome, color: Color(0xFFC9A227)),
                  title: Text(S.of(context, 'dirham')),
                  subtitle: Text(S.of(context, 'navyGoldWithBackground')),
                  value: 'dirham',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  secondary: const Icon(Icons.circle_outlined,
                      color: Color(0xFF0F766E)),
                  title: Text(S.of(context, 'minimal')),
                  subtitle: Text(S.of(context, 'plainBlackWhiteTealAccent')),
                  value: 'minimal',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  secondary: const Icon(Icons.wb_sunny_outlined,
                      color: Color(0xFFB08968)),
                  title: Text(S.of(context, 'sand')),
                  subtitle: Text(S.of(context, 'warmDesertTones')),
                  value: 'sand',
                  groupValue: settings.themePreset,
                  onChanged: (val) => settings.setThemePreset(val!),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Radio<String>(
                    value: 'custom',
                    groupValue: settings.themePreset,
                    onChanged: (_) {},
                  ),
                  title: Text(S.of(context, 'myPhoto')),
                  trailing: const Icon(Icons.photo_outlined,
                      color: Colors.purple),
                  onTap: () async {
                    if (settings.themePreset == 'custom') {
                      final change = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          content: Text(S.tr(
                              context.read<SettingsProvider>().isArabic,
                              'changeBackground')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(S.tr(
                                    context.read<SettingsProvider>().isArabic,
                                    'cancel'))),
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(S.tr(
                                    context.read<SettingsProvider>().isArabic,
                                    'yes'))),
                          ],
                        ),
                      );
                      if (change != true) return;
                    }
                    final picked = await ImagePicker()
                        .pickImage(source: ImageSource.gallery);
                    if (picked == null) return;
                    final dir = await getApplicationDocumentsDirectory();
                    final dest =
                        '${dir.path}/custom_bg_${DateTime.now().millisecondsSinceEpoch}.jpg';
                    await File(picked.path).copy(dest);
                    settings.setCustomBg(dest);
                    settings.setThemePreset('custom');
                  },
                ),
                if (settings.themePreset == 'custom') ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(children: [
                      Text(S.of(context, 'dimBackground')),
                      Expanded(
                        child: Slider(
                          value: settings.bgDim,
                          min: 0,
                          max: 0.85,
                          onChanged: settings.setBgDim,
                        ),
                      ),
                    ]),
                  ),
                ],
              ],
            ),
          ),

          // --- APP ICON ---
          _sectionTitle(S.of(context, 'appIcon')),
          Card(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final name in ['symbol', 'wallet', 'wallet_circle', 'coin'])
                  InkWell(
                    onTap: () async {
                      try {
                        await const MethodChannel('dirhami/icon')
                            .invokeMethod('setIcon', name);
                      } catch (_) {}
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset('assets/icons/icon_$name.png',
                            width: 56, height: 56, fit: BoxFit.cover),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // --- FONT SIZE ---
          _sectionTitle(S.of(context, 'fontSize')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(S.of(context, 'small'),
                          style: TextStyle(fontSize: 12)),
                      Text(S.of(context, 'normal'),
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: settings.textScale == 1.0
                                  ? FontWeight.bold
                                  : null)),
                      Text(S.of(context, 'large'),
                          style: TextStyle(fontSize: 20)),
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
                  title: Text(S.of(context, 'resetNumbersOnly')),
                  subtitle: Text(
                    settings.isArabic
                        ? 'احذف المصروفات والدخل والميزانيات والأهداف والفواتير. تبقى المحافظ والفئات.'
                        : 'Delete expenses, income, budgets, goals and bills. Wallets and categories stay.',
                  ),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(S.of(context, 'resetNumbers')),
                        content: const Text(
                            'All expenses, income, budgets, goals, recurring items and reminders will be deleted. Wallets, categories and your PIN stay. This cannot be undone.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(S.of(context, 'cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(S.of(context, 'reset'),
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
                        ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
                          SnackBar(
                              content: Text(S.of(context, 'numbersReset'))),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.warning_amber, color: Colors.red),
                  title: Text(S.of(context, 'factoryReset')),
                  subtitle: Text(settings.isArabic
                      ? 'احذف كل شيء، بما في ذلك الفئات المخصصة والمحافظ والرقم السري. كتثبيت جديد.'
                      : 'Delete everything, including custom categories, wallets and PIN. Like a fresh install.'),
                  onTap: () async {
                    final first = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(S.of(context, 'factoryReset')),
                        content: Text(S.of(context, 'factoryResetBody')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(S.of(context, 'cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(S.of(context, 'continue'),
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (first != true || !context.mounted) return;
                    final second = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(S.of(context, 'areYouAbsolutelySure')),
                        content: const Text(
                            'Last chance. There is no undo and no backup unless you made one.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(S.of(context, 'cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(S.of(context, 'deleteEverything'),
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
              leading: const Icon(Icons.play_circle_outline, color: Colors.teal),
              title: Text(S.of(context, 'tourReplay')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const TourScreen())),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.help_outline, color: Colors.orange),
              title: const Text('FAQ'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FaqScreen())),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: Colors.blue),
              title: Text(S.of(context, 'aboutDirhami')),
              subtitle: Text(S.of(context, 'appVersionAndInformation')),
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

  void _showExportSheet(BuildContext context) {
    final db = context.read<LocalDb>();
    final ar = context.read<SettingsProvider>().isArabic;
    var period = 0;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          (DateTime, DateTime, String) range() {
            final now = DateTime.now();
            switch (period) {
              case 1:
                final end = db.cycleStart(now);
                return (
                  db.cycleStart(end.subtract(const Duration(days: 1))),
                  end,
                  'Last cycle'
                );
              case 2:
                return (
                  DateTime(now.year, 1, 1),
                  DateTime(now.year + 1, 1, 1),
                  '${now.year}'
                );
              case 3:
                return (DateTime(2000), DateTime(2100), 'All');
              default:
                return (db.cycleStart(now), db.cycleEnd(now), 'This cycle');
            }
          }

          final labels = ['thisCycle', 'lastCycle', 'thisYear', 'all'];
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.tr(ar, 'exportOptions'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      ChoiceChip(
                        label: Text(S.tr(ar, labels[i])),
                        selected: period == i,
                        onSelected: (_) => setSheetState(() => period = i),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('PDF'),
                      onPressed: () {
                        final (start, end, label) = range();
                        Navigator.pop(ctx);
                        PdfService.generateRangeReport(db, start, end, label);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.table_chart),
                      label: const Text('CSV'),
                      onPressed: () {
                        final (start, end, _) = range();
                        Navigator.pop(ctx);
                        CsvExporter.exportData(db, start: start, end: end);
                      },
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _soundTile(BuildContext context, SettingsProvider settings,
      String which, String labelKey, String current) {
    const options = {
      'pocket_coin': 'soundCoin',
      'pocket_reminder': 'soundChime',
      'pocket_warning': 'soundWarning',
      'default': 'soundDefault',
    };
    return ListTile(
      leading: const Icon(Icons.music_note, color: Colors.teal),
      title: Text(S.of(context, labelKey)),
      subtitle: Text(S.of(context, options[current] ?? 'soundDefault')),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        showModalBottomSheet(
          context: context,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in options.entries)
                  ListTile(
                    leading: Icon(e.key == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
                    title: Text(S.tr(
                        context.read<SettingsProvider>().isArabic, e.value)),
                    onTap: () {
                      settings.setSound(which, e.key);
                      if (e.key != 'default') {
                        AudioPlayer()
                            .play(AssetSource('sounds/${e.key}.wav'));
                      }
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
