import 'package:flutter/material.dart';

class StatCard extends StatelessWidget {
  final String title, value, detail;
  final IconData icon;
  final Color color;
  const StatCard(
      {super.key,
      required this.title,
      required this.value,
      required this.detail,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
        decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor)),
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 7),
                Expanded(
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(title, style: theme.textTheme.labelLarge)))
              ]),
              const SizedBox(height: 6),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700))),
              const SizedBox(height: 3),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant))),
            ])));
  }
}
