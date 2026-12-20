import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';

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
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          // Added scroll view to prevent keyboard overlap
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Icon(Icons.shield,
                  size: 60, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 20),
              const Text('Welcome to Pocket',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Create your local secure profile to get started.',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 40),

              if (_error.isNotEmpty) ...[
                Text(_error,
                    style: const TextStyle(
                        color: Colors.red, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
              ],

              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Your Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person)),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                    labelText: 'Create a 4-6 digit PIN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                    counterText: ''),
              ),
              const SizedBox(height: 16),

              const Text(
                'After creating your profile, go to Settings → Recovery Code '
                'to create a code that can reset your PIN if you forget it. '
                'You can also unlock with your fingerprint.',
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(
                  height:
                      48), // Replaced Spacer with fixed size for scroll view
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _register,
                  child: const Text('Create Profile',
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
