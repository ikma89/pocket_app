import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class ManageWalletsScreen extends StatelessWidget {
  const ManageWalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'myWallets'))),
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
                  Chip(
                    label: Text(S.of(context, 'active'),
                        style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ]),
              subtitle: Text(w.accountLast4.isEmpty
                  ? S.of(context, 'tapToLink')
                  : '${S.of(context, 'linkedEnding')} ${w.accountLast4}'),
              onTap: () {
                final ctrl = TextEditingController(text: w.accountLast4);
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text('${S.of(context, 'link')} ${w.name}'),
                    content: TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: InputDecoration(
                        labelText: S.of(context, 'bankLast4'),
                        hintText: 'e.g. 1234',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(S.of(context, 'cancel')),
                      ),
                      FilledButton(
                          onPressed: () {
                            db.setWalletAccountLast4(w.id, ctrl.text.trim());
                            Navigator.pop(context);
                          },
                          child: Text(S.of(context, 'save'))),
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
                      child: Text(S.of(context, 'use')),
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 20),
                    tooltip: S.of(context, 'renameWallet'),
                    onPressed: () {
                      final ctrl = TextEditingController(text: w.name);
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text(S.of(context, 'renameWallet')),
                          content: TextField(
                            controller: ctrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: S.of(context, 'walletName'),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(S.of(context, 'cancel')),
                            ),
                            FilledButton(
                                onPressed: () {
                                  db.renameWallet(w.id, ctrl.text);
                                  Navigator.pop(context);
                                },
                                child: Text(S.of(context, 'save'))),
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
                              title: Text(
                                  '${S.of(context, 'delete')} "${w.name}"?'),
                              content: Text(S.of(context, 'deleteWalletBody')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: Text(S.of(context, 'cancel')),
                                ),
                                TextButton(
                                  onPressed: () {
                                    db.deleteWallet(w.id, moveDataToMain: true);
                                    Navigator.pop(dialogContext);
                                  },
                                  child: Text(S.of(context, 'moveToMain')),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                      backgroundColor: Colors.red),
                                  onPressed: () {
                                    db.deleteWallet(w.id,
                                        moveDataToMain: false);
                                    Navigator.pop(dialogContext);
                                  },
                                  child: Text(S.of(context, 'deleteDataToo')),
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
              title: Text(S.of(context, 'newWallet')),
              content: TextField(
                controller: ctrl,
                decoration: InputDecoration(
                    labelText: S.of(context, 'walletName'),
                    border: const OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.of(context, 'cancel')),
                ),
                FilledButton(
                    onPressed: () {
                      if (ctrl.text.trim().isNotEmpty) {
                        db.addWallet(ctrl.text.trim());
                        Navigator.pop(context);
                      }
                    },
                    child: Text(S.of(context, 'add'))),
              ],
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: Text(S.of(context, 'addWallet')),
      ),
    );
  }
}
