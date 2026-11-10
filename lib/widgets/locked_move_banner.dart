import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Shown at the top of a tab when the active move is marked done, so it's
/// obvious why adding/editing is blocked there.
class LockedMoveBanner extends StatelessWidget {
  const LockedMoveBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final locked = context.watch<AppState>().activeMoveLocked;
    if (!locked) return const SizedBox.shrink();
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.chip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text('🔒', style: TextStyle(fontSize: 14, color: c.sub)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'This move is marked done — read only. Reopen it from the Moves tab to make changes.',
              style: TextStyle(fontSize: 12, color: c.sub, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

const String lockedMoveToastMessage =
    'This move is marked done — reopen it from the Moves tab to make changes.';
