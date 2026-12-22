import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import 'savings_screen.dart';
import 'recurring_screen.dart';
import 'rent_cheques_screen.dart';
import 'zakat_screen.dart';
import 'remittances_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'debts_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final items = <(IconData, String, Widget)>[
      (Icons.savings_outlined, 'savings', const SavingsScreen()),
      (Icons.receipt_long_outlined, 'incomeBills', const RecurringScreen()),
      (Icons.home_work_outlined, 'rentCheques', const RentChequesScreen()),
      (Icons.volunteer_activism_outlined, 'zakat', const ZakatScreen()),
      (Icons.send_outlined, 'moneySentAbroad', const RemittancesScreen()),
      (Icons.handshake_outlined, 'debts', const DebtsScreen()),
      (Icons.bar_chart_outlined, 'stats', const StatsScreen()),
      (Icons.settings_outlined, 'settings', const SettingsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'more'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          for (final (icon, key, screen) in items)
            Card(
              child: ListTile(
                leading: Icon(icon,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(S.of(context, key)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => screen),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
