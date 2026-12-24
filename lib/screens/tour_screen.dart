import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';
import '../widgets/pocket_icon.dart';

class TourScreen extends StatefulWidget {
  const TourScreen({super.key});
  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  final _page = PageController();
  int _i = 0;
  static const _steps = [
    ('shield', 'tour1Title', 'tour1Body'),
    ('pie', 'tour2Title', 'tour2Body'),
    ('receipt', 'tour3Title', 'tour3Body'),
    ('grid', 'tour4Title', 'tour4Body'),
    ('wallet', 'tour5Title', 'tour5Body'),
  ];

  Future<void> _finish() async {
    final box = await Hive.openBox('onboarding');
    await box.put('tourDone', true);
    if (mounted) Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    final last = _i == _steps.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(S.of(context, 'tourSkip')),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _steps.length,
                onPageChanged: (v) => setState(() => _i = v),
                itemBuilder: (context, i) {
                  final s = _steps[i];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PocketIcon(s.$1,
                            size: 96,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 32),
                        Text(S.of(context, s.$2),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 16),
                        Text(S.of(context, s.$3),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _steps.length; i++)
                  Container(
                    width: i == _i ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: i == _i
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: last
                      ? _finish
                      : () => _page.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut),
                  child: Text(S.of(context, last ? 'tourDone' : 'tourNext')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
