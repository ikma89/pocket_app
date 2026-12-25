import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  String _error = '';

  void _register() {
    if (_nameCtrl.text.trim().isEmpty || _pinCtrl.text.length < 4) {
      setState(() => _error = 'Please fill all fields and use a 4+ digit PIN.');
      return;
    }

    context.read<AuthProvider>().register(
          name: _nameCtrl.text.trim(),
          pin: _pinCtrl.text,
        );
  }

  @override
  @override
  void dispose() {
    _nameCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    context.watch<SettingsProvider>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          // Added scroll view to prevent keyboard overlap
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Icon(Icons.shield,
                  size: 60, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 20),
              Text(S.of(context, 'welcomeDirhami'),
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(S.of(context, 'createProfileSub'),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.75),
                      fontSize: 14)),
              const SizedBox(height: 40),

              if (_error.isNotEmpty) ...[
                Text(_error,
                    style: const TextStyle(
                        color: Colors.red, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
              ],

              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                    labelText: S.of(context, 'yourName'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.person)),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                    labelText: S.of(context, 'createPinLabel'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    counterText: ''),
              ),
              const SizedBox(height: 16),

              Text(S.of(context, 'registerNote'),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.75),
                      fontSize: 14)),

              const SizedBox(
                  height:
                      48), // Replaced Spacer with fixed size for scroll view
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _register,
                  child: Text(S.of(context, 'createProfile'),
                      style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
