import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/engine/box_items.dart';
import 'package:packing_manifest/models/box_item.dart';

void main() {
  BoxItem box(String contents, [List<String> out = const []]) =>
      BoxItem(id: 'b', number: '1', contents: contents, takenOut: out);

  test('contents split into items', () {
    expect(splitItems('Plates, cups ,  pans'), ['Plates', 'cups', 'pans']);
    expect(splitItems('- Plates\n- cups\n\n• pans;lids,'), ['Plates', 'cups', 'pans', 'lids']);
    expect(splitItems('cups (blue, large), ₹1,000 note, t-shirts'),
        ['cups (blue, large)', '₹1,000 note', 't-shirts']);
    expect(splitItems('cups (blue, large, pans'), ['cups (blue', 'large', 'pans']);
    expect(splitItems('रसोई के बर्तन, किताबें'), ['रसोई के बर्तन', 'किताबें']);
    expect(splitItems('  \n , '), isEmpty);
  });

  test('taking out and putting back', () {
    var b = box('Plates, cups, pans');
    b = b.copyWith(takenOut: withItemToggled(b, 1));
    b = b.copyWith(takenOut: withItemToggled(b, 2));
    expect(itemsTakenOut(b), ['cups', 'pans']);
    b = b.copyWith(takenOut: withItemToggled(b, 1));
    expect(itemsTakenOut(b), ['pans']);
  });

  test('two items with the same name are counted separately', () {
    var b = box('cup, cup, cup');
    b = b.copyWith(takenOut: withItemToggled(b, 0));
    expect(itemsTakenOut(b), hasLength(1));
    b = b.copyWith(takenOut: withItemToggled(b, 1));
    expect(itemsTakenOut(b), hasLength(2));
  });

  test('editing the contents keeps the right marks', () {
    final b = box('Plates, cups, pans', ['cups']);
    expect(takenOutAfterEdit(b, 'pans, lids, cups, Plates'), ['cups']);
    expect(takenOutAfterEdit(b, 'Plates, blue cups, pans'), ['blue cups']);
    expect(takenOutAfterEdit(b, 'Plates, pans'), isEmpty);
    expect(takenOutAfterEdit(b, 'pans, Plates, lids'), isEmpty);
  });
}
