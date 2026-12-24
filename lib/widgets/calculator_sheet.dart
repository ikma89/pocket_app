import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

Future<void> showCalculatorSheet(BuildContext context,
    {void Function(double)? onResult}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _CalculatorSheet(onResult: onResult),
  );
}

class _CalculatorSheet extends StatefulWidget {
  final void Function(double)? onResult;
  const _CalculatorSheet({this.onResult});

  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  String _display = '0';
  double? _first;
  String? _op;
  bool _fresh = true;

  void _digit(String d) {
    setState(() {
      if (_fresh || _display == '0') {
        _display = d;
        _fresh = false;
      } else if (_display.length < 14) {
        _display += d;
      }
    });
  }

  void _dot() {
    if (_fresh) {
      setState(() {
        _display = '0.';
        _fresh = false;
      });
    } else if (!_display.contains('.')) {
      setState(() => _display += '.');
    }
  }

  double _calc(double a, double b, String op) {
    switch (op) {
      case '+':
        return a + b;
      case '−':
        return a - b;
      case '×':
        return a * b;
      case '÷':
        return b == 0 ? 0 : a / b;
      default:
        return b;
    }
  }

  String _fmt(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e12) {
      return v.toInt().toString();
    }
    var s = v.toStringAsFixed(4);
    while (s.contains('.') && s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    return s;
  }

  void _operator(String op) {
    final current = double.tryParse(_display) ?? 0;
    setState(() {
      if (_first != null && _op != null && !_fresh) {
        final result = _calc(_first!, current, _op!);
        _first = result;
        _display = _fmt(result);
      } else {
        _first = current;
      }
      _op = op;
      _fresh = true;
    });
  }

  void _equals() {
    if (_first == null || _op == null) return;
    final current = double.tryParse(_display) ?? 0;
    final result = _calc(_first!, current, _op!);
    setState(() {
      _display = _fmt(result);
      _first = null;
      _op = null;
      _fresh = true;
    });
  }

  void _clear() {
    setState(() {
      _display = '0';
      _first = null;
      _op = null;
      _fresh = true;
    });
  }

  void _back() {
    setState(() {
      if (_display.length <= 1) {
        _display = '0';
        _fresh = true;
      } else {
        _display = _display.substring(0, _display.length - 1);
      }
    });
  }

  Widget _btn(String label, VoidCallback onTap,
      {bool accent = false, bool wide = false}) {
    return Expanded(
      flex: wide ? 2 : 1,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 56),
            backgroundColor: accent
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            foregroundColor: accent
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: onTap,
          child: Text(label,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              _op == null ? '' : '${_fmt(_first ?? 0)} $_op',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(_display,
                style: const TextStyle(
                    fontSize: 44, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _btn('C', _clear, accent: true),
            _btn('⌫', _back),
            _btn('÷', () => _operator('÷')),
            _btn('×', () => _operator('×')),
          ]),
          Row(children: [
            _btn('7', () => _digit('7')),
            _btn('8', () => _digit('8')),
            _btn('9', () => _digit('9')),
            _btn('−', () => _operator('−')),
          ]),
          Row(children: [
            _btn('4', () => _digit('4')),
            _btn('5', () => _digit('5')),
            _btn('6', () => _digit('6')),
            _btn('+', () => _operator('+')),
          ]),
          Row(children: [
            _btn('1', () => _digit('1')),
            _btn('2', () => _digit('2')),
            _btn('3', () => _digit('3')),
            _btn('=', _equals, accent: true),
          ]),
          Row(children: [
            _btn('0', () => _digit('0'), wide: true),
            _btn('.', _dot),
            const Expanded(child: SizedBox()),
          ]),
          if (widget.onResult != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  _equals();
                  final v = double.tryParse(_display) ?? 0;
                  widget.onResult!(v);
                  Navigator.pop(context);
                },
                child: Text(S.tr(
                    context.read<SettingsProvider>().isArabic, 'useAmount')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
