import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import '../utils/formatters.dart';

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
          final active = w.id == db.activeWalletId;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading:
                  const Icon(Icons.account_balance_wallet, color: Colors.blue),
              title: Text(w.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  '${currencyFlags[db.walletCurrency(w.id)] ?? ''} ${db.walletCurrency(w.id)} • ${w.accountLast4.isEmpty ? S.of(context, 'tapToLink') : '${S.of(context, 'linkedEnding')} ${w.accountLast4}'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (active)
                  const Icon(Icons.check_circle, color: Colors.green),
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _showOptions(context, db, w.id, w.name,
                      w.accountLast4, active),
                ),
              ]),
              onTap: () => _link(context, db, w.id, w.name, w.accountLast4),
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
                maxLength: 20,
                decoration: InputDecoration(
                    labelText: S.of(context, 'walletName'),
                    counterText: '',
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

  void _showOptions(BuildContext context, LocalDb db, String id, String name,
      String last4, bool active) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (!active)
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(S.of(ctx, 'use')),
              onTap: () {
                Navigator.pop(ctx);
                db.setActiveWallet(id);
              },
            ),
          ListTile(
            leading: Text(currencyFlags[db.walletCurrency(id)] ?? '',
                style: const TextStyle(fontSize: 20)),
            title: Text(S.of(ctx, 'currency')),
            onTap: () {
              Navigator.pop(ctx);
              _pickCurrency(context, db, id);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(S.of(ctx, 'renameWallet')),
            onTap: () {
              Navigator.pop(ctx);
              _rename(context, db, id, name);
            },
          ),
          if (id != 'main')
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(S.of(ctx, 'delete'),
                  style: const TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _delete(context, db, id, name);
              },
            ),
        ]),
      ),
    );
  }

  void _pickCurrency(BuildContext context, LocalDb db, String walletId) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView(
        children: [
          for (final e in currencyFlags.entries)
            ListTile(
              leading: Text(e.value, style: const TextStyle(fontSize: 22)),
              title: Text(e.key),
              trailing: db.walletCurrency(walletId) == e.key
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                db.setWalletCurrency(walletId, e.key);
                Navigator.pop(ctx);
              },
            ),
        ],
      ),
    );
  }

  void _rename(BuildContext context, LocalDb db, String id, String name) {
    final ctrl = TextEditingController(text: name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(S.of(context, 'renameWallet')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 20,
          decoration: InputDecoration(
            labelText: S.of(context, 'walletName'),
                    counterText: '',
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
                db.renameWallet(id, ctrl.text);
                Navigator.pop(context);
              },
              child: Text(S.of(context, 'save'))),
        ],
      ),
    );
  }

  void _link(BuildContext context, LocalDb db, String id, String name,
      String last4) {
    final ctrl = TextEditingController(text: last4);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${S.of(context, 'link')} $name'),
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
                db.setWalletAccountLast4(id, ctrl.text.trim());
                Navigator.pop(context);
              },
              child: Text(S.of(context, 'save'))),
        ],
      ),
    );
  }

  void _delete(BuildContext context, LocalDb db, String id, String name) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${S.of(context, 'delete')} "$name"?'),
        content: Text(S.of(context, 'deleteWalletBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context, 'cancel')),
          ),
          TextButton(
            onPressed: () {
              db.deleteWallet(id, moveDataToMain: true);
              Navigator.pop(dialogContext);
            },
            child: Text(S.of(context, 'moveToMain')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              db.deleteWallet(id, moveDataToMain: false);
              Navigator.pop(dialogContext);
            },
            child: Text(S.of(context, 'deleteDataToo')),
          ),
        ],
      ),
    );
  }
}
