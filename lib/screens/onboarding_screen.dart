import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import 'tour_screen.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';
import '../models/income.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _salaryCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  int _salaryDay = 1;

  @override
  void dispose() {
    _salaryCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool save}) async {
    final db = context.read<LocalDb>();
    if (save) {
      await db.setSalaryDay(_salaryDay);
      final salary = double.tryParse(_salaryCtrl.text) ?? 0;
      if (salary > 0) {
        await db.addIncome(Income(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          amount: salary,
          source: 'Salary',
          date: DateTime.now(),
          walletId: db.activeWalletId,
        ));
      }
      final balance = double.tryParse(_balanceCtrl.text);
      if (balance != null) {
        await db.adjustBalance(balance, DateTime.now());
      }
    }
    final box = await Hive.openBox('onboarding');
    await box.put('done', true);
    if (mounted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const TourScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final ar = settings.isArabic;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('EN')),
                  ButtonSegment(value: 'ar', label: Text('عربي')),
                ],
                selected: {settings.language},
                onSelectionChanged: (s) => settings.setLanguage(s.first),
              ),
            ),
            const SizedBox(height: 32),
            PocketIcon('wallet',
                size: 76, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(S.tr(ar, 'onboardTitle'),
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(S.tr(ar, 'onboardNote'),
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            TextField(
              controller: _salaryCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
              decoration: InputDecoration(
                  labelText: S.tr(ar, 'onboardSalary'),
                  prefixText: '\u20C3 ',
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _salaryDay,
              decoration: InputDecoration(
                  labelText: S.tr(ar, 'onboardSalaryDay'),
                  border: const OutlineInputBorder()),
              items: [
                for (var d = 1; d <= 31; d++)
                  DropdownMenuItem(value: d, child: Text('$d')),
              ],
              onChanged: (v) => setState(() => _salaryDay = v ?? 1),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _balanceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
              decoration: InputDecoration(
                  labelText: S.tr(ar, 'onboardBalance'),
                  prefixText: '\u20C3 ',
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => _finish(save: true),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54)),
              child: Text(S.tr(ar, 'onboardStart'),
                  style: const TextStyle(fontSize: 17)),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _finish(save: false),
              child: Text(S.tr(ar, 'onboardSkip')),
            ),
          ],
        ),
      ),
    );
  }
}
