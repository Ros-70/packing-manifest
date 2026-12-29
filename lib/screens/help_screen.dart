import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_screen.dart';

/// The user guide. When a screen, button or rule changes, change it here too:
/// test/widgets/help_screen_test.dart checks that the buttons it names exist.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      title: 'User guide',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'Tap a heading to open it. Everything works without internet, and '
            'nothing leaves this phone unless you share, copy or print it.',
            style: TextStyle(fontSize: 13, color: c.sub, height: 1.4),
          ),
          const SizedBox(height: 12),
          for (final (i, s) in helpSections.indexed)
            _SectionCard(section: s, startOpen: i == 0),
        ],
      ),
    );
  }
}

class HelpSection {
  final IconData icon;
  final String title;
  final List<String> points;
  const HelpSection(this.icon, this.title, this.points);
}

const helpSections = [
  HelpSection(Icons.flag_outlined, 'A move from start to finish', [
    'Moves tab: tap the pencil on your move and fill in the addresses and date.',
    'Boxes tab: tap "Add box" for each box and list what goes in it.',
    'Labels tab: print the labels and stick one on each box.',
    'While loading, open or scan each box and tap "Packed".',
    'At the new place, scan each box and tap "Arrived". The "Not arrived" '
        'filter on the Boxes tab then shows what is missing.',
    'When you are finished, tap "Mark done" on the Moves tab.',
  ]),
  HelpSection(Icons.inventory_2_outlined, 'Boxes', [
    'Tap a box to see its contents, photos and QR code. Tap "Edit" at the top '
        'to change it.',
    'Choose "Standalone item" for something that is not in a box, such as a '
        'bicycle.',
    'Put a comma or a new line between the items in a box, so that each one '
        'can be taken out separately.',
    'The search bar looks through numbers, rooms and contents. The buttons '
        'below it show only some boxes, such as those not packed yet. More '
        'buttons, such as "Essentials", appear when a box needs them.',
    'You are warned if two boxes have the same number.',
  ]),
  HelpSection(Icons.outbox_outlined, 'Taking things out of a stored box', [
    'Open the box, or scan its label, and tap "Take out" next to the item you '
        'removed. Tap "Put back" when it goes back in.',
    'The filter "Items taken out" on the Boxes tab lists every box with something missing, and '
        'what it is. Searching for an item shows which box it belongs in.',
    'If you took only some of an item, such as 2 of 6 plates, tap "Edit" and '
        'list them separately: "4 plates, 2 plates".',
    'This also works after a move is marked done.',
  ]),
  HelpSection(Icons.replay, 'Moving again with the same boxes', [
    'Moves tab: tap "Start a new move" and choose the old move under "Start '
        'with the boxes from".',
    'The boxes are copied with their contents and photos, as not packed and '
        'not arrived. Each starts from the room it went to last time. The old '
        'move is not changed.',
    'Whatever you took out is still marked, so you can see what to put back '
        'in which box.',
    'Labels already on the boxes still scan. Print a new one if the number, '
        'rooms or handling notes have changed.',
  ]),
  HelpSection(Icons.qr_code_2, 'Labels and scanning', [
    '"Print all labels" prints 14 to an A4 page. Print one page and try '
        'scanning it before printing the rest.',
    'To scan, tap the scan button beside the search bar, or "Scan a box '
        'label" on the Labels tab.',
    'Scanning shows the box as it is now, even if you changed it after '
        'printing the label. You can tick it off or take items out there.',
    'The number, rooms and handling notes are printed for anyone to read. The '
        'contents are only in the QR code. Ordinary scanner apps cannot read '
        'it, but another phone with Packing Manifest can.',
    'A very long list is cut short in the QR code. The app keeps all of it.',
    'For a fragile box, tap "Mark sticker applied" once its fragile sticker '
        'is on.',
  ]),
  HelpSection(Icons.checklist, 'Tasks', [
    'A checklist for the move. Tap a task to tick it, and "Add task" to add '
        'your own.',
    'The cross deletes a task at once. Tasks do not go to Trash, but you can '
        'tap "Undo" for a few seconds.',
    '"Manage categories" adds, renames or removes the headings. Tasks under a '
        'removed heading move to the first one left.',
  ]),
  HelpSection(Icons.description_outlined, 'Manifest', [
    'All your boxes in one list.',
    '"Copy as text" copies only the numbers and contents, to paste into a '
        'message.',
    '"Print" also includes rooms, handling notes and anything taken out.',
  ]),
  HelpSection(Icons.local_shipping_outlined, 'Moves', [
    'Each move has its own boxes and tasks. The other tabs show the move '
        'marked "OPEN NOW". Tap "Open this move" to change to another.',
    '"Mark done" locks a move, so its boxes and tasks cannot be changed by '
        'accident. You can still take items out of its boxes. "Reopen" '
        'unlocks it.',
    'A deleted move goes to Trash. You cannot delete your only move.',
  ]),
  HelpSection(Icons.pause_circle_outline, 'Stopping on the way', [
    'If you will open a box at a stop along the way, edit it and switch on '
        '"To be opened at the interim halt". Note what to take out there.',
    'After closing it again, switch on "Opened and repacked at the halt".',
    'The "Halt stop" filter lists these boxes.',
  ]),
  HelpSection(Icons.photo_camera_outlined, 'Photos', [
    'While adding or editing a box, tap the camera square to take a photo or '
        'choose some from your gallery. You can add a note under each.',
    'The app keeps its own smaller copies. Removing one here does not affect '
        'your gallery.',
    'A deleted box keeps its photos while it is in Trash.',
  ]),
  HelpSection(Icons.import_export, 'Backup, and packing with two phones', [
    'All your lists are only on this phone, and uninstalling the app erases '
        'them. Use "Export everything" on the Backup & merge screen regularly, '
        'and keep the file somewhere else.',
    'To bring a backup in, tap "Choose file to import". It replaces everything '
        'in the app, so it asks you to type REPLACE.',
    'To join two lists, the other person taps "Export this list" and sends '
        'you the file. Open it, or import it, and choose "Merge with current '
        'list".',
    'Merging makes one new list with the boxes and tasks from both, showing '
        'who packed each box. The two original lists stay as they were. '
        'Later changes on either phone are not shared.',
    'Before a restore or "Delete ALL data", a safety copy is kept on this '
        'phone. You can restore or delete it on the same screen.',
  ]),
  HelpSection(Icons.delete_outline, 'Trash', [
    'Deleted boxes and moves wait in Trash until you restore them or delete '
        'them forever.',
    'A box can only be restored while its move still exists.',
    'Emptying Trash cannot be undone, so it asks you to type DELETE.',
  ]),
  HelpSection(Icons.dark_mode_outlined, 'Light and dark', [
    'The button beside the help button switches between light and dark '
        'colours. The app remembers your choice.',
  ]),
];

class _SectionCard extends StatelessWidget {
  final HelpSection section;
  final bool startOpen;
  const _SectionCard({required this.section, required this.startOpen});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: c.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: ExpansionTile(
          key: PageStorageKey(section.title),
          initiallyExpanded: startOpen,
          shape: const Border(),
          collapsedIconColor: c.sub,
          iconColor: c.accent,
          leading: Icon(section.icon, color: c.accent),
          title: Text(section.title,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          children: [
            for (final point in section.points)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 10),
                      child: Icon(Icons.circle, size: 5, color: c.accent),
                    ),
                    Expanded(
                      child: Text(point,
                          style: TextStyle(fontSize: 13.5, color: c.ink, height: 1.45)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
