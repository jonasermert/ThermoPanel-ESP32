import 'package:thermo_panel/panel/domain/protocol.dart';

class AlarmRule {
  static const upper = 3500;
  static const lower = 3300;
  static const pulseLength = Duration(seconds: 3);

  bool _tooHot = false;
  Duration? _lastReading;
  Duration? _toneEnds;
  int _muteReceipt = 0;

  void receive(int? centiDegrees, Duration now) {
    if (centiDegrees == null) {
      _lastReading = null;
      _toneEnds = null;
      return;
    }
    _lastReading = now;
    if (!_tooHot && centiDegrees >= upper) {
      _tooHot = true;
      _toneEnds = now + pulseLength;
    } else if (_tooHot && centiDegrees <= lower) {
      _tooHot = false;
      _toneEnds = null;
    }
  }

  void mute(int receipt) {
    _toneEnds = null;
    _muteReceipt = receipt;
  }

  AlarmStatus status(Duration now) {
    final lastReading = _lastReading;
    final missing =
        lastReading == null || now - lastReading >= PanelProtocol.freshFor;
    final toneEnds = _toneEnds;
    return AlarmStatus(
      tooHot: _tooHot,
      sounding: !missing && toneEnds != null && now < toneEnds,
      sensorMissing: missing,
      muteReceipt: _muteReceipt,
    );
  }
}
