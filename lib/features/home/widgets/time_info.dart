import 'package:flutter/material.dart';
import 'package:presentech/core/constants/app_colors.dart';

Widget timeInfo(String label, String time, IconData icon, Color color) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: muted,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                time,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: ink,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'WIB',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
      ],
    ),
  );
}
