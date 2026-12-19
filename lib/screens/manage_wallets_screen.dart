import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';

class ManageWalletsScreen extends StatelessWidget {
  const ManageWalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();

    return Scaffold(
      appBar: AppBar(title: const Text('My Wallets')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: db.wallets.length,
        itemBuilder: (context, i) {
          final w = db.wallets[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading:
                  const Icon(Icons.account_balance_wallet, color: Colors.blue),
              title: Text(w.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(w.accountLast4.isEmpty
                  ? 'Tap to link a bank account'
                  : 'Linked account ending ${w.accountLast4}'),
              onTap: () {
                final ctrl = TextEditingController(text: w.accountLast4);
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text('Link ${w.name}'),
                    content: TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: 'Bank account last 4 digits',
                        hintText: 'e.g. 1234',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () {
                            db.setWalletAccountLast4(w.id, ctrl.text.trim());
                            Navigator.pop(context);
                          },
                          child: const Text('Save')),
                    ],
                  ),
                );
              },
              trailing: w.id != 'main'
                  ? IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: Text('Delete "${w.name}"?'),
                            content: const Text(
                                'What should happen to this wallet\'s expenses, income and recurring items?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  db.deleteWallet(w.id, moveDataToMain: true);
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Move to Main'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  db.deleteWallet(w.id, moveDataToMain: false);
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Delete data too'),
                              ),
                            ],
                          ),
                        );
                      })
                  : const Text('Default',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final ctrl = TextEditingController();
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('New Wallet'),
              content: TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                    labelText: 'Wallet Name (e.g. Cash, Bank)',
                    border: OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () {
                      if (ctrl.text.trim().isNotEmpty) {
                        db.addWallet(ctrl.text.trim());
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Add')),
              ],
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Wallet'),
      ),
    );
  }
}
