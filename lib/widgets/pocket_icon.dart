import 'package:flutter/material.dart';

/// Khalid's line icons, extracted from his icon sheet.
/// Names: shield, coins, target, wallet, growth.
class PocketIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  const PocketIcon(this.name, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/$name.png',
      width: size,
      height: size,
      color: color ?? IconTheme.of(context).color,
      colorBlendMode: BlendMode.srcIn,
    );
  }
}
