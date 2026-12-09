import 'dart:typed_data';

abstract final class PanelProtocol {
  static const sensorService = '5ad10001-e318-42be-9198-b0c909abce01';
  static const temperature = '5ad10002-e318-42be-9198-b0c909abce01';
  static const alarmService = '5ad10011-e318-42be-9198-b0c909abce01';
  static const status = '5ad10012-e318-42be-9198-b0c909abce01';
  static const mute = '5ad10013-e318-42be-9198-b0c909abce01';
  static const freshFor = Duration(seconds: 5);

  static double? decodeTemperature(Uint8List bytes) {
    if (bytes.length != 2) throw const FormatException('Temperaturpaket');
    final value = ByteData.sublistView(bytes).getInt16(0, Endian.little);
    return value == -32768 ? null : value / 100;
  }
}

class AlarmStatus {
  const AlarmStatus({
    required this.tooHot,
    required this.sounding,
    required this.sensorMissing,
    this.muteReceipt = 0,
  });

  factory AlarmStatus.decode(Uint8List bytes) {
    if (bytes.length != 2 || bytes[0] & 0xF8 != 0) {
      throw const FormatException('Alarmpaket');
    }
    return AlarmStatus(
      tooHot: bytes[0] & 1 != 0,
      sounding: bytes[0] & 2 != 0,
      sensorMissing: bytes[0] & 4 != 0,
      muteReceipt: bytes[1],
    );
  }

  final bool tooHot;
  final bool sounding;
  final bool sensorMissing;
  final int muteReceipt;
}
