#include <cassert>

#include "alarm_rule.h"

int main() {
  AlarmRule alarm;
  assert(alarm.flags(0) == 4);
  alarm.receive(3499, 100);
  assert(alarm.flags(100) == 0);
  alarm.receive(3500, 200);
  assert(alarm.flags(200) == 3);
  assert(alarm.flags(3200) == 1);
  alarm.receive(3400, 3500);
  alarm.receive(3700, 4000);
  assert(alarm.flags(4000) == 1);
  alarm.receive(3300, 4500);
  alarm.receive(3500, 4600);
  assert(alarm.flags(4600) == 3);
  alarm.mute();
  assert(alarm.flags(4700) == 1);
  assert(alarm.flags(10000) == 5);
  alarm.receive(protocol::invalidReading, 11000);
  assert(alarm.flags(11000) == 5);
  alarm.receive(3200, 11100);
  assert(alarm.flags(11100) == 0);

  AlarmRule overWrap;
  overWrap.receive(3500, 0xFFFFFF00U);
  assert(overWrap.flags(0x00000010U) == 3);
  assert(overWrap.flags(0x00000AB8U) == 1);

  uint8_t frame[protocol::frameSize];
  protocol::encodeFrame(frame, {4321, 123, -125});
  protocol::Reading reading{};
  assert(!protocol::decodeFrame(frame, sizeof(frame) - 1, reading));
  assert(protocol::decodeFrame(frame, sizeof(frame), reading));
  assert(reading.session == 4321 && reading.sequence == 123);
  assert(reading.centiDegrees == -125);
  assert(frame[10] == 0x83 && frame[11] == 0xFF);
  assert(protocol::newer(0, 0xFFFFFFFFU));
  assert(!protocol::newer(2, 2));
}
