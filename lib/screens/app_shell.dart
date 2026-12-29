import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../models/app_data.dart';
import '../state/app_state.dart';
import '../storage/app_store.dart';
import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';
import '../widgets/locked_move_banner.dart';
import '../widgets/toast.dart';
import 'boxes_tab.dart';
import 'help_screen.dart';
import 'labels_tab.dart';
import 'manifest_tab.dart';
import 'moves_tab.dart';
import 'tasks_tab.dart';
import 'box_sheet.dart';
import 'task_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showRecoveryNotice());
  }

  void _showRecoveryNotice() {
    if (!mounted) return;
    final state = context.read<AppState>();
    final recovery = state.loadRecovery;
    if (recovery == LoadRecovery.none) return;
    state.loadRecovery = LoadRecovery.none;
    final recovered = recovery == LoadRecovery.fromPreviousSave;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(recovered ? 'Your list was recovered' : "Your list couldn't be opened"),
        content: Text(recovered
            ? "The app's last save didn't finish, so it opened the save before "
                'it. Please check your most recent change — you may need to '
                'make it again.'
            : "The app's saved data was damaged, so it has started with an "
                'empty list. If you exported a backup, bring it back from '
                'Moves → Backup & merge → Choose file to import.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openHelp() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HelpScreen()),
    );
  }

  void _onFabPressed() {
    if (context.read<AppState>().activeMoveLocked) {
      showToast(context, lockedMoveToastMessage);
      return;
    }
    if (_tabIndex == 1) {
      showAddTaskSheet(context);
    } else {
      showBoxSheet(context, boxId: null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;
    final rt = routeText(mv.from, mv.to);
    final subParts = <String>[];
    if (rt.isNotEmpty) {
      subParts.add(mv.halt.isNotEmpty ? rt.replaceAll(' → ', ' → ${mv.halt} → ') : rt);
    } else if (mv.halt.isNotEmpty) {
      subParts.add('Halt: ${mv.halt}');
    }
    subParts.add('${mv.boxes.length} box${mv.boxes.length == 1 ? '' : 'es'}');

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset('icon/app_icon_192.png', width: 42, height: 42),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppNameText(),
                        Text(mv.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                                height: 1.25)),
                        Text(subParts.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.sub)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Light or dark',
                    icon: Icon(
                        state.data.theme == AppTheme.dark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        color: c.sub),
                    onPressed: () => context.read<AppState>().toggleTheme(),
                  ),
                  IconButton(
                    tooltip: 'User guide',
                    icon: Icon(Icons.help_outline, color: c.sub),
                    onPressed: _openHelp,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.line),
            Expanded(
              child: Stack(
                children: [
                  IndexedStack(
                    index: _tabIndex,
                    children: const [
                      BoxesTab(),
                      TasksTab(),
                      LabelsTab(),
                      ManifestTab(),
                      MovesTab(),
                    ],
                  ),
                  if (_tabIndex <= 1)
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: FloatingActionButton.extended(
                        heroTag: 'fab',
                        onPressed: _onFabPressed,
                        icon: const Icon(Icons.add),
                        label: Text(_tabIndex == 1 ? 'Add task' : 'Add box',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Boxes'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.qr_code_2), label: 'Labels'),
          NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Manifest'),
          NavigationDestination(
              icon: Icon(Icons.local_shipping_outlined),
              selectedIcon: Icon(Icons.local_shipping),
              label: 'Moves'),
        ],
      ),
    );
  }
}
