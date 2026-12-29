import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/box_items.dart';
import '../engine/engine.dart';
import '../models/box_item.dart';
import '../models/photo.dart';
import '../services/photo_picker_service.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/photo_thumb.dart';
import '../widgets/toast.dart';

Future<void> showBoxSheet(BuildContext context, {String? boxId}) {
  return Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => BoxSheet(boxId: boxId),
  ));
}

class BoxSheet extends StatefulWidget {
  final String? boxId;
  const BoxSheet({super.key, this.boxId});

  @override
  State<BoxSheet> createState() => _BoxSheetState();
}

class _BoxSheetState extends State<BoxSheet> {
  late BoxKind _kind;
  late final TextEditingController _number;
  late final TextEditingController _from;
  late final TextEditingController _to;
  late final TextEditingController _contents;
  late final TextEditingController _haltNotes;
  late List<BoxPhoto> _photos;
  bool _fragile = false;
  bool _sticker = false;
  bool _essential = false;
  bool _packed = false;
  bool _halt = false;
  bool _haltDone = false;
  bool _arrived = false;
  bool _mothballs = false;

  bool get _isEditing => widget.boxId != null;
  BoxItem? _original;
  late final String _savedFingerprint;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final mv = state.activeMove;
    final existing =
        widget.boxId == null ? null : mv.boxes.where((b) => b.id == widget.boxId).firstOrNull;
    _original = existing;
    _kind = existing?.kind ?? BoxKind.box;
    _number = TextEditingController(text: existing?.number ?? state.suggestNextBoxNumber());
    _from = TextEditingController(text: existing?.from ?? '');
    _to = TextEditingController(text: existing?.to ?? '');
    _contents = TextEditingController(text: existing?.contents ?? '');
    _haltNotes = TextEditingController(text: existing?.haltNotes ?? '');
    _photos = [...(existing?.photos ?? [])];
    _fragile = existing?.fragile ?? false;
    _sticker = existing?.fragileSticker ?? false;
    _essential = existing?.essential ?? false;
    _packed = existing?.packed ?? false;
    _halt = existing?.haltStop ?? false;
    _haltDone = existing?.haltDone ?? false;
    _arrived = existing?.arrived ?? false;
    _mothballs = existing?.mothballs ?? false;
    _savedFingerprint = _formFingerprint();
  }

  @override
  void dispose() {
    _number.dispose();
    _from.dispose();
    _to.dispose();
    _contents.dispose();
    _haltNotes.dispose();
    super.dispose();
  }

  Set<String> _rooms(AppState state) {
    final rooms = <String>{};
    for (final b in state.activeMove.boxes) {
      if (b.from.isNotEmpty) rooms.add(b.from);
      if (b.to.isNotEmpty) rooms.add(b.to);
    }
    return rooms;
  }

  Future<void> _addPhotos() async {
    final newPhotos = await pickAndStorePhotos(context);
    if (newPhotos.isEmpty) return;
    setState(() => _photos.addAll(newPhotos));
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  BoxItem _formBox() {
    return BoxItem(
      id: widget.boxId ?? '',
      number: _number.text.trim(),
      kind: _kind,
      from: _from.text.trim(),
      to: _to.text.trim(),
      contents: _contents.text.trim(),
      fragile: _fragile,
      fragileSticker: _fragile ? _sticker : false,
      essential: _essential,
      packed: _packed,
      haltStop: _halt,
      haltNotes: _halt ? _haltNotes.text.trim() : '',
      haltDone: _halt ? _haltDone : false,
      arrived: _arrived,
      mothballs: _mothballs,
      photos: _photos,
      sourceOwner: _original?.sourceOwner,
      labelId: _original?.labelId,
      takenOut: _original == null || _kind == BoxKind.item
          ? const []
          : takenOutAfterEdit(_original!, _contents.text.trim()),
    );
  }

  String _formFingerprint() => jsonEncode(_formBox().toJson());

  Future<void> _confirmLeave() async {
    if (_formFingerprint() == _savedFingerprint) {
      Navigator.of(context).pop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text("Your changes to this box haven't been saved."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard changes'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final box = _formBox();
    if (box.number.isEmpty) {
      showToast(context, 'Enter a box number');
      return;
    }
    final state = context.read<AppState>();
    if (!await _numberIsFineToUse(state, box.number)) return;
    await state.saveBox(box, editingId: widget.boxId);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, '${_kind == BoxKind.item ? 'Item' : 'Box'} ${_isEditing ? 'updated' : 'added'}');
  }

  /// Asks first if another box already has this number. Doesn't nag about a
  /// number that was already there when the form was opened.
  Future<bool> _numberIsFineToUse(AppState state, String number) async {
    if (sameBoxNumber(number, _original?.number ?? '')) return true;
    final other = state.activeMove.boxes
        .where((b) => b.id != widget.boxId && sameBoxNumber(b.number, number))
        .firstOrNull;
    if (other == null) return true;
    final about = [routeText(other.from, other.to), other.contents]
        .firstWhere((s) => s.isNotEmpty, orElse: () => 'nothing listed in it yet');
    final useAnyway = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('#$number is already used'),
        content: Text('Another box has this number ($about). Two labels with '
            'the same number are easy to mix up.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Use it anyway'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Change number'),
          ),
        ],
      ),
    );
    return useAnyway == true && mounted;
  }

  Future<void> _delete() async {
    final box = _original!;
    await showConfirmDialog(
      context,
      title: 'Delete this ${box.kind == BoxKind.item ? 'item' : 'box'}?',
      message:
          '#${box.number} will be moved to Trash. You can restore it from there, '
          'or it will be gone for good once you empty the trash.',
      confirmLabel: 'Delete',
      onConfirm: () async {
        await context.read<AppState>().deleteBox(box.id);
        if (!mounted) return;
        Navigator.of(context).pop();
        showToast(context, 'Moved to trash');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final c = context.colors;
    final isItem = _kind == BoxKind.item;
    final rooms = _rooms(state);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: AppScreen(
        title: _isEditing
            ? '${isItem ? 'Edit item #' : 'Edit box #'}${_original?.number ?? ''}'
            : (isItem ? 'Add standalone item' : 'Add box'),
        bottomBar: Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.chip, foregroundColor: c.ink),
                onPressed: _confirmLeave,
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk),
                onPressed: _save,
                child: Text(isItem ? 'Save item' : 'Save box'),
              ),
            ),
          ],
        ),
        body: ListView(
          key: const Key('boxSheetList'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: _SegButton(
                    label: 'Box',
                    active: !isItem,
                    onTap: () => setState(() => _kind = BoxKind.box),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegButton(
                    label: 'Standalone item',
                    active: isItem,
                    onTap: () => setState(() => _kind = BoxKind.item),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _FieldLabel(isItem ? 'Item number / tag' : 'Box number / label'),
            TextField(
              controller: _number,
              decoration: InputDecoration(
                hintText: isItem ? 'e.g. ITEM-1 or Cycle' : 'e.g. 12 or K-3',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _RoomField(label: 'From room', controller: _from, rooms: rooms)),
                const SizedBox(width: 8),
                Expanded(child: _RoomField(label: 'To room', controller: _to, rooms: rooms)),
              ],
            ),
            const SizedBox(height: 10),
            _FieldLabel(isItem ? 'Description' : 'Contents'),
            TextField(
              controller: _contents,
              maxLines: 3,
              // Autocorrect/suggestions keep the word under the cursor in a
              // "composing" state; tapping between comma-separated items to
              // place the cursor lands inside that composing region, and the
              // keyboard treats the tap as "replace this whole word" instead
              // of a plain cursor move — it looks like random word/line
              // selection. Short item lists don't need spelling suggestions
              // anyway, so turning both off avoids the problem entirely.
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                hintText: isItem
                    ? 'e.g. Hero cycle, red, helmet strapped to frame'
                    : 'e.g. Plates, pots, pans, spice jars',
              ),
            ),
            const SizedBox(height: 6),
            if (!isItem)
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 14),
                child: Text(
                  'Put a comma between items, so each can be marked as taken out later.',
                  style: TextStyle(fontSize: 12, color: c.sub),
                ),
              ),
            _FieldLabel('Photos (optional)'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  _PhotoCell(
                    key: ValueKey(_photos[i].id),
                    photo: _photos[i],
                    onRemove: () => _removePhoto(i),
                    onCaptionChanged: (v) =>
                        setState(() => _photos[i] = _photos[i].copyWith(caption: v)),
                  ),
                _AddPhotoCell(onTap: _addPhotos),
              ],
            ),
            const SizedBox(height: 14),
            _FieldLabel('Handling'),
            _SwitchCard(children: [
              _ToggleFlag(
                icon: Icons.wine_bar_outlined,
                label: 'Fragile',
                value: _fragile,
                onChanged: (v) => setState(() => _fragile = v),
              ),
              if (_fragile)
                _ToggleFlag(
                  icon: Icons.label_outline,
                  label: 'Fragile sticker is on the box',
                  value: _sticker,
                  onChanged: (v) => setState(() => _sticker = v),
                ),
              _ToggleFlag(
                icon: Icons.star_outline,
                label: 'Essentials — needed first',
                value: _essential,
                onChanged: (v) => setState(() => _essential = v),
              ),
              _ToggleFlag(
                icon: Icons.shield_outlined,
                label: 'Mothballs added',
                value: _mothballs,
                onChanged: (v) => setState(() => _mothballs = v),
              ),
              _ToggleFlag(
                icon: Icons.pause_circle_outline,
                label: 'To be opened at the interim halt',
                value: _halt,
                onChanged: (v) => setState(() => _halt = v),
              ),
              if (_halt) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('What to take out at the halt'),
                      TextField(
                        controller: _haltNotes,
                        maxLines: 2,
                        // See the Contents field above for why these are off.
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Winter clothes, spare bedsheets',
                        ),
                      ),
                    ],
                  ),
                ),
                _ToggleFlag(
                  icon: Icons.replay,
                  label: 'Opened and repacked at the halt',
                  value: _haltDone,
                  onChanged: (v) => setState(() => _haltDone = v),
                ),
              ],
            ]),
            const SizedBox(height: 14),
            _FieldLabel('Progress'),
            _SwitchCard(children: [
              _ToggleFlag(
                icon: Icons.inventory_2_outlined,
                label: 'Packed',
                value: _packed,
                onChanged: (v) => setState(() => _packed = v),
              ),
              _ToggleFlag(
                icon: Icons.home_outlined,
                label: 'Arrived at destination',
                value: _arrived,
                onChanged: (v) => setState(() => _arrived = v),
              ),
            ]),
            if (_isEditing) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: c.danger),
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline, size: 20),
                label: Text(isItem ? 'Delete item' : 'Delete box'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, left: 2),
      child: Text(text.toUpperCase(),
          style: TextStyle(fontSize: 11, color: c.sub, letterSpacing: .3)),
    );
  }
}

