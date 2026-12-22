// This is a command-line tool: printing to the console is its output.
// ignore_for_file: avoid_print

/// Renames this Keystone project to your app's identity in one step:
/// Dart package, Android application ID, iOS bundle ID, display name,
/// auth deep link scheme and Supabase project ID.
///
/// Run from the project root:
///
/// ```sh
/// dart run tool/rename.dart --name my_app --org com.acme --display "My App"
/// ```
///
/// Use `--dry-run` first to see what would change.
library;

import 'dart:io';

const _usage = '''
Usage: dart run tool/rename.dart --name <package> --org <org> [options]

  --name      Dart package name in snake_case, e.g. my_app     (required)
  --org       Reverse-domain organisation, e.g. com.acme        (required)
  --display   Name shown under the app icon, e.g. "My App"
              (default: --name in Title Case)
  --dry-run   Show what would change without writing anything
  --yes       Skip the confirmation prompt
  --help      Show this help''';

const _flags = {'dry-run', 'yes', 'help'};

Future<void> main(List<String> args) async {
  try {
    await _run(args);
  } on _UsageException catch (e) {
    stderr
      ..writeln('Error: ${e.message}')
      ..writeln()
      ..writeln(_usage);
    exitCode = 64;
  } on _RenameException catch (e) {
    stderr.writeln('Error: ${e.message}');
    exitCode = 1;
  }
}

Future<void> _run(List<String> args) async {
  final options = _parseArgs(args);
  if (options.containsKey('help')) {
    print(_usage);
    return;
  }

  final name =
      options['name'] ?? (throw const _UsageException('--name is required.'));
  final org =
      options['org'] ?? (throw const _UsageException('--org is required.'));
  _validateName(name);
  _validateOrg(org);
  final display = options['display']?.trim() ?? _titleCase(name);
  if (display.isEmpty) {
    throw const _UsageException('--display must not be empty.');
  }

  if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
    throw const _RenameException(
      'Run this from the project root (the folder with pubspec.yaml).',
    );
  }

  final current = _Identity.read();
  final next = _Identity(
    package: name,
    androidId: '$org.$name',
    // iOS bundle IDs can't contain underscores.
    iosId: '$org.${_camelCase(name)}',
    // URL schemes can't contain underscores either.
    scheme: '$org.${name.replaceAll('_', '-')}',
    displayName: display,
    supabaseProjectId: name.replaceAll('_', '-'),
  );

  _printPlan(current, next);

  final changes = _collectChanges(current, next);
  final activityMove = _mainActivityMove(current, next);
  if (changes.isEmpty && activityMove == null) {
    print('Nothing to change.');
    return;
  }

  print('Files to update:');
  for (final path in changes.keys) {
    print('  $path');
  }
  if (activityMove != null) {
    print('  ${activityMove.from} -> ${activityMove.to}');
  }

  if (options.containsKey('dry-run')) {
    print('\nDry run: no files were changed.');
    return;
  }

  _warnIfDirty();
  if (!options.containsKey('yes') && !_confirm('\nApply these changes?')) {
    print('Cancelled. No files were changed.');
    return;
  }

  changes.forEach((path, content) => File(path).writeAsStringSync(content));
  activityMove?.apply();
  print('\nUpdated ${changes.length + (activityMove == null ? 0 : 1)} files.');

  await _runTool('flutter', ['pub', 'get']);
  // Re-sorts imports, since the package name changes their order.
  await _runTool('dart', ['fix', '--apply']);
  await _runTool('dart', ['format', '.']);

  _printNextSteps(current, next);
}

// ---------------------------------------------------------------------------
// What gets changed
// ---------------------------------------------------------------------------

