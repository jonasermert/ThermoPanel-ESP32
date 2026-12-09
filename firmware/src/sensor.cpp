#include <cmath>
#include <cstdlib>
#include <cstring>

#include "links.h"
#include "protocol.h"

#ifndef SENSOR_MOCK
#include <Adafruit_MAX31865.h>
Adafruit_MAX31865 rtd(board::max31865ChipSelect);
#endif

namespace {
BLECharacteristic* temperature;
bool peerReady = false;
uint32_t session = 0;
uint32_t sequence = 0;
uint32_t previousSample = 0;
bool firstSample = true;

#ifdef SENSOR_MOCK
float mockCelsius = 30.0F;
bool mockFault = false;

void readSerial() {
  if (Serial.available() == 0) return;
  String input = Serial.readStringUntil('\n');
  input.trim();
  if (input == "fault") {
    mockFault = true;
    return;
  }
  const char* start = input.c_str();
  char* end = nullptr;
  const auto value = std::strtof(start, &end);
  if (end != start && *end == '\0' && std::isfinite(value) &&
      value >= -200.0F && value <= 300.0F) {
    mockFault = false;
    mockCelsius = value;
  } else {
    Serial.println("Enter a number (-200 to 300) or fault");
  }
}
#endif

int16_t sample() {
#ifdef SENSOR_MOCK
  if (mockFault) return protocol::invalidReading;
  const float celsius = mockCelsius;
#else
  const float celsius = rtd.temperature(board::rtdNominalOhms, board::referenceOhms);
  const uint8_t fault = rtd.readFault();
  if (fault != 0) {
    Serial.printf("MAX31865 fault 0x%02X\n", fault);
    rtd.clearFault();
    return protocol::invalidReading;
  }
#endif
  if (!std::isfinite(celsius) || celsius < -200.0F || celsius > 300.0F) {
    return protocol::invalidReading;
  }
  return static_cast<int16_t>(std::lround(celsius * 100.0F));
}
}  // namespace

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(30);

#ifdef SENSOR_MOCK
  Serial.println("Enter a temperature (e.g. 36.0) or fault");
#else
  rtd.begin(MAX31865_3WIRE);
#endif

  if (startEspNow() && configuredMac(board::alarmMac)) {
    esp_now_peer_info_t peer{};
    std::memcpy(peer.peer_addr, board::alarmMac, 6);
    peer.channel = board::radioChannel;
    peer.ifidx = WIFI_IF_STA;
    peerReady = esp_now_add_peer(&peer) == ESP_OK;
    if (!peerReady) Serial.println("Could not register alarm peer");
  } else {
    Serial.println("ESP-NOW peer unavailable; BLE still publishes temperature");
  }

  session = esp_random();
  auto* service = createService("Thermo Sensor", protocol::sensorService);
  temperature = createNotifiable(service, protocol::temperature);
  uint8_t initial[2];
  protocol::putTemperature(initial, protocol::invalidReading);
  temperature->setValue(initial, sizeof(initial));
  advertise(service, protocol::sensorService);
}

void loop() {
#ifdef SENSOR_MOCK
  readSerial();
#endif
  const uint32_t now = millis();
  if (firstSample || now - previousSample >= protocol::heartbeatMs) {
    firstSample = false;
    previousSample = now;
    const auto value = sample();
    uint8_t payload[2];
    protocol::putTemperature(payload, value);
    temperature->setValue(payload, sizeof(payload));
    temperature->notify();

    if (peerReady) {
      uint8_t frame[protocol::frameSize];
      protocol::encodeFrame(frame, {session, sequence++, value});
      const auto result = esp_now_send(board::alarmMac, frame, sizeof(frame));
      if (result != ESP_OK) Serial.printf("ESP-NOW enqueue: %d\n", result);
    }
  }
  delay(10);
}
