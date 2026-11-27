@Tags(['slow'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// flutter_eval's wrappers are hand-written (`class $Text implements Text`),
/// so a Flutter release that adds a member to a wrapped class turns the
/// wrapper into a compile error. `flutter analyze lib` finds those without
/// running any interpreted code.
void main() {
  test('flutter analyze lib reports no errors against the installed SDK', () {
    final result = Process.run(
      'flutter',
      ['analyze', 'lib', '--no-pub', '--no-fatal-infos', '--no-fatal-warnings'],
      workingDirectory: Directory.current.path,
      runInShell: true,
    );
    return result.then((r) {
      final output = '${r.stdout}\n${r.stderr}';
      final errors = output
          .split('\n')
          .map((l) => l.trimLeft())
          .where((l) => l.startsWith('error'))
          .toList();
      expect(
        errors,
        isEmpty,
        reason: 'Flutter ${Platform.version.split(' ').first} (Dart) rejects '
            'flutter_eval/lib; a wrapper is missing a member of the class it '
            'implements:\n${errors.join('\n')}',
      );
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
