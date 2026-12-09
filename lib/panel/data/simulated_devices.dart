import 'dart:async';

import 'package:thermo_panel/panel/data/panel_devices.dart';
import 'package:thermo_panel/panel/domain/alarm_rule.dart';

class SimulatedDevices implements PanelDevices {
  final _events = StreamController<PanelEvent>.broadcast(sync: true);
  final _clock = Stopwatch();
  final _rule = AlarmRule();
  Timer? _timer;
  double _temperature = 30;
  bool _sensorOnline = true;
  bool _alarmOnline = true;
  bool _radioOnline = true;

  @override
  Stream<PanelEvent> get events => _events.stream;

  @override
  Future<void> start() async {
    _clock.start();
    _events.add(const LinkEvent(Node.sensor, true));
    _events.add(const LinkEvent(Node.alarm, true));
    _publish();
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _publish(),
    );
  }

  void setTemperature(double value) {
    _temperature = value;
    _publish();
  }

  void setLink(Node node, bool online) {
    if (node == Node.sensor) {
      _sensorOnline = online;
    } else {
      _alarmOnline = online;
    }
    _events.add(LinkEvent(node, online));
    _publish();
  }

  void setRadio(bool online) {
    _radioOnline = online;
    _publish();
  }

  void _publish() {
    final now = _clock.elapsed;
    if (_radioOnline) _rule.receive((_temperature * 100).round(), now);
    if (_sensorOnline) _events.add(ReadingEvent(_temperature));
    _publishAlarm();
  }

  void _publishAlarm() {
    if (_alarmOnline) _events.add(AlarmEvent(_rule.status(_clock.elapsed)));
  }

  @override
  Future<void> mute(int receipt) async {
    if (!_alarmOnline) throw StateError('Alarmknoten getrennt');
    _rule.mute(receipt);
    _publishAlarm();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _clock.stop();
    await _events.close();
  }
}
