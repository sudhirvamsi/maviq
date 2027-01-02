import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maviq/core/l10n/l10n.dart';
import 'package:maviq/features/home/tools.dart';
import 'package:maviq/features/settings/about_screens.dart';

void main() {
  test('placeholders are filled in', () => expect(const L10n().t('{n} of {total}', {'n': 1, 'total': 4}), '1 of 4'));

  // The assistant also reads and answers in Telugu.
  test('the app is English only, apart from the assistant and the weather', () {
    final telugu = RegExp('[\u0C00-\u0C7F]');
    final files = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('features/assistant/') && !f.path.contains('features/weather/'));
    expect(files.where((f) => telugu.hasMatch(f.readAsStringSync())), isEmpty);
  });

  test('version shown in the app matches pubspec', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });

  test('tool ids are unique', () => expect(appTools.map((t) => t.id).toSet(), hasLength(28)));
}
