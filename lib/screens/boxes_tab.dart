import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/engine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/box_row.dart';
import '../widgets/locked_move_banner.dart';
import 'box_detail_sheet.dart';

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
    (BoxFilter.essential, '⭐ Essentials'),
    (BoxFilter.unpacked, 'Unpacked'),
    (BoxFilter.notArrived, 'Not arrived'),
    (BoxFilter.halt, '⏸ Halt stop'),
    (BoxFilter.nosticker, '🏷️ No sticker'),
  ];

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

    final needSticker = mv.boxes.where((b) => b.fragile && !b.fragileSticker).length;
    final duplicates = duplicateBoxNumbers(mv);
    final total = mv.boxes.length;
    final packed = mv.boxes.where((b) => b.packed).length;
    final arrived = mv.boxes.where((b) => b.arrived).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        const LockedMoveBanner(),
        Container(
          decoration: BoxDecoration(
            color: c.card,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(11),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: Row(
            children: [
              Text('🔎', style: TextStyle(color: c.sub)),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Search boxes, rooms, contents…',
                    isDense: true,
                  ),
                  style: TextStyle(fontSize: 14, color: c.ink),
                  onChanged: (v) => context.read<AppState>().setBoxSearchText(v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, i) {
              final (f, label) = _filters[i];
              final active = state.boxFilter == f;
              return ChoiceChip(
                label: Text(label),
                selected: active,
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
          _Warning('⚠️ $needSticker fragile box${needSticker == 1 ? '' : 'es'} still '
              '${needSticker == 1 ? 'needs' : 'need'} a sticker attached'),
        ],
        if (duplicates.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Warning('⚠️ Used on more than one box: '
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
          _EmptyState(emoji: '📭', text: 'No boxes yet. Tap + to add your first box.')
        else if (visible.isEmpty)
          _EmptyState(emoji: '🔍', text: 'No boxes match this search or filter.')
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
      child: Text(
        text,
        style: TextStyle(
            color: c.danger, fontWeight: FontWeight.w600, fontSize: 12.5),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String emoji;
  final String text;

  const _EmptyState({required this.emoji, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 34)),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.sub)),
        ],
      ),
    );
  }
}
