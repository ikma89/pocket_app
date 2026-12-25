import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/rent_cheques.dart';
import '../utils/formatters.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class RentChequesScreen extends StatelessWidget {
  const RentChequesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<RentChequesService>();
    context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'rentCheques'))),
      body: svc.cheques.isEmpty
          ? Center(
              child: FilledButton(
                onPressed: () => _setup(context),
                child: Text(S.of(context, 'setupRentCheques')),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    title: Text(
                        '${S.of(context, 'yearlyRent')}: \u20C3 ${formatMoney(svc.annualRent)}'),
                    subtitle: Text(
                        '${S.of(context, 'setAside')} \u20C3 ${formatMoney(svc.monthlySetAside)} ${S.of(context, 'everyMonth')}'),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < svc.cheques.length; i++)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        svc.cheques[i].cleared
                            ? Icons.check_circle
                            : Icons.schedule,
                        color: svc.cheques[i].cleared
                            ? Colors.green
                            : Colors.orange,
                      ),
                      title: Text('\u20C3 ${formatMoney(svc.cheques[i].amount)}'),
                      subtitle: Text(DateFormat('d MMM yyyy',
                              context.watch<SettingsProvider>().language)
                          .format(svc.cheques[i].date)),
                      trailing: Switch(
                        value: svc.cheques[i].cleared,
                        onChanged: (_) => svc.toggleCleared(i),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _setup(context),
                  child: Text(S.of(context, 'changeSetup')),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(S.of(context, 'deleteRentCheques')),
                        content: Text(S.of(context, 'deleteRentBody')),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(S.of(context, 'cancel'))),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(S.of(context, 'delete'))),
                        ],
                      ),
                    );
                    if (ok == true) await svc.clear();
                  },
                  child: Text(S.of(context, 'deleteRentSetup'),
                      style: const TextStyle(color: Colors.red)),
                ),
              ],
            ),
    );
  }

  Future<void> _setup(BuildContext context) async {
    final svc = context.read<RentChequesService>();
    final rentCtrl = TextEditingController(
        text: svc.annualRent > 0 ? svc.annualRent.toStringAsFixed(0) : '');
    var count = svc.cheques.isNotEmpty ? svc.cheques.length : 4;
    var first = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(S.of(context, 'rentCheques')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rentCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
                decoration:
                    InputDecoration(labelText: S.of(context, 'yearlyRentAed')),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: count,
                decoration: InputDecoration(
                    labelText: S.of(context, 'numberOfCheques')),
                items: [1, 2, 4, 6, 12]
                    .map((c) => DropdownMenuItem(value: c, child: Text('$c')))
                    .toList(),
                onChanged: (v) => setLocal(() => count = v ?? 4),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(S.of(context, 'firstChequeDate')),
                subtitle: Text(DateFormat('d MMM yyyy',
                        context.watch<SettingsProvider>().language)
                    .format(first)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: first,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) setLocal(() => first = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(S.of(context, 'cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(S.of(context, 'save'))),
          ],
        ),
      ),
    );
    final rent = double.tryParse(rentCtrl.text);
    if (ok == true && rent != null && rent > 0 && context.mounted) {
      await context
          .read<RentChequesService>()
          .setup(rent: rent, count: count, firstDate: first);
    }
  }
}
