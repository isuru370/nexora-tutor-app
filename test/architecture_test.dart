// The app's Clean Architecture rules. If a test here fails, move the code to
// the right folder instead of changing the rule.
//
// lib/features/<feature>/
//   data/models, data/repositories, data/datasources
//   domain/repositories, domain/usecases
//   presentation/bloc, presentation/pages, presentation/widgets
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowed = {
  'data/models',
  'data/repositories',
  'data/datasources',
  'domain/repositories',
  'domain/usecases',
  'presentation/bloc',
  'presentation/pages',
  'presentation/widgets',
};

/// A page (or widget) file may not be longer than this
const _maxLines = 300;

List<File> _dart(String dir) =>
    Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

String _rel(File f) => f.path.replaceAll(r'\', '/').split('lib/features/').last;

void main() {
  final files = _dart('lib/features');

  test('every file is in data/models, data/repositories, data/datasources, domain/repositories, domain/usecases, '
      'presentation/bloc, presentation/pages or presentation/widgets', () {
    final wrong = [
      for (final f in files)
        if (!_allowed.contains(_rel(f).split('/').skip(1).take(2).join('/')) || _rel(f).split('/').length != 4) _rel(f),
    ];
    expect(wrong, isEmpty, reason: 'Move these files into the right folder');
  });

  test('pages and widgets are at most $_maxLines lines', () {
    final long = [
      for (final f in files)
        if (_rel(f).contains('/presentation/') && f.readAsLinesSync().length > _maxLines) '${_rel(f)}: ${f.readAsLinesSync().length}',
    ];
    expect(long, isEmpty, reason: 'Split these into widgets (presentation/widgets)');
  });

  test('presentation uses usecases, never the API, the phone storage, datasources or repositories', () {
    final bad = [
      for (final f in files)
        if (_rel(f).contains('/presentation/'))
          for (final line in f.readAsLinesSync())
            if (line.startsWith('import ') &&
                (line.contains('core/network/api_client.dart') ||
                    line.contains('core/storage/local_cache.dart') ||
                    line.contains('core/storage/app_preferences.dart') ||
                    line.contains('/data/datasources/') ||
                    line.contains('/data/repositories/') ||
                    line.contains('/domain/repositories/')))
              '${_rel(f)}: $line',
    ];
    expect(bad, isEmpty, reason: 'Go through a usecase (domain/usecases)');
  });

  test('domain does not use the API, storage, datasources or Flutter widgets', () {
    final bad = [
      for (final f in files)
        if (_rel(f).contains('/domain/'))
          for (final line in f.readAsLinesSync())
            if (line.startsWith('import ') &&
                (line.contains('core/network/') ||
                    line.contains('core/storage/') ||
                    line.contains('/data/datasources/') ||
                    line.contains('/data/repositories/') ||
                    line.contains('/presentation/') ||
                    line.contains('material_ui') ||
                    line.contains('package:flutter/')))
              '${_rel(f)}: $line',
    ];
    expect(bad, isEmpty);
  });
}