class _SegButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegButton({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: active ? c.accent : c.card,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: active ? c.accent : c.line),
            borderRadius: BorderRadius.circular(11),
          ),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  color: active ? c.accentInk : c.sub,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
        ),
      ),
    );
  }
}

class _RoomField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final Set<String> rooms;

  const _RoomField({required this.label, required this.controller, required this.rooms});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: controller.text),
          optionsBuilder: (v) {
            if (v.text.isEmpty) return rooms;
            return rooms.where((r) => r.toLowerCase().contains(v.text.toLowerCase()));
          },
          onSelected: (v) => controller.text = v,
          fieldViewBuilder: (context, textController, focusNode, onSubmit) {
            return TextField(
              controller: textController,
              focusNode: focusNode,
              decoration: InputDecoration(hintText: 'e.g. Kitchen'),
              onChanged: (v) => controller.text = v,
            );
          },
        ),
      ],
    );
  }
}

/// A card of [_ToggleFlag]s with a line between each.
class _SwitchCard extends StatelessWidget {
  final List<Widget> children;
  const _SwitchCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, color: c.line),
            child,
          ],
        ],
      ),
    );
  }
}

class _ToggleFlag extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleFlag({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SwitchListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      secondary: Icon(icon, size: 22, color: value ? c.accent : c.sub),
      title: Text(label, style: TextStyle(fontSize: 14, color: c.ink)),
      value: value,
      onChanged: onChanged,
      activeColor: c.accentInk,
      activeTrackColor: c.accent,
    );
  }
}

class _PhotoCell extends StatefulWidget {
  final BoxPhoto photo;
  final VoidCallback onRemove;
  final ValueChanged<String> onCaptionChanged;

  const _PhotoCell({
    super.key,
    required this.photo,
    required this.onRemove,
    required this.onCaptionChanged,
  });

  @override
  State<_PhotoCell> createState() => _PhotoCellState();
}

class _PhotoCellState extends State<_PhotoCell> {
  late final _caption = TextEditingController(text: widget.photo.caption);

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: 100,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                PhotoThumb(filename: widget.photo.filename, height: 78),
                Positioned(
                  top: 3,
                  right: 3,
                  child: GestureDetector(
                    onTap: widget.onRemove,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 12, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _caption,
              onChanged: widget.onCaptionChanged,
              style: const TextStyle(fontSize: 10.5),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Caption / note',
                contentPadding: EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPhotoCell extends StatelessWidget {
  final VoidCallback onTap;
  const _AddPhotoCell({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 100,
        height: 78,
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.add_a_photo_outlined, color: c.sub),
      ),
    );
  }
}
