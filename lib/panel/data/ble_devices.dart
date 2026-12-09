import 'dart:async';
import 'dart:typed_data';

import 'package:thermo_panel/panel/data/panel_devices.dart';
import 'package:thermo_panel/panel/domain/protocol.dart';
import 'package:universal_ble/universal_ble.dart';

class BleDevices implements PanelDevices {
  final _events = StreamController<PanelEvent>.broadcast(sync: true);
  final _devices = <Node, String>{};
  final _subscriptions = <Node, List<StreamSubscription<dynamic>>>{};
  bool _closed = false;
  Future<void>? _startup;
  final _closing = Completer<void>();

  @override
  Stream<PanelEvent> get events => _events.stream;

  @override
  Future<void> start() => _startup ??= _connect();

  Future<void> _connect() async {
    if (!await UniversalBle.hasPermissions()) {
      await UniversalBle.requestPermissions();
    }
    if (_closed) return;
    final found = <Node, String>{};
    final bothFound = Completer<void>();
    final results = UniversalBle.scanStream.listen((device) {
      for (final node in Node.values) {
        if (device.services.any((id) => id.toLowerCase() == _service(node))) {
          found.putIfAbsent(node, () => device.deviceId);
        }
      }
      if (found.length == Node.values.length && !bothFound.isCompleted) {
        bothFound.complete();
      }
    });
    try {
      await UniversalBle.startScan();
      await Future.any<void>([
        bothFound.future,
        _closing.future,
        Future<void>.delayed(const Duration(seconds: 6)),
      ]);
    } finally {
      await results.cancel();
      await UniversalBle.stopScan();
    }

    for (final node in Node.values) {
      if (_closed) break;
      final id = found[node];
      if (id == null) {
        _emit(DeviceNotice('${_label(node)} beim Scan nicht gefunden.'));
        continue;
      }

      try {
        await _openNode(node, id);
      } catch (error) {
        _emit(DeviceNotice('${_label(node)}: $error'));
        await _dropNode(node);
      }
    }
  }

  Future<void> _openNode(Node node, String id) async {
    final service = _service(node);
    final characteristic = node == Node.sensor
        ? PanelProtocol.temperature
        : PanelProtocol.status;
    final subscriptions = _subscriptions[node] = [];
    _devices[node] = id;

    await UniversalBle.connect(id, timeout: const Duration(seconds: 8));
    await UniversalBle.discoverServices(id);
    subscriptions.add(
      UniversalBle.connectionStream(id).listen((connected) {
        if (!connected && _devices[node] == id) {
          _emit(LinkEvent(node, false));
        }
      }),
    );

    var notified = false;
    subscriptions.add(
      UniversalBle.characteristicValueStream(
        id,
        characteristic,
        serviceId: service,
      ).listen((value) {
        notified = true;
        _decode(node, value);
      }),
    );
    if (_closed) return;
    _emit(LinkEvent(node, true));
    await UniversalBle.subscribeNotifications(id, service, characteristic);
    final initial = await UniversalBle.read(id, service, characteristic);
    if (!notified) _decode(node, initial);
  }

  void _decode(Node node, Uint8List value) {
    try {
      _emit(
        node == Node.sensor
            ? ReadingEvent(PanelProtocol.decodeTemperature(value))
            : AlarmEvent(AlarmStatus.decode(value)),
      );
    } on FormatException catch (error) {
      _emit(DeviceNotice('${_label(node)}: ${error.message} ungültig.'));
    }
  }

  static String _service(Node node) => node == Node.sensor
      ? PanelProtocol.sensorService
      : PanelProtocol.alarmService;

  static String _label(Node node) => node == Node.sensor ? 'Sensor' : 'Alarm';

  void _emit(PanelEvent event) {
    if (!_closed) _events.add(event);
  }

  @override
  Future<void> mute(int receipt) async {
    final id = _devices[Node.alarm];
    if (_closed || id == null) throw StateError('Alarmknoten getrennt');
    await UniversalBle.write(
      id,
      PanelProtocol.alarmService,
      PanelProtocol.mute,
      Uint8List.fromList([receipt]),
    );
  }

  Future<void> _dropNode(Node node) async {
    final subscriptions = _subscriptions.remove(node) ?? [];
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    final id = _devices.remove(node);
    _emit(LinkEvent(node, false));
    if (id != null) {
      try {
        await UniversalBle.disconnect(id);
      } catch (error) {
        _emit(
          DeviceNotice('${_label(node)} konnte nicht getrennt werden: $error'),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    _closed = true;
    if (!_closing.isCompleted) _closing.complete();
    try {
      await _startup;
    } catch (_) {
      // The controller reports startup errors to the user.
    }
    await Future.wait(Node.values.map(_dropNode));
    await _events.close();
  }
}
