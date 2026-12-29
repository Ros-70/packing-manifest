import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:packing_manifest/screens/help_screen.dart';

void main() {
  test('every button and heading the user guide quotes exists in the app', () {
    final source = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('help_screen.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    const examples = {'4 plates, 2 plates'};
    final quoted = {
      for (final s in helpSections)
        for (final p in s.points)
          for (final m in RegExp('"([^"]+)"').allMatches(p)) m.group(1)!,
    }.difference(examples);

    expect(quoted, hasLength(greaterThan(20)));
    expect(quoted.where((q) => !source.contains(q)), isEmpty);
  });
}
