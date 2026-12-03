import 'package:uni_pulse/enum/enum.dart';
import 'package:uni_pulse/views/navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'desktop connections follow proxies without changing mobile destinations',
    () {
      List<PageLabel> labels(NavigationItemMode mode) => [
        for (final item in navigation.getItems(
          openLogs: true,
          hasProxies: true,
        ))
          if (item.modes.contains(mode)) item.label,
      ];
      expect(labels(NavigationItemMode.desktop), [
        PageLabel.dashboard,
        PageLabel.proxies,
        PageLabel.requests,
        PageLabel.profiles,
        PageLabel.tools,
      ]);
      expect(labels(NavigationItemMode.mobile), [
        PageLabel.dashboard,
        PageLabel.proxies,
        PageLabel.profiles,
        PageLabel.tools,
      ]);
      expect(labels(NavigationItemMode.moreFull), contains(PageLabel.requests));
    },
  );

  test('logs open only from Tools while logging is enabled', () {
    for (final enabled in [false, true]) {
      final logs = navigation
          .getItems(openLogs: enabled)
          .singleWhere((item) => item.label == PageLabel.logs);
      expect(logs.modes, enabled ? [NavigationItemMode.more] : isEmpty);
    }
  });

  testWidgets('no navigation view carries a global key of its own', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (value) {
          context = value;
          return const SizedBox();
        },
      ),
    );

    final items = navigation.getItems(openLogs: true, hasProxies: true);

    for (final item in items) {
      expect(item.builder(context).key, isNot(isA<GlobalKey>()));
    }
  });
}
