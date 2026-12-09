import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:thermo_panel/panel/presentation/dashboard.dart';
import 'package:thermo_panel/panel/presentation/panel_theme.dart';

void main() => runApp(const ProviderScope(child: ThermoPanelApp()));

class ThermoPanelApp extends StatelessWidget {
  const ThermoPanelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ThermoPanel',
      debugShowCheckedModeBanner: false,
      theme: buildPanelTheme(),
      darkTheme: buildPanelTheme(brightness: Brightness.dark),
      home: const Dashboard(),
    );
  }
}
