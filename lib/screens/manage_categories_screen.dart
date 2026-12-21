import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/local_db.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  // A curated list of icons you can choose from
  final List<IconData> _availableIcons = const [
    Icons.category,
    Icons.pets,
    Icons.fitness_center,
    Icons.sports_esports,
    Icons.child_care,
    Icons.card_giftcard,
    Icons.school,
    Icons.flight,
    Icons.directions_car,
    Icons.fastfood,
    Icons.home,
    Icons.shopping_bag,
    Icons.local_hospital,
    Icons.movie,
    Icons.subscriptions,
    Icons.bolt,
    Icons.work,
    Icons.savings,
    Icons.coffee,
    Icons.brush
  ];

  @override
  Widget build(BuildContext context) {
    final db = context.watch<LocalDb>();
    context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'customCategories'))),
      body: ListView.builder(
        // FIXED: Added bottom padding so the last item can scroll above the button
        padding:
            const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 100),
        itemCount: db.categories.length,
        itemBuilder: (context, i) {
          final cat = db.categories[i];
          // Get the stored icon codepoint, or use the default tag icon
          final iconCode = db.getCategoryIcon(cat);
          final iconData = IconData(iconCode, fontFamily: 'MaterialIcons');

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading:
                  Icon(iconData, color: Theme.of(context).colorScheme.primary),
              title: Text(
                  S.category(context.watch<SettingsProvider>().isArabic, cat),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                // Show the Icon Picker Dialog
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(
                        '${S.of(context, 'iconFor')} "${S.category(context.watch<SettingsProvider>().isArabic, cat)}"'),
                    content: SizedBox(
                      width: 300,
                      height: 300,
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10),
                        itemCount: _availableIcons.length,
                        itemBuilder: (context, idx) {
                          return InkWell(
                            onTap: () {
                              db.setCategoryIcon(
                                  cat, _availableIcons[idx].codePoint);
                              Navigator.pop(context);
                            },
                            child: Icon(_availableIcons[idx], size: 30),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(S.of(context, 'deleteCategory')),
                      content: Text(
                          '${S.of(context, 'deleteCategoryBody1')} "${S.category(context.watch<SettingsProvider>().isArabic, cat)}"? ${S.of(context, 'deleteCategoryBody2')}'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(S.of(context, 'cancel'))),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.red),
                          onPressed: () {
                            db.deleteCategory(cat);
                            Navigator.pop(context);
                          },
                          child: Text(S.of(context, 'delete')),
                        ),
                      ],
                    ),
                  );
                },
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
            builder: (context) => AlertDialog(
              title: Text(S.of(context, 'newCategory')),
              content: TextField(
                controller: ctrl,
                decoration: InputDecoration(
                    labelText: S.of(context, 'categoryName'),
                    border: const OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(S.of(context, 'cancel'))),
                FilledButton(
                  onPressed: () {
                    final name = ctrl.text.trim();
                    if (name.isNotEmpty && !db.categories.contains(name)) {
                      db.addCategory(name);
                    }
                    Navigator.pop(context);
                  },
                  child: Text(S.of(context, 'add')),
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: Text(S.of(context, 'newCategory')),
      ),
    );
  }
}
