import 'package:flutter/material.dart';

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const StatusPill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    final isAmber = color == const Color(0xFFF7930F);
    final background = color.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '• $text',
        style: TextStyle(
          fontSize: 12,
          color: isAmber ? const Color(0xFFF7930F) : color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
