import 'dart:math';

final _rand = Random.secure();

/// Short unique id: a base36 timestamp plus 10 random base36 characters.
/// Importing a list creates hundreds of ids within the same millisecond, so
/// the random part alone has to be enough to keep them distinct.
String uid() {
  final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
  final random = List.generate(10, (_) => _rand.nextInt(36).toRadixString(36));
  return ts + random.join();
}