Map<String, String> _collectChanges(_Identity current, _Identity next) {
  final changes = <String, String>{};

  void edit(String path, String Function(String content) transform) {
    final file = File(path);
    if (!file.existsSync()) return;
    final before = changes[path] ?? file.readAsStringSync();
    final after = transform(before);
    if (after != before) changes[path] = after;
  }

  // Dart package name and every import of it.
  edit(
    'pubspec.yaml',
    (c) => c.replaceFirst(
      RegExp(r'^name:\s*\S+', multiLine: true),
      'name: ${next.package}',
    ),
  );
  for (final dir in ['lib', 'test', 'tool']) {
    final directory = Directory(dir);
    if (!directory.existsSync()) continue;
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        edit(
          entity.path,
          (c) => c.replaceAll(
            'package:${current.package}/',
            'package:${next.package}/',
          ),
        );
      }
    }
  }

  // Android application ID, label and deep link scheme.
  for (final path in [
    'android/app/build.gradle.kts',
    'android/app/build.gradle',
  ]) {
    edit(
      path,
      (c) => c
          .replaceAll('"${current.androidId}"', '"${next.androidId}"')
          .replaceAll("'${current.androidId}'", "'${next.androidId}'"),
    );
  }
  edit(
    'android/app/src/main/AndroidManifest.xml',
    (c) => c
        .replaceFirstMapped(
          RegExp('(android:label=")[^"]*(")'),
          (m) => '${m[1]}${_xml(next.displayName)}${m[2]}',
        )
        .replaceAll(
          'android:scheme="${current.scheme}"',
          'android:scheme="${next.scheme}"',
        ),
  );

  // iOS bundle ID, names and deep link scheme.
  edit(
    'ios/Runner.xcodeproj/project.pbxproj',
    (c) => c.replaceAll(current.iosId, next.iosId),
  );
  edit(
    'ios/Runner/Info.plist',
    (c) => c
        .replaceFirstMapped(
          _plistString('CFBundleDisplayName'),
          (m) => '${m[1]}${_xml(next.displayName)}${m[2]}',
        )
        .replaceFirstMapped(
          _plistString('CFBundleName'),
          (m) => '${m[1]}${next.package}${m[2]}',
        )
        .replaceAll(
          '<string>${current.scheme}</string>',
          '<string>${next.scheme}</string>',
        ),
  );

  // Deep link scheme in app code and the Supabase redirect allow-list.
  edit(
    'lib/core/config/app_config.dart',
    (c) => c.replaceFirst(
      "deepLinkScheme = '${current.scheme}'",
      "deepLinkScheme = '${next.scheme}'",
    ),
  );
  edit(
    'supabase/config.jsonc',
    (c) => c
        .replaceFirst(
          '"project_id": "${current.supabaseProjectId}"',
          '"project_id": "${next.supabaseProjectId}"',
        )
        .replaceAll('${current.scheme}://', '${next.scheme}://')
        .replaceAll('"${current.iosId}"', '"${next.iosId}"'),
  );

  // App title and the VS Code launch configuration name.
  // App title (localized) and the VS Code launch configuration name.
  edit(
    'lib/l10n/arb/app_en.arb',
    (c) => c.replaceFirstMapped(
      RegExp(r'("appTitle":\s*")[^"]*(")'),
      (m) => '${m[1]}${_json(next.displayName)}${m[2]}',
    ),
  );
  edit(
    '.vscode/launch.json',
    (c) => c.replaceFirstMapped(
      RegExp(r'("name": ")[^"]*( \(dev\)")'),
      (m) => '${m[1]}${next.package}${m[2]}',
    ),
  );

  return changes;
}

/// Android requires MainActivity to live in a folder matching its package.
_FileMove? _mainActivityMove(_Identity current, _Identity next) {
  for (final (language, ext) in [('kotlin', 'kt'), ('java', 'java')]) {
    final root = 'android/app/src/main/$language';
    final from =
        '$root/${current.androidId.replaceAll('.', '/')}'
        '/MainActivity.$ext';
    final file = File(from);
    if (!file.existsSync()) continue;

    final to =
        '$root/${next.androidId.replaceAll('.', '/')}'
        '/MainActivity.$ext';
    final before = file.readAsStringSync();
    final content = before.replaceFirst(
      'package ${current.androidId}',
      'package ${next.androidId}',
    );
    if (from == to && content == before) return null;
    return _FileMove(from: from, to: to, content: content, root: root);
  }
  return null;
}

