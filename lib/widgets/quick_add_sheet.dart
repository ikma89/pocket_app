import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../models/expense.dart';
import '../utils/strings.dart';

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key});

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _category = 'Food';

  bool get _ar => context.read<SettingsProvider>().isArabic;

  void _save() {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
          SnackBar(content: Text(S.tr(_ar, 'validAmount'))));
      return;
    }

    // Haptics check
    if (context.read<SettingsProvider>().isHapticsEnabled) {
      HapticFeedback.lightImpact();
    }

    final db = context.read<LocalDb>();
    db.addExpense(Expense(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      walletId: db.activeWalletId,
      amount: amount,
      category: _category,
      note: _noteCtrl.text.trim(),
      date: DateTime.now(),
    ));

    Navigator.pop(context);
    ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
      SnackBar(
        content: Text('${S.tr(_ar, 'savedFor')} \u20C3 $amount ${S.tr(_ar, 'forCategory')} ${S.category(_ar, _category)}'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(S.of(context, 'quickExpense'),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          const SizedBox(height: 8),

          // Amount Field
          TextField(
            controller: _amountCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [AmountLimitFormatter()],
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              prefixText: '\u20C3 ',
              hintText: '0.00',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),

          // Note Field
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: S.of(context, 'noteOptional'),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.edit),
            ),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 16),

          // Category Chips
          Text(S.of(context, 'category'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: context.read<LocalDb>().categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = context.read<LocalDb>().categories[i];
                return ChoiceChip(
                  label: Text(S.category(context.watch<SettingsProvider>().isArabic, cat)),
                  selected: _category == cat,
                  onSelected: (val) {
                    setState(() => _category = cat);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Save Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _save,
              child: Text(S.of(context, 'saveExpense'), style: const TextStyle(fontSize: 16)),
            ),
          )
        ],
      ),
    );
  }
}
