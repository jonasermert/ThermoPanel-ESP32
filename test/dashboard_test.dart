import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thermo_panel/main.dart';

void main() {
  testWidgets('phone layout simulates a hot reading and confirms mute', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(380, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: ThermoPanelApp()));
    await tester.pump();

    expect(find.text('30,00 °C'), findsOneWidget);
    final hot = find.text('36 °C');
    await tester.scrollUntilVisible(hot.hitTestable(), 200);
    await tester.tap(hot);
    await tester.pump();
    expect(find.text('Temperatur zu hoch'), findsOneWidget);
    expect(find.text('Alarmton aktiv'), findsOneWidget);

    final mute = find.text('Stummschalten');
    await tester.scrollUntilVisible(mute.hitTestable(), -200);
    await tester.tap(mute);
    await tester.pump();
    expect(
      find.text('Stummschaltung vom Alarmknoten bestätigt.'),
      findsOneWidget,
    );
    expect(find.text('Temperatur zu hoch'), findsOneWidget);
    expect(find.text('Alarmton aus'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('wide layout keeps the local rule running when panel BLE drops', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: ThermoPanelApp()));
    await tester.pump();

    final link = find.text('BLE zum Sensor');
    await tester.scrollUntilVisible(link.hitTestable(), 160);
    await tester.tap(link);
    await tester.pump();
    expect(find.text('Keine Messung'), findsOneWidget);

    final hot = find.text('36 °C');
    await tester.scrollUntilVisible(hot.hitTestable(), -160);
    await tester.tap(hot);
    await tester.pump();
    expect(find.text('Temperatur zu hoch'), findsOneWidget);
    expect(find.text('Alarmton aktiv'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(380, 800));
    await tester.pump();
    expect(find.text('Sensormessung: 36.0 °C'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
