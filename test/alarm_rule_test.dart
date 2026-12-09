import 'package:flutter_test/flutter_test.dart';
import 'package:thermo_panel/panel/domain/alarm_rule.dart';

Duration at(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  test('hysteresis, three-second pulse, and rearming', () {
    final rule = AlarmRule();
    rule.receive(3499, at(0));
    expect(rule.status(at(0)).tooHot, isFalse);
    rule.receive(3500, at(100));
    expect(rule.status(at(3099)).sounding, isTrue);
    expect(rule.status(at(3100)).sounding, isFalse);
    rule.receive(3400, at(3200));
    rule.receive(3600, at(3300));
    expect(rule.status(at(3300)).tooHot, isTrue);
    expect(rule.status(at(3300)).sounding, isFalse);
    rule.receive(3300, at(3400));
    expect(rule.status(at(3400)).tooHot, isFalse);
    rule.receive(3500, at(3500));
    expect(rule.status(at(3500)).sounding, isTrue);
  });

  test('mute records an acknowledgment and leaves the hot state intact', () {
    final rule = AlarmRule()..receive(3500, at(0));
    rule.mute(42);
    final state = rule.status(at(10));
    expect(state.muteReceipt, 42);
    expect(state.sounding, isFalse);
    expect(state.tooHot, isTrue);
  });

  test('stale and explicitly invalid input have their own status', () {
    final rule = AlarmRule()..receive(3500, at(0));
    expect(rule.status(at(4999)).sensorMissing, isFalse);
    expect(rule.status(at(5000)).sensorMissing, isTrue);
    rule.receive(3500, at(5001));
    expect(rule.status(at(5001)).sounding, isFalse);
    rule.receive(null, at(5100));
    expect(rule.status(at(5100)).sensorMissing, isTrue);
    expect(rule.status(at(5100)).tooHot, isTrue);
    rule.receive(3300, at(5200));
    expect(rule.status(at(5200)).sensorMissing, isFalse);
    expect(rule.status(at(5200)).tooHot, isFalse);
  });
}
