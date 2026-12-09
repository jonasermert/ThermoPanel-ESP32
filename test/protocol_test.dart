import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thermo_panel/panel/domain/protocol.dart';

void main() {
  test('signed little-endian wire values and missing sentinel', () {
    expect(
      PanelProtocol.decodeTemperature(Uint8List.fromList([0xd6, 0x0d])),
      35.42,
    );
    expect(
      PanelProtocol.decodeTemperature(Uint8List.fromList([0x83, 0xff])),
      -1.25,
    );
    expect(
      PanelProtocol.decodeTemperature(Uint8List.fromList([0x00, 0x80])),
      isNull,
    );
    expect(
      () => PanelProtocol.decodeTemperature(Uint8List(1)),
      throwsFormatException,
    );
  });

  test('alarm flags preserve the mute receipt and reject unknown bits', () {
    final status = AlarmStatus.decode(Uint8List.fromList([3, 42]));
    expect(status.tooHot, isTrue);
    expect(status.sounding, isTrue);
    expect(status.sensorMissing, isFalse);
    expect(status.muteReceipt, 42);
    expect(
      () => AlarmStatus.decode(Uint8List.fromList([8, 0])),
      throwsFormatException,
    );
  });
}
