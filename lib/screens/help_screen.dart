import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';

/// A plain-language user guide — no jargon, just what each part of the
/// app does and how to use it.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'How to use this app',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: const [
          _Section(
            title: '📦 What this app does',
            body: 'Packing Manifest helps you keep track of everything you '
                "pack when you're moving house. You list your boxes, tick off "
                'moving-day tasks, print a QR sticker for each box so you can '
                "scan it later to see what's inside, and keep one master list "
                'of everything. It works completely offline — nothing you '
                'type ever leaves your phone unless you choose to share it.',
          ),
          _Section(
            title: '📦 Boxes tab',
            body: 'Your main list. Tap the + button to add a box or a '
                'standalone item (something you\'re not putting in a box, '
                'like a bicycle). Tap any box in the list to see its full '
                'details, including its QR code. Use the search bar and the '
                'row of filter buttons (All, Essentials, Unpacked, Not '
                'arrived, Halt stop, No sticker) to quickly find what you need.',
          ),
          _Section(
            title: '✅ Tasks tab',
            body: 'A moving-day checklist, split into "Before moving day", '
                '"Moving day" and "After moving in". Tap the circle next to '
                'a task to tick it off. Tap "+ Add custom task" to add your '
                'own. You can also add, rename or remove whole categories '
                'from this tab.',
          ),
          _Section(
            title: '🏷️ Labels tab',
            body: 'One printable label per box, each with a QR code. Tap '
                '"Print all labels" to print them all at once. These QR '
                'codes are encrypted, on purpose — a generic QR scanner app '
                "can't read what's inside a box from its sticker, so a "
                "mover or anyone else can't snoop on your things. To "
                'actually read one later (handy once boxes are stacked and '
                "you can't read the sticker), tap \"Scan a box's QR code\" "
                "on this same tab — that opens this app's own scanner, "
                'which is the only thing that can decrypt it. It shows the box '
                'and lets you tick it Packed or Arrived on the spot. If your '
                'boxes came from two merged lists, have the merged list open '
                'when you scan.',
          ),
          _Section(
            title: '📋 Manifest tab',
            body: 'One single list of every box, for sharing with movers or '
                'keeping as a record. "Copy as text" copies a short list '
                '(just box numbers and contents) you can paste into a '
                'message. "Print" produces a fuller printed sheet with all '
                'the extra details (fragile, essentials, and so on).',
          ),
          _Section(
            title: '📦 Moves tab',
            body: 'A "move" is one relocation project — most people only '
                'ever need one, but you can start a new one for a different '
                'move. This tab lists every move you have, lets you switch '
                'between them, change one\'s name, addresses or date (tap the '
                "pencil icon next to its name), or delete one (it goes to Trash, it's not erased). "
                'This is also where Trash and Backup & merge live.',
          ),
          _Section(
            title: '✅ Mark done / Reopen',
            body: 'Once a move is fully finished, tap "Mark done" on its '
                "card. A move marked done is frozen: you can't add, edit, "
                "or delete its boxes or tasks any more (you'll see a lock "
                'banner reminding you). Tap "Reopen" any time to unfreeze it '
                'again. Nothing is lost either way — this is just a safety '
                "net so a finished move's list doesn't change by accident.",
          ),
          _Section(
            title: '🗑 Trash',
            body: "Nothing is ever deleted immediately — deleted boxes and "
                'moves land in Trash first, where you can restore them or '
                'remove them for good. "Empty trash permanently" asks you to '
                'type a confirmation word first, since that step really '
                'cannot be undone.',
          ),
          _Section(
            title: '💾 Backup & merge — sharing between two phones',
            body: 'If two people are packing the same move on separate '
                'phones: one person taps "Export this list" and sends the '
                'file to the other (over WhatsApp, email, anything). The '
                'other person opens that file — either by tapping it '
                'directly where they received it, or using "Choose file to '
                'import" here — and chooses "Merge with current list". This '
                'creates one new combined list with both people\'s boxes and '
                'tasks, each box marked with who packed it; '
                'neither person\'s original list is changed. "Export '
                'everything" and "Delete ALL data" are for backing up or '
                'wiping this phone\'s entire set of moves. Before a restore or '
                'a full wipe, the app keeps a safety copy, which you can bring '
                'back from "Safety copies" on that same screen. Safety copies '
                'go if you uninstall the app or lose the phone, so use '
                '"Export everything" now and then and keep that file somewhere '
                'else.',
          ),
          _Section(
            title: '📷 Photos',
            body: 'When adding or editing a box, tap the camera square to '
                'attach one or more photos — useful for remembering exactly '
                "what's in a box, or proving its condition. The first time "
                "you do this, the app will ask permission to use your "
                'camera and photos; this only happens once. Photos you delete '
                'are erased from the phone once they are out of Trash and no '
                'safety copy needs them.',
          ),
          _Section(
            title: '◐ Light / Dark',
            body: 'The circle icon at the top right switches between light '
                'and dark colour themes. Your choice is remembered.',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String body;
  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(fontSize: 13, color: c.sub, height: 1.4)),
        ],
      ),
    );
  }
}
