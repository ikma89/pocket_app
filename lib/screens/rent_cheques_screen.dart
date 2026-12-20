import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/rent_cheques.dart';
import '../utils/formatters.dart';

class RentChequesScreen extends StatelessWidget {
  const RentChequesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<RentChequesService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Rent Cheques')),
      body: svc.cheques.isEmpty
          ? Center(
              child: FilledButton(
                onPressed: () => _setup(context),
                child: const Text('Set up rent cheques'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    title:
                        Text('Yearly rent: AED ${formatMoney(svc.annualRent)}'),
                    subtitle: Text(
                        'Set aside AED ${formatMoney(svc.monthlySetAside)} every month'),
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
                      title: Text('AED ${formatMoney(svc.cheques[i].amount)}'),
                      subtitle: Text(
                          DateFormat('d MMM yyyy').format(svc.cheques[i].date)),
                      trailing: Switch(
                        value: svc.cheques[i].cleared,
                        onChanged: (_) => svc.toggleCleared(i),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _setup(context),
                  child: const Text('Change setup'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete rent cheques?'),
                        content: const Text(
                            'This removes the rent setup and all cheques.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel')),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (ok == true) await svc.clear();
                  },
                  child: const Text('Delete rent setup',
                      style: TextStyle(color: Colors.red)),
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
          title: const Text('Rent cheques'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rentCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Yearly rent (AED)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: count,
                decoration:
                    const InputDecoration(labelText: 'Number of cheques'),
                items: [1, 2, 4, 6, 12]
                    .map((c) => DropdownMenuItem(value: c, child: Text('$c')))
                    .toList(),
                onChanged: (v) => setLocal(() => count = v ?? 4),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('First cheque date'),
                subtitle: Text(DateFormat('d MMM yyyy').format(first)),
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
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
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
