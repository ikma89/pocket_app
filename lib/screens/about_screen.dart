import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'aboutDirhami'))),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/app_icon.png',
                  width: 96, height: 96, fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
            const Text('Dirhami',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(S.of(context, 'version'), style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 40),
            Text(
              S.of(context, 'aboutBody'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
            const Spacer(),
            Text(
              S.of(context, 'builtWith'),
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