// ---------------------------------------------------------------------------
// Current identity
// ---------------------------------------------------------------------------

class _Identity {
  const new({
    required this.package,
    required this.androidId,
    required this.iosId,
    required this.scheme,
    required this.displayName,
    required this.supabaseProjectId,
  });

  /// Reads the project's current identity from its files, so the script
  /// can be run more than once.
  factory read() {
    final gradle = File('android/app/build.gradle.kts').existsSync()
        ? 'android/app/build.gradle.kts'
        : 'android/app/build.gradle';
    return _Identity(
      package: _find(
        'pubspec.yaml',
        RegExp(r'^name:\s*(\S+)', multiLine: true),
      ),
      androidId: _find(
        gradle,
        RegExp(r'''applicationId\s*=?\s*["']([^"']+)["']'''),
      ),
      iosId: _findIosBundleId(),
      scheme: _find(
        'lib/core/config/app_config.dart',
        RegExp("deepLinkScheme = '([^']+)'"),
      ),
      displayName: _find(
        'ios/Runner/Info.plist',
        RegExp(r'<key>CFBundleDisplayName</key>\s*<string>([^<]*)</string>'),
      ),
      supabaseProjectId: _find(
        'supabase/config.jsonc',
        RegExp(r'"project_id":\s*"([^"]+)"'),
      ),
    );
  }

  final String package;
  final String androidId;
  final String iosId;
  final String scheme;
  final String displayName;
  final String supabaseProjectId;
}

String _find(String path, RegExp pattern) {
  final file = File(path);
  if (!file.existsSync()) throw _RenameException('Missing $path.');
  final value = pattern.firstMatch(file.readAsStringSync())?.group(1);
  if (value == null) {
    throw _RenameException('Could not find "${pattern.pattern}" in $path.');
  }
  return value.trim();
}

String _findIosBundleId() {
  const path = 'ios/Runner.xcodeproj/project.pbxproj';
  final file = File(path);
  if (!file.existsSync()) throw const _RenameException('Missing $path.');
  final ids = RegExp('PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
      .allMatches(file.readAsStringSync())
      .map((m) => m.group(1)!.trim());
  for (final id in ids) {
    if (!id.endsWith('.RunnerTests')) return id;
  }
  throw const _RenameException('Could not find the app bundle ID in $path.');
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Map<String, String> _parseArgs(List<String> args) {
  final options = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (!arg.startsWith('--')) {
      throw _UsageException('Unexpected argument "$arg".');
    }
    final body = arg.substring(2);
    final equals = body.indexOf('=');
    if (equals != -1) {
      options[body.substring(0, equals)] = body.substring(equals + 1);
    } else if (_flags.contains(body)) {
      options[body] = 'true';
    } else if (i + 1 < args.length) {
      options[body] = args[++i];
    } else {
      throw _UsageException('Missing value for --$body.');
    }
  }
  return options;
}

const _dartKeywords = {
  'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch', //
  'class', 'const', 'continue', 'default', 'deferred', 'do', 'dynamic', //
  'else', 'enum', 'export', 'extends', 'extension', 'external', 'factory', //
  'false', 'final', 'finally', 'for', 'function', 'get', 'if', 'implements', //
  'import', 'in', 'interface', 'is', 'late', 'library', 'mixin', 'new', //
  'null', 'operator', 'part', 'required', 'rethrow', 'return', 'set', //
  'static', 'super', 'switch', 'this', 'throw', 'true', 'try', 'typedef', //
  'var', 'void', 'while', 'with', 'yield',
};

void _validateName(String name) {
  final valid =
      RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name) &&
      !name.endsWith('_') &&
      !name.contains('__');
  if (!valid) {
    throw _UsageException(
      '--name must be snake_case: lowercase letters, digits and single '
      'underscores, starting with a letter (got "$name").',
    );
  }
  if (_dartKeywords.contains(name)) {
    throw _UsageException('--name cannot be a Dart keyword (got "$name").');
  }
}

