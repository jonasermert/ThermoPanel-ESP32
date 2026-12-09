import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:thermo_panel/panel/data/ble_devices.dart';
import 'package:thermo_panel/panel/data/panel_devices.dart';
import 'package:thermo_panel/panel/data/simulated_devices.dart';
import 'package:thermo_panel/panel/domain/protocol.dart';

final panelProvider = ChangeNotifierProvider<PanelController>(
  (_) => PanelController(),
);

enum PanelMode { simulation, bluetooth }

class PanelController extends ChangeNotifier {
  PanelController() {
    _attach(SimulatedDevices());
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  final _clock = Stopwatch()..start();
  final _links = <Node>{};
  List<double?> _history = const [];
  late final Timer _ticker;
  late PanelDevices _devices;
  StreamSubscription<PanelEvent>? _events;
  Timer? _muteTimeout;
  bool _switching = false;
  bool _connecting = false;
  bool _disposed = false;
  Duration? _lastSensor;
  Duration? _lastAlarm;
  int _lastSampleSecond = 0;
  double? _temperature;
  AlarmStatus? _alarm;
  int? _pendingReceipt;
  int _lastReceipt = 0;
  double _simulatedTemperature = 30;
  bool _sensorLink = true;
  bool _alarmLink = true;
  bool _radioLink = true;
  String? _notice;
  PanelMode _mode = PanelMode.simulation;

  PanelMode get mode => _mode;
  bool get changingMode => _switching;
  bool get connecting => _connecting;
  bool get mutePending => _pendingReceipt != null;
  double get simulatedTemperature => _simulatedTemperature;
  bool get simulatedSensorLink => _sensorLink;
  bool get simulatedAlarmLink => _alarmLink;
  bool get simulatedRadio => _radioLink;
  String? get notice => _notice;
  bool connected(Node node) => _links.contains(node);
  List<double?> get history => _history;

  bool _fresh(Duration? last) =>
      last != null && _clock.elapsed - last < PanelProtocol.freshFor;

  double? get temperature => _fresh(_lastSensor) ? _temperature : null;
  AlarmStatus? get alarm => _fresh(_lastAlarm) ? _alarm : null;

  void _attach(PanelDevices devices) {
    _devices = devices;
    _events = devices.events.listen(_onEvent);
    _connecting = devices is BleDevices;
    unawaited(
      devices
          .start()
          .catchError((Object error) {
            if (!_disposed && identical(_devices, devices)) {
              _notice = 'Verbindung fehlgeschlagen: $error';
            }
          })
          .whenComplete(() {
            if (!_disposed && identical(_devices, devices)) {
              _connecting = false;
              notifyListeners();
            }
          }),
    );
  }

  Future<void> switchMode(PanelMode mode) async {
    if (_switching || _disposed) return;
    if (mode == _mode && mode == PanelMode.simulation) return;
    _switching = true;
    notifyListeners();
    try {
      await _events?.cancel();
      await _devices.close();
      if (_disposed) return;
      _mode = mode;
      _links.clear();
      _history = const [];
      _lastSampleSecond = _clock.elapsed.inSeconds;
      _simulatedTemperature = 30;
      _lastSensor = _lastAlarm = null;
      _notice = null;
      _clearMute();
      _sensorLink = _alarmLink = _radioLink = true;
      _attach(mode == PanelMode.simulation ? SimulatedDevices() : BleDevices());
    } finally {
      _switching = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _onEvent(PanelEvent event) {
    if (_disposed) return;
    switch (event) {
      case LinkEvent(:final node, :final connected):
        if (connected) {
          _links.add(node);
        } else {
          _links.remove(node);
          if (node == Node.sensor) {
            _lastSensor = null;
          } else {
            _lastAlarm = null;
            if (mutePending) _notice = 'Verbindung vor Bestätigung verloren.';
            _clearMute();
          }
        }
      case ReadingEvent(:final celsius):
        if (!connected(Node.sensor)) return;
        final unchanged = _fresh(_lastSensor) && _temperature == celsius;
        _temperature = celsius;
        _lastSensor = _clock.elapsed;
        if (unchanged) return;
      case AlarmEvent(:final status):
        if (!connected(Node.alarm)) return;
        final unchanged =
            _fresh(_lastAlarm) &&
            _alarm?.tooHot == status.tooHot &&
            _alarm?.sounding == status.sounding &&
            _alarm?.sensorMissing == status.sensorMissing &&
            _alarm?.muteReceipt == status.muteReceipt;
        _alarm = status;
        _lastAlarm = _clock.elapsed;
        if (_pendingReceipt == status.muteReceipt) {
          _clearMute();
          _notice = 'Stummschaltung vom Alarmknoten bestätigt.';
        } else if (unchanged) {
          return;
        }
      case DeviceNotice(:final message):
        _notice = message;
    }
    notifyListeners();
  }

  void _tick() {
    final second = _clock.elapsed.inSeconds;
    final elapsed = second - _lastSampleSecond;
    if (elapsed < 1) return;
    _lastSampleSecond = second;
    final slots = elapsed.clamp(1, 60).toInt();
    final overflow = (_history.length + slots - 60).clamp(0, 60).toInt();
    _history = List.unmodifiable([
      ..._history.skip(overflow),
      ...List<double?>.filled(slots - 1, null),
      temperature,
    ]);
    notifyListeners();
  }

  void setTemperature(double celsius) {
    final devices = _devices;
    if (!changingMode && devices is SimulatedDevices) {
      _simulatedTemperature = celsius;
      devices.setTemperature(celsius);
      notifyListeners();
    }
  }

  void setSimulatedLink(Node node, bool online) {
    final devices = _devices;
    if (changingMode || devices is! SimulatedDevices) return;
    if (node == Node.sensor) {
      _sensorLink = online;
    } else {
      _alarmLink = online;
    }
    devices.setLink(node, online);
    notifyListeners();
  }

  void setSimulatedRadio(bool online) {
    final devices = _devices;
    if (changingMode || devices is! SimulatedDevices) return;
    _radioLink = online;
    devices.setRadio(online);
    notifyListeners();
  }

  Future<void> mute() async {
    final status = alarm;
    if (status == null || !status.sounding || mutePending || changingMode) {
      return;
    }
    var receipt = (_lastReceipt % 255) + 1;
    if (receipt == status.muteReceipt) receipt = (receipt % 255) + 1;
    _lastReceipt = receipt;
    _pendingReceipt = receipt;
    _notice = null;
    _muteTimeout = Timer(const Duration(seconds: 4), () {
      _clearMute();
      _notice = 'Keine Bestätigung vom Alarmknoten erhalten.';
      notifyListeners();
    });
    notifyListeners();
    try {
      await _devices.mute(receipt);
    } catch (error) {
      if (!_disposed && _pendingReceipt == receipt) {
        _clearMute();
        _notice = 'Stummschaltung fehlgeschlagen: $error';
        notifyListeners();
      }
    }
  }

  void _clearMute() {
    _pendingReceipt = null;
    _muteTimeout?.cancel();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.cancel();
    _clearMute();
    if (!_switching) {
      unawaited(_events?.cancel());
      unawaited(_devices.close());
    }
    super.dispose();
  }
}
