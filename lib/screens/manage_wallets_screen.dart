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
              title: Row(children: [
                Flexible(
                  child: Text(w.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                if (w.id == db.activeWalletId) ...[
                  const SizedBox(width: 8),
                  const Chip(
                    label: Text('Active', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ]),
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
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (w.id == db.activeWalletId)
                    const Icon(Icons.check_circle, color: Colors.green)
                  else
                    TextButton(
                      onPressed: () => db.setActiveWallet(w.id),
                      child: const Text('Use'),
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 20),
                    tooltip: 'Rename wallet',
                    onPressed: () {
                      final ctrl = TextEditingController(text: w.name);
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Rename Wallet'),
                          content: TextField(
                            controller: ctrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Wallet name',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel')),
                            FilledButton(
                                onPressed: () {
                                  db.renameWallet(w.id, ctrl.text);
                                  Navigator.pop(context);
                                },
                                child: const Text('Save')),
                          ],
                        ),
                      );
                    },
                  ),
                  if (w.id != 'main')
                    IconButton(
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
                                    db.deleteWallet(w.id,
                                        moveDataToMain: false);
                                    Navigator.pop(dialogContext);
                                  },
                                  child: const Text('Delete data too'),
                                ),
                              ],
                            ),
                          );
                        }),
                ],
              ),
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
