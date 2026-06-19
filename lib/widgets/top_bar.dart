import 'package:flutter/material.dart';

/// Top application bar with app name and environment switcher placeholder.
class HitchTopBar extends StatelessWidget implements PreferredSizeWidget {
  const HitchTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      toolbarHeight: 48,
      titleSpacing: 16,
      backgroundColor: colorScheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          // ── App name ────────────────────────────────────────────
          Text(
            'hitch',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: colorScheme.primary,
                ),
          ),
          Text(
            '  — API Client',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.45),
                ),
          ),
        ],
      ),
      actions: [
        // ── Environment switcher placeholder ──────────────────────
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: DropdownButton<String>(
            value: null,
            hint: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.public_outlined,
                  size: 16,
                  color: colorScheme.onSurface.withValues(alpha: 0.35),
                ),
                const SizedBox(width: 6),
                Text(
                  'No Environment',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.35),
                      ),
                ),
              ],
            ),
            underline: const SizedBox.shrink(),
            items: const [],
            onChanged: null, // disabled for now
          ),
        ),
      ],
    );
  }
}
