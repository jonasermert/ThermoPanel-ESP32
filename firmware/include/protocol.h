#pragma once

#include <cstddef>
#include <cstdint>

namespace protocol {
constexpr char sensorService[] = "5ad10001-e318-42be-9198-b0c909abce01";
constexpr char temperature[] = "5ad10002-e318-42be-9198-b0c909abce01";
constexpr char alarmService[] = "5ad10011-e318-42be-9198-b0c909abce01";
constexpr char status[] = "5ad10012-e318-42be-9198-b0c909abce01";
constexpr char mute[] = "5ad10013-e318-42be-9198-b0c909abce01";

constexpr int16_t invalidReading = -32768;
constexpr uint32_t heartbeatMs = 1000;
constexpr uint32_t staleMs = 5000;
constexpr size_t frameSize = 12;

inline void putU32(uint8_t* out, uint32_t value) {
  for (size_t i = 0; i < 4; ++i) {
    out[i] = static_cast<uint8_t>(value >> (8 * i));
  }
}

inline uint32_t getU32(const uint8_t* bytes) {
  uint32_t value = 0;
  for (size_t i = 0; i < 4; ++i) {
    value |= static_cast<uint32_t>(bytes[i]) << (8 * i);
  }
  return value;
}

inline void putTemperature(uint8_t* bytes, int16_t value) {
  const auto bits = static_cast<uint16_t>(value);
  bytes[0] = static_cast<uint8_t>(bits);
  bytes[1] = static_cast<uint8_t>(bits >> 8);
}

inline int16_t getTemperature(const uint8_t* bytes) {
  const int32_t bits = bytes[0] | (static_cast<int32_t>(bytes[1]) << 8);
  return static_cast<int16_t>(bits >= 32768 ? bits - 65536 : bits);
}

struct Reading {
  uint32_t session;
  uint32_t sequence;
  int16_t centiDegrees;
};

inline void encodeFrame(uint8_t* bytes, const Reading& reading) {
  bytes[0] = 'T';
  bytes[1] = 1;
  putU32(bytes + 2, reading.session);
  putU32(bytes + 6, reading.sequence);
  putTemperature(bytes + 10, reading.centiDegrees);
}

inline bool decodeFrame(const uint8_t* bytes, size_t size, Reading& result) {
  if (size != frameSize || bytes[0] != 'T' || bytes[1] != 1) return false;
  result = {getU32(bytes + 2), getU32(bytes + 6), getTemperature(bytes + 10)};
  return true;
}

inline bool newer(uint32_t candidate, uint32_t previous) {
  const uint32_t distance = candidate - previous;
  return distance != 0 && distance < 0x80000000U;
}
}  // namespace protocol
