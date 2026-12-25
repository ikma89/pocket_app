import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import '../services/auth_provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  String _pin = '';
  String _error = '';

  bool get _ar => context.read<SettingsProvider>().isArabic;

  @override
  void initState() {
    super.initState();
    _authenticateBiometrics();
  }

  Future<void> _authenticateBiometrics() async {
    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: S.tr(_ar, 'unlockApp'),
        options: const AuthenticationOptions(stickyAuth: true),
      );
      if (didAuthenticate && mounted) {
        context.read<AuthProvider>().unlockWithBiometrics();
      }
    } catch (e) {}
  }

  void _onKeyPress(String val) {
    final authProvider = context.read<AuthProvider>();
    final remaining = authProvider.lockoutRemaining;
    if (remaining > Duration.zero) {
      setState(() {
        _error = '${S.tr(_ar, 'tooManyAttempts')} ${remaining.inSeconds}s';
        _pin = '';
      });
      return;
    }

    if (_pin.length < authProvider.pinLength) {
      setState(() {
        _pin += val;
        _error = '';
      });

      // NEW: Auto-verify when they hit the exact PIN length
      if (_pin.length == authProvider.pinLength) {
        _verifyPin();
      }
    }
  }

  void _onBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _error = '';
      });
    }
  }

  void _verifyPin() {
    final authProvider = context.read<AuthProvider>();
    final success = authProvider.loginWithPin(_pin);
    if (!success) {
      final remaining = authProvider.lockoutRemaining;
      setState(() {
        _error = remaining > Duration.zero
            ? '${S.tr(_ar, 'tooManyAttempts')} ${remaining.inSeconds}s'
            : S.tr(_ar, 'incorrectPin');
        _pin = '';
      });
    }
  }

  // --- FORGOT PIN FLOW ---
  void _showForgotPinDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.tr(_ar, 'forgotPin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.fingerprint),
              title: Text(S.tr(_ar, 'useFingerprint')),
              subtitle: Text(S.tr(_ar, 'verifyThenNewPin')),
              onTap: () {
                Navigator.pop(context);
                _resetWithBiometrics();
              },
            ),
            ListTile(
              leading: const Icon(Icons.key_outlined),
              title: Text(S.tr(_ar, 'enterRecoveryCode')),
              subtitle: Text(S.tr(_ar, 'recoveryCodeSaved')),
              onTap: () {
                Navigator.pop(context);
                _showRecoveryCodeDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.tr(_ar, 'cancel'))),
        ],
      ),
    );
  }

  Future<void> _resetWithBiometrics() async {
    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: S.tr(_ar, 'verifyResetPin'),
        options: const AuthenticationOptions(stickyAuth: true),
      );
      if (didAuthenticate && mounted) {
        _showSetNewPinDialog();
      }
    } catch (e) {}
  }

  void _showRecoveryCodeDialog() {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.tr(_ar, 'enterRecoveryCode')),
        content: TextField(
          controller: codeCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
              labelText: 'XXXX-XXXX-XXXX', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.tr(_ar, 'cancel'))),
          FilledButton(
            onPressed: () async {
              final authProvider = context.read<AuthProvider>();
              if (authProvider.verifyRecoveryCode(codeCtrl.text)) {
                // The code is one-time: replace it immediately.
                final newCode = await authProvider.generateRecoveryCode();
                if (!context.mounted) return;
                Navigator.pop(context);
                _showSetNewPinDialog(newRecoveryCode: newCode);
              } else {
                ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(persist: false, duration: const Duration(milliseconds: 1500),
                    content: Text(S.tr(_ar, 'incorrectCode')),
                    backgroundColor: Colors.red));
              }
            },
            child: Text(S.tr(_ar, 'verify')),
          ),
        ],
      ),
    );
  }

  void _showSetNewPinDialog({String? newRecoveryCode}) {
    final newPinCtrl = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: newRecoveryCode == null,
      builder: (context) => AlertDialog(
        title: Text(S.tr(_ar, 'setNewPin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newPinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: InputDecoration(
                  labelText: S.tr(_ar, 'newPinLabel'), border: const OutlineInputBorder()),
            ),
            if (newRecoveryCode != null) ...[
              const SizedBox(height: 16),
              Text(S.tr(_ar, 'oldCodeUsedUp')),
              const SizedBox(height: 8),
              SelectableText(newRecoveryCode,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2)),
              TextButton.icon(
                icon: const Icon(Icons.copy, size: 18),
                label: Text(S.tr(_ar, 'copyNewCode')),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: newRecoveryCode));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
                      SnackBar(
                          content: Text(
                              'New recovery code copied. Paste it somewhere safe.')),
                    );
                  }
                },
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (newPinCtrl.text.length >= 4) {
                context.read<AuthProvider>().resetPin(newPinCtrl.text);
                Navigator.pop(context);
              }
            },
            child: Text(S.tr(_ar, 'savePin')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Spacer(),
                      Icon(Icons.lock_outline,
                          size: 60,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 16),
                      Text(S.of(context, 'enterPin'),
                          style: TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_error,
                          style: const TextStyle(
                              color: Colors.red, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 32),

                      // FIXED: Generates dots based on the actual PIN length
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:
                            List.generate(authProvider.pinLength, (index) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: index < _pin.length
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.transparent,
                              border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2),
                            ),
                          );
                        }),
                      ),

                      const Spacer(),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            for (var row in [
                              ['1', '2', '3'],
                              ['4', '5', '6'],
                              ['7', '8', '9']
                            ])
                              Row(
                                children: row.map((n) => _buildKey(n)).toList(),
                              ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: IconButton(
                                    icon:
                                        const Icon(Icons.fingerprint, size: 32),
                                    onPressed: _authenticateBiometrics,
                                  ),
                                ),
                                _buildKey('0'),
                                Expanded(
                                  child: IconButton(
                                    icon: const Icon(Icons.backspace_outlined,
                                        size: 28),
                                    onPressed:
                                        _pin.isNotEmpty ? _onBackspace : null,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      TextButton(
                        onPressed: _showForgotPinDialog,
                        child: Text(S.of(context, 'forgotPin')),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildKey(String val) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: InkWell(
          onTap: () => _onKeyPress(val),
          borderRadius: BorderRadius.circular(50),
          child: Container(
            height: 70,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest
                  .withAlpha(50),
            ),
            child: Text(val,
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }
}
