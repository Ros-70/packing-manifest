import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/box_row.dart';
import '../widgets/empty_state.dart';
import '../widgets/locked_move_banner.dart';
import 'box_detail_sheet.dart';
import 'scan_box_sheet.dart';

class BoxesTab extends StatefulWidget {
  const BoxesTab({super.key});

  @override
  State<BoxesTab> createState() => _BoxesTabState();
}

class _BoxesTabState extends State<BoxesTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static const _filters = [
    (BoxFilter.all, 'All'),
    (BoxFilter.unpacked, 'Not packed'),
    (BoxFilter.notArrived, 'Not arrived'),
    (BoxFilter.itemsOut, 'Items taken out'),
    (BoxFilter.essential, 'Essentials'),
    (BoxFilter.halt, 'Halt stop'),
    (BoxFilter.nosticker, 'No sticker'),
  ];
  static const _alwaysShown = {
    BoxFilter.all,
    BoxFilter.unpacked,
    BoxFilter.notArrived,
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final mv = state.activeMove;

    if (_searchController.text != state.boxSearchText) {
      _searchController.value = _searchController.value.copyWith(
        text: state.boxSearchText,
        selection: TextSelection.collapsed(offset: state.boxSearchText.length),
      );
    }

    final visible = sortedBoxes(mv)
        .where((b) =>
            matchesFilter(b, state.boxFilter) &&
            matchesSearch(b, state.boxSearchText))
        .toList();

    // The special filters appear only when there is a box they apply to.
    final filters = _filters
        .where((f) =>
            _alwaysShown.contains(f.$1) ||
            f.$1 == state.boxFilter ||
            mv.boxes.any((b) => matchesFilter(b, f.$1)))
        .toList();

    final needSticker = mv.boxes.where((b) => b.fragile && !b.fragileSticker).length;
    final duplicates = duplicateBoxNumbers(mv);
    final total = mv.boxes.length;
    final packed = mv.boxes.where((b) => b.packed).length;
    final arrived = mv.boxes.where((b) => b.arrived).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        const LockedMoveBanner(),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  fillColor: c.card,
                  prefixIcon: Icon(Icons.search, color: c.sub),
                  suffixIcon: state.boxSearchText.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close, color: c.sub),
                          onPressed: () => context.read<AppState>().setBoxSearchText(''),
                        ),
                  hintText: 'Search boxes, rooms, contents…',
                ),
                style: TextStyle(fontSize: 14, color: c.ink),
                onChanged: (v) => context.read<AppState>().setBoxSearchText(v),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Scan a box label',
              style: IconButton.styleFrom(
                backgroundColor: c.accentSoft,
                foregroundColor: c.accent,
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () => showScanBoxSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, i) {
              final (f, label) = filters[i];
              final active = state.boxFilter == f;
              return ChoiceChip(
                label: Text(label),
                selected: active,
                showCheckmark: false,
                onSelected: (_) => context.read<AppState>().setBoxFilter(f),
                selectedColor: c.accent,
                backgroundColor: c.chip,
                labelStyle: TextStyle(
                  color: active ? c.accentInk : c.sub,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                shape: const StadiumBorder(),
                side: BorderSide.none,
              );
            },
          ),
        ),
        if (needSticker > 0) ...[
          const SizedBox(height: 12),
          _Warning('$needSticker fragile box${needSticker == 1 ? '' : 'es'} still '
              '${needSticker == 1 ? 'needs' : 'need'} a sticker attached'),
        ],
        if (duplicates.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Warning('Used on more than one box: '
              '${duplicates.take(6).map((n) => '#$n').join(', ')}'
              '${duplicates.length > 6 ? ' and ${duplicates.length - 6} more' : ''}. '
              'Renumber them before printing labels.'),
        ],
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$packed of $total packed',
                      style: TextStyle(fontSize: 11, color: c.sub)),
                  Text('$arrived of $total arrived',
                      style: TextStyle(fontSize: 11, color: c.sub)),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : packed / total,
                  minHeight: 7,
                  backgroundColor: c.chip,
                  color: c.good,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (mv.boxes.isEmpty)
          const EmptyState(
              icon: Icons.inventory_2_outlined,
              text: 'No boxes yet. Tap "Add box" to start your list.')
        else if (visible.isEmpty)
          const EmptyState(
              icon: Icons.search_off, text: 'No boxes match this search or filter.')
        else
          for (final b in visible)
            BoxRow(
              box: b,
              onTap: () => showBoxDetailSheet(context, b.id),
            ),
      ],
    );
  }
}

class _Warning extends StatelessWidget {
  final String text;
  const _Warning(this.text);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.dangerSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: c.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  color: c.danger, fontWeight: FontWeight.w600, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
