import 'package:material_ui/material_ui.dart';
import 'package:thermo_panel/panel/application/panel_controller.dart';
import 'package:thermo_panel/panel/data/panel_devices.dart';

class SimulationControls extends StatelessWidget {
  const SimulationControls({super.key, required this.panel});
  final PanelController panel;

  @override
  Widget build(BuildContext context) {
    final celsius = panel.simulatedTemperature;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Simulation steuern',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text('Sensormessung: ${celsius.toStringAsFixed(1)} °C'),
            Slider(
              value: celsius,
              min: 25,
              max: 45,
              divisions: 200,
              label: celsius.toStringAsFixed(1),
              onChanged: panel.changingMode ? null : panel.setTemperature,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in [32.0, 34.0, 36.0])
                  OutlinedButton(
                    onPressed: panel.changingMode
                        ? null
                        : () => panel.setTemperature(value),
                    child: Text('${value.toInt()} °C'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('BLE zum Sensor'),
              value: panel.simulatedSensorLink,
              onChanged: (online) =>
                  panel.setSimulatedLink(Node.sensor, online),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('BLE zum Alarmknoten'),
              value: panel.simulatedAlarmLink,
              onChanged: (online) => panel.setSimulatedLink(Node.alarm, online),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ESP-NOW zwischen den Knoten'),
              value: panel.simulatedRadio,
              onChanged: panel.setSimulatedRadio,
            ),
          ],
        ),
      ),
    );
  }
}
