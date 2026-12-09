import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thermo_panel/panel/application/panel_controller.dart';
import 'package:thermo_panel/panel/data/panel_devices.dart';
import 'package:thermo_panel/panel/presentation/history_chart.dart';
import 'package:thermo_panel/panel/presentation/panel_theme.dart';
import 'package:thermo_panel/panel/presentation/simulation_controls.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final panel = ref.watch(panelProvider);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;
            final padding = wide ? 40.0 : 16.0;
            final simulation = panel.mode == PanelMode.simulation;
            return ListView(
              padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DashboardHeader(panel: panel, wide: wide),
                        const SizedBox(height: 24),
                        if (panel.changingMode || panel.connecting) ...[
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          Text(
                            panel.connecting
                                ? 'ESP32 werden gesucht und verbunden …'
                                : 'Betriebsmodus wird gewechselt …',
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: _TemperatureCard(panel: panel),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  children: [
                                    _DevicesCard(panel: panel),
                                    if (simulation) ...[
                                      const SizedBox(height: 20),
                                      SimulationControls(panel: panel),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _TemperatureCard(panel: panel),
                          const SizedBox(height: 16),
                          _DevicesCard(panel: panel),
                          if (simulation) ...[
                            const SizedBox(height: 16),
                            SimulationControls(panel: panel),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.panel, required this.wide});

  final PanelController panel;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: panelInk,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.monitor_heart_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'ThermoPanel',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            'Temperatur\n& Alarm',
            style: TextStyle(
              fontSize: wide ? 66 : 42,
              height: .99,
              fontWeight: FontWeight.w900,
              letterSpacing: wide ? -4 : -2,
            ),
          ),
        ),
        const SizedBox(height: 18),
        SegmentedButton<PanelMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: PanelMode.simulation,
              label: Text('Simulation'),
            ),
            ButtonSegment(
              value: PanelMode.bluetooth,
              label: Text('Bluetooth'),
              enabled: !kIsWeb,
            ),
          ],
          selected: {panel.mode},
          onSelectionChanged: panel.changingMode
              ? null
              : (modes) => panel.switchMode(modes.single),
        ),
      ],
    );
  }
}

class _TemperatureCard extends StatelessWidget {
  const _TemperatureCard({required this.panel});
  final PanelController panel;

  @override
  Widget build(BuildContext context) {
    final celsius = panel.temperature;
    final status = panel.alarm;
    final warning = status?.tooHot == true && status?.sensorMissing == false;
    final label = switch (status) {
      null => 'Alarmstatus unbekannt',
      final value when value.sensorMissing =>
        'Alarmknoten erhält keine Sensordaten',
      final value when value.tooHot => 'Temperatur zu hoch',
      _ => 'Temperatur normal',
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: panelLavender,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Aktuelle Temperatur',
                    style: TextStyle(
                      color: panelInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    celsius == null
                        ? 'Keine Messung'
                        : '${celsius.toStringAsFixed(2).replaceAll('.', ',')} °C',
                    style: TextStyle(
                      color: panelInk,
                      fontSize: celsius == null ? 30 : 56,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Icon(
                        warning ? Icons.warning_amber_rounded : Icons.sensors,
                        size: 18,
                        color: warning ? const Color(0xff901c37) : panelAccent,
                      ),
                      Text(
                        label,
                        style: const TextStyle(
                          color: panelInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Temperaturverlauf',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 176,
                  child: HistoryChart(samples: panel.history),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    Text(
                      '33 °C · scharfstellen',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '35 °C · auslösen',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DevicesCard extends StatelessWidget {
  const _DevicesCard({required this.panel});
  final PanelController panel;

  @override
  Widget build(BuildContext context) {
    final status = panel.alarm;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Geräte & Alarm',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            _LinkRow(
              label: 'Temperatursensor',
              online: panel.connected(Node.sensor),
            ),
            _LinkRow(label: 'Alarmknoten', online: panel.connected(Node.alarm)),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              status == null
                  ? 'Alarmton unbekannt'
                  : status.sounding
                  ? 'Alarmton aktiv'
                  : 'Alarmton aus',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed:
                  status?.sounding == true &&
                      !panel.mutePending &&
                      !panel.changingMode
                  ? panel.mute
                  : null,
              icon: const Icon(Icons.volume_off_outlined),
              label: Text(
                panel.mutePending ? 'Warte auf Bestätigung …' : 'Stummschalten',
              ),
            ),
            if (panel.mode == PanelMode.bluetooth)
              TextButton.icon(
                onPressed: panel.changingMode || panel.connecting
                    ? null
                    : () => panel.switchMode(PanelMode.bluetooth),
                icon: const Icon(Icons.refresh),
                label: const Text('ESP32 erneut suchen'),
              ),
            if (panel.notice case final notice?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(liveRegion: true, child: Text(notice)),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.online});

  final String label;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        online ? Icons.link : Icons.link_off,
        color: online
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: Text(label),
      subtitle: Text(online ? 'Verbunden' : 'Getrennt'),
    );
  }
}
