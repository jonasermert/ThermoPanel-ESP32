#pragma once

#include <cstdint>

namespace board {
constexpr uint8_t radioChannel = 6;

// Replace these placeholders with the station MACs printed by both boards.
constexpr uint8_t sensorMac[] = {0, 0, 0, 0, 0, 0};
constexpr uint8_t alarmMac[] = {0, 0, 0, 0, 0, 0};

constexpr int outputPin = 2;
constexpr bool outputActiveHigh = true;
constexpr int muteButtonPin = 27;

constexpr int max31865ChipSelect = 5;
constexpr float rtdNominalOhms = 100.0F;
constexpr float referenceOhms = 430.0F;
}  // namespace board
