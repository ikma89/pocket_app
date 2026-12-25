import 'dart:math';
import 'package:flutter/material.dart';
import 'pocket_icon.dart';

class WheelItem {
  final String icon;
  final String label;
  final VoidCallback onTap;
  const WheelItem(this.icon, this.label, this.onTap);
}

void showShortcutWheel(BuildContext context, List<WheelItem> items) {
  showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => _Wheel(items: items),
  );
}

class _Wheel extends StatefulWidget {
  final List<WheelItem> items;
  const _Wheel({required this.items});
  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  int? _held;

  @override
  Widget build(BuildContext context) {
    const size = 320.0;
    const radius = 112.0;
    return Center(
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context)
                      .colorScheme
                      .surface
                      .withValues(alpha: 0.92),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25), width: 2),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.18),
                  ),
                  child: const Icon(Icons.close, size: 28),
                ),
              ),
              for (var i = 0; i < widget.items.length; i++)
                Builder(builder: (context) {
                  final angle = -pi / 2 + i * 2 * pi / widget.items.length;
                  final held = _held == i;
                  final r = held ? radius + 18 : radius;
                  return Positioned(
                    left: size / 2 + r * cos(angle) - 34,
                    top: size / 2 + r * sin(angle) - 34,
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _held = i),
                      onTapCancel: () => setState(() => _held = null),
                      onTapUp: (_) {
                        Navigator.pop(context);
                        widget.items[i].onTap();
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: held ? 68 : 56,
                            height: held ? 68 : 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: held
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                            ),
                            child: Center(
                              child: PocketIcon(widget.items[i].icon,
                                  size: held ? 30 : 24,
                                  color: held ? Colors.white : null),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(widget.items[i].label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontWeight: held
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: held ? 13 : 11)),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