void _validateOrg(String org) {
  if (!RegExp(r'^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$').hasMatch(org)) {
    throw _UsageException(
      '--org must be lowercase reverse-domain, e.g. com.acme (got "$org").',
    );
  }
}

String _titleCase(String name) => name
    .split('_')
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

String _camelCase(String name) {
  final words = name.split('_');
  return words.first +
      words.skip(1).map((w) => w[0].toUpperCase() + w.substring(1)).join();
}

RegExp _plistString(String key) =>
    RegExp('(<key>$key</key>\\s*<string>)[^<]*(</string>)');

String _xml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _json(String value) =>
    value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

void _printPlan(_Identity current, _Identity next) {
  void row(String label, String from, String to) {
    final note = from == to ? '  (unchanged)' : '';
    print('  ${label.padRight(19)} $from -> $to$note');
  }

  print('Renaming project:\n');
  row('Dart package', current.package, next.package);
  row('Android app ID', current.androidId, next.androidId);
  row('iOS bundle ID', current.iosId, next.iosId);
  row('Display name', current.displayName, next.displayName);
  row('Deep link scheme', current.scheme, next.scheme);
  row('Supabase project', current.supabaseProjectId, next.supabaseProjectId);
  print('');
}

void _warnIfDirty() {
  try {
    final result = Process.runSync('git', ['status', '--porcelain']);
    if (result.exitCode == 0 && (result.stdout as String).trim().isNotEmpty) {
      print(
        '\nWarning: you have uncommitted changes. Commit or stash them '
        'first so the rename is easy to review and undo.',
      );
    }
  } on ProcessException {
    // git isn't installed; nothing to check.
  }
}

bool _confirm(String question) {
  stdout.write('$question [y/N] ');
  final answer = stdin.readLineSync()?.trim().toLowerCase();
  return answer == 'y' || answer == 'yes';
}

Future<void> _runTool(String executable, List<String> arguments) async {
  final command = '$executable ${arguments.join(' ')}';
  print('Running $command ...');
  try {
    final result = await Process.run(executable, arguments, runInShell: true);
    if (result.exitCode != 0) {
      print('  "$command" failed. Run it yourself to see why.');
    }
  } on ProcessException {
    print('  Could not run "$executable". Run "$command" yourself.');
  }
}

void _printNextSteps(_Identity current, _Identity next) {
  print('''

Done. Next steps:
  1. Move local Supabase to the new project ID (local data stays with
     the old one):
       supabase stop --project-id ${current.supabaseProjectId}
       supabase start
  2. Uninstall the old app from simulators and devices (its ID changed).
  3. Rebuild: flutter clean && flutter run --dart-define-from-file=env.json
  4. Hosted Supabase: add ${next.scheme}://login-callback under
     Authentication > URL Configuration > Redirect URLs.
  5. Update README.md, LICENSE and your repository name.''');
}

class _FileMove {
  const new({
    required this.from,
    required this.to,
    required this.content,
    required this.root,
  });

  final String from;
  final String to;
  final String content;
  final String root;

  void apply() {
    File(to)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(content);
    if (from == to) return;
    File(from).deleteSync();

    // Remove the old package folders if they are now empty.
    var dir = File(from).parent;
    while (dir.path != root && dir.existsSync() && dir.listSync().isEmpty) {
      dir.deleteSync();
      dir = dir.parent;
    }
  }
}

class _UsageException implements Exception {
  const new(this.message);

  final String message;
}

class _RenameException implements Exception {
  const new(this.message);

  final String message;
}
