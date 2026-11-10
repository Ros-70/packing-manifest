import 'dart:math';

final _rand = Random();

/// Short, collision-resistant id — timestamp in base36 plus a few random
/// base36 characters, matching the prototype's `uid()`.
String uid() {
  final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
  final r = _rand.nextDouble().toString().substring(2, 7);
  final rBase = int.parse(r).toRadixString(36);
  return ts + rBase;
}
