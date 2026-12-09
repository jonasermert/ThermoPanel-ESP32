#pragma once

#include "protocol.h"

class AlarmRule {
 public:
  static constexpr int16_t upper = 3500;
  static constexpr int16_t lower = 3300;
  static constexpr uint32_t pulseMs = 3000;

  void receive(int16_t value, uint32_t now) {
    if (value == protocol::invalidReading) {
      hasReading_ = false;
      pulse_ = false;
      return;
    }
    hasReading_ = true;
    lastReading_ = now;
    if (!tooHot_ && value >= upper) {
      tooHot_ = true;
      pulse_ = true;
      pulseStarted_ = now;
    } else if (tooHot_ && value <= lower) {
      tooHot_ = false;
      pulse_ = false;
    }
  }

  void mute() { pulse_ = false; }

  uint8_t flags(uint32_t now) {
    const bool missing = !hasReading_ || now - lastReading_ >= protocol::staleMs;
    if (pulse_ && (missing || now - pulseStarted_ >= pulseMs)) pulse_ = false;
    return (tooHot_ ? 1 : 0) | (pulse_ ? 2 : 0) | (missing ? 4 : 0);
  }

 private:
  bool tooHot_ = false;
  bool pulse_ = false;
  bool hasReading_ = false;
  uint32_t lastReading_ = 0;
  uint32_t pulseStarted_ = 0;
};
