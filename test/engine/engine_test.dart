import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/engine.dart';
import 'package:packing_manifest/models/box_item.dart';
import 'package:packing_manifest/models/move.dart';

void main() {
  group('routeText', () {
    test('both sides present', () {
      expect(routeText('Kitchen', 'Garage'), 'Kitchen → Garage');
    });
    test('only from present', () {
      expect(routeText('Kitchen', ''), 'Kitchen');
    });
    test('neither present', () {
      expect(routeText('', ''), '');
    });
  });

  group('boxSortKey', () {
    test('plain leading digits', () {
      expect(boxSortKey(BoxItem(id: '1', number: '12')), 12);
    });
    test('no leading digits sorts last', () {
      expect(boxSortKey(BoxItem(id: '1', number: 'K-3')), 999999);
    });
  });

  group('sortedBoxes', () {
    test('numeric-aware ascending, ties by string compare', () {
      final move = Move.fresh('Test')
        ..boxes.addAll([
          BoxItem(id: 'a', number: '10'),
          BoxItem(id: 'b', number: '2'),
          BoxItem(id: 'c', number: 'K-3'),
          BoxItem(id: 'd', number: '1'),
        ]);
      final sorted = sortedBoxes(move).map((b) => b.number).toList();
      expect(sorted, ['1', '2', '10', 'K-3']);
    });
  });

  group('matchesFilter', () {
    test('nosticker true when fragile and no sticker', () {
      final b = BoxItem(id: '1', number: '1', fragile: true, fragileSticker: false);
      expect(matchesFilter(b, BoxFilter.nosticker), true);
    });
    test('nosticker false when sticker applied', () {
      final b = BoxItem(id: '1', number: '1', fragile: true, fragileSticker: true);
      expect(matchesFilter(b, BoxFilter.nosticker), false);
    });
  });

  group('matchesSearch', () {
    test('case-insensitive substring match against contents', () {
      final b = BoxItem(id: '1', number: '1', contents: 'Spice jars');
      expect(matchesSearch(b, 'spice'), true);
    });
    test('empty search always matches', () {
      final b = BoxItem(id: '1', number: '1', contents: 'Spice jars');
      expect(matchesSearch(b, ''), true);
    });
  });

  group('qrTextForBox', () {
    test('includes route, move name, contents, fragile flags', () {
      final move = Move.fresh('Delhi Move');
      final box = BoxItem(
        id: '1',
        number: '12',
        from: 'Kitchen',
        to: 'Garage',
        contents: 'Plates\nCups',
        fragile: true,
        fragileSticker: false,
        essential: true,
      );
      final text = qrTextForBox(move, box);
      expect(text, contains('PACKING MANIFEST'));
      expect(text, contains('Box #12'));
      expect(text, contains('Kitchen -> Garage'));
      expect(text, contains('Move: Delhi Move'));
      expect(text, contains('Contents: Plates · Cups'));
      expect(text, contains('FRAGILE - NO STICKER YET'));
      expect(text, contains('ESSENTIALS BOX'));
    });

    test('item kind uses "Item #" prefix', () {
      final move = Move.fresh('Move');
      final box = BoxItem(id: '1', number: 'K-3', kind: BoxKind.item);
      expect(qrTextForBox(move, box), contains('Item #K-3'));
    });

    test('includes a mothballs flag when set', () {
      final move = Move.fresh('Move');
      final box = BoxItem(id: '1', number: '1', mothballs: true);
      expect(qrTextForBox(move, box), contains('MOTHBALLS ADDED'));
    });

    test('omits the mothballs flag when not set', () {
      final move = Move.fresh('Move');
      final box = BoxItem(id: '1', number: '1');
      expect(qrTextForBox(move, box), isNot(contains('MOTHBALLS')));
    });
  });

  group('manifestAsText', () {
    test('lists boxes sorted, with flags and contents', () {
      final move = Move.fresh('Delhi → Mumbai');
      move.boxes.addAll([
        BoxItem(
          id: '1',
          number: '2',
          from: 'Kitchen',
          to: 'Garage',
          contents: 'Plates',
          fragile: true,
          fragileSticker: true,
        ),
        BoxItem(id: '2', number: '1', essential: true),
      ]);
      final text = manifestAsText(move);
      expect(text, contains('PACKING MANIFEST — Delhi → Mumbai'));
      final idx1 = text.indexOf('Box #1');
      final idx2 = text.indexOf('Box #2');
      expect(idx1, greaterThanOrEqualTo(0));
      expect(idx2, greaterThan(idx1));
      expect(text, contains('[FRAGILE]'));
      expect(text, contains('[ESSENTIALS]'));
    });

    test('includes a MOTHBALLS flag for boxes with it set', () {
      final move = Move.fresh('Move');
      move.boxes.add(BoxItem(id: '1', number: '1', mothballs: true));
      expect(manifestAsText(move), contains('[MOTHBALLS]'));
    });
  });

  group('manifestCopyText', () {
    test('lists only box number and contents, no flags', () {
      final move = Move.fresh('Delhi → Mumbai');
      move.boxes.addAll([
        BoxItem(
          id: '1',
          number: '2',
          contents: 'Plates',
          fragile: true,
          essential: true,
          haltStop: true,
        ),
        BoxItem(id: '2', number: '1'),
      ]);
      final text = manifestCopyText(move);
      expect(text, 'Box #1\nBox #2: Plates');
      expect(text, isNot(contains('FRAGILE')));
      expect(text, isNot(contains('ESSENTIALS')));
      expect(text, isNot(contains('HALT')));
      expect(text, isNot(contains('PACKING MANIFEST')));
    });
  });

  group('fmtWhen', () {
    test('null returns em dash', () {
      expect(fmtWhen(null), '—');
    });
    test('zero returns em dash', () {
      expect(fmtWhen(0), '—');
    });
    test('formats a known timestamp', () {
      // 9 Nov 2026, 17:08 local-agnostic UTC composed via millis.
      final dt = DateTime(2026, 11, 9, 17, 8);
      final result = fmtWhen(dt.millisecondsSinceEpoch);
      expect(result, '9 Nov 2026, 5:08 pm');
    });
  });
}
