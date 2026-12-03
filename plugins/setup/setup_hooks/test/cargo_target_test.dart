import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:setup_hooks/src/build_cache.dart';
import 'package:setup_hooks/src/options.dart';
import 'package:setup_hooks/src/rust_builder.dart';
import 'package:setup_hooks/src/target.dart';
import 'package:setup_hooks/src/util.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  final config = BuildConfig.load(rootDir: Directory.systemTemp.path);
  const target = Target.linuxAmd64;

  setUp(() {
    root = Directory.systemTemp.createTempSync('setup_cargo_target_');
    root = Directory(root.resolveSymbolicLinksSync());
  });

  tearDown(() => root.deleteSync(recursive: true));

  test(
    'target directory follows default, empty, relative and absolute values',
    () {
      final helper = p.join(root.path, 'helper');
      expect(cargoTargetDir(helper, {}), p.join(helper, 'target'));
      expect(
        cargoTargetDir(helper, {'CARGO_TARGET_DIR': ''}),
        p.join(helper, 'target'),
      );
      expect(
        cargoTargetDir(helper, {'CARGO_TARGET_DIR': '../build'}),
        p.join(root.path, 'build'),
      );
      expect(
        cargoTargetDir(helper, {'CARGO_TARGET_DIR': root.path}),
        root.path,
      );
    },
  );

  test('the Helper comes from the inherited Cargo build directory', () async {
    final inherited = p.join(root.path, 'elsewhere');
    File(
        p.join(
          root.path,
          config.helperDir,
          'target',
          target.rustTriple,
          'release',
          'helper',
        ),
      )
      ..createSync(recursive: true)
      ..writeAsStringSync('stale');

    await RustBuilder(
      rootDir: root.path,
      config: config,
      cache: BuildCache(rootDir: root.path),
      notice: BuildNotice(),
      environment: {'CARGO_TARGET_DIR': inherited},
      cargo: (executable, arguments, {workingDirectory, environment}) async {
        expect(executable, 'cargo');
        File(p.join(inherited, target.rustTriple, 'release', 'helper'))
          ..createSync(recursive: true)
          ..writeAsStringSync('fresh');
      },
    ).build(target, 'core-sha256');

    expect(
      File(
        p.join(
          root.path,
          config.outputDir,
          target.platformDir,
          config.helperName,
        ),
      ).readAsStringSync(),
      'fresh',
    );
  });
}
