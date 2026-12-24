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
import 'money_advisor_screen.dart';
import 'debts_screen.dart';
import 'net_worth_screen.dart';
import 'forecast_screen.dart';
import 'credit_cards_screen.dart';
import '../widgets/pocket_icon.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final items = <(String, String, Widget)>[
      ('target', 'savings', const SavingsScreen()),
      ('receipt', 'incomeBills', const RecurringScreen()),
      ('house', 'rentCheques', const RentChequesScreen()),
      ('coins', 'zakat', const ZakatScreen()),
      ('send', 'moneySentAbroad', const RemittancesScreen()),
      ('people', 'debts', const DebtsScreen()),
      ('growth', 'stats', const StatsScreen()),
      ('shield', 'moneyAdvisor', const MoneyAdvisorScreen()),
      ('balance', 'netWorth', const NetWorthScreen()),
      ('forecast', 'cashflowForecast', const ForecastScreen()),
      ('card', 'creditCards', const CreditCardsScreen()),
      ('gear', 'settings', const SettingsScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'more'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          for (final (icon, key, screen) in items)
            Card(
              child: ListTile(
                leading: PocketIcon(icon,
                    size: 28,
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
