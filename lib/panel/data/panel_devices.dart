import 'package:thermo_panel/panel/domain/protocol.dart';

enum Node { sensor, alarm }

sealed class PanelEvent {
  const PanelEvent();
}

class LinkEvent extends PanelEvent {
  const LinkEvent(this.node, this.connected);
  final Node node;
  final bool connected;
}

class ReadingEvent extends PanelEvent {
  const ReadingEvent(this.celsius);
  final double? celsius;
}

class AlarmEvent extends PanelEvent {
  const AlarmEvent(this.status);
  final AlarmStatus status;
}

class DeviceNotice extends PanelEvent {
  const DeviceNotice(this.message);
  final String message;
}

abstract interface class PanelDevices {
  Stream<PanelEvent> get events;
  Future<void> start();
  Future<void> mute(int receipt);
  Future<void> close();
}
