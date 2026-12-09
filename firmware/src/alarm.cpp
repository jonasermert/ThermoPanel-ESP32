#include <cstring>

#include "alarm_rule.h"
#include "links.h"

namespace {
AlarmRule rule;
BLECharacteristic* status;
QueueHandle_t readings;
QueueHandle_t muteRequests;
uint8_t receipt = 0;
uint8_t previousFlags = 0xFF;
uint8_t previousReceipt = 0;
uint32_t lastPublication = 0;
bool seenPacket = false;
protocol::Reading previousReading{};
bool rawPressed = false;
bool stablePressed = false;
uint32_t buttonChangedAt = 0;

void onReading(const uint8_t* mac, const uint8_t* bytes, int size) {
  if (std::memcmp(mac, board::sensorMac, 6) != 0 || size < 0) return;
  protocol::Reading reading{};
  if (protocol::decodeFrame(bytes, static_cast<size_t>(size), reading)) {
    xQueueOverwrite(readings, &reading);
  }
}

class MuteCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* characteristic) override {
    const auto value = characteristic->getValue();
    if (value.size() != 1 || value[0] == 0) return;
    const auto id = static_cast<uint8_t>(value[0]);
    xQueueOverwrite(muteRequests, &id);
  }
};

void updateButton(uint32_t now) {
  const bool pressed = digitalRead(board::muteButtonPin) == LOW;
  if (pressed != rawPressed) {
    rawPressed = pressed;
    buttonChangedAt = now;
  }
  if (rawPressed != stablePressed && now - buttonChangedAt >= 30) {
    stablePressed = rawPressed;
    if (stablePressed) rule.mute();
  }
}

void writeOutput(bool sounding) {
  digitalWrite(board::outputPin, sounding == board::outputActiveHigh ? HIGH : LOW);
}
}  // namespace

void setup() {
  Serial.begin(115200);
  pinMode(board::outputPin, OUTPUT);
  writeOutput(false);
  pinMode(board::muteButtonPin, INPUT_PULLUP);
  readings = xQueueCreate(1, sizeof(protocol::Reading));
  muteRequests = xQueueCreate(1, sizeof(uint8_t));
  if (readings == nullptr || muteRequests == nullptr) {
    Serial.println("Queue allocation failed");
    for (;;) delay(1000);
  }
  if (startEspNow() && configuredMac(board::sensorMac)) {
    if (esp_now_register_recv_cb(onReading) != ESP_OK) {
      Serial.println("Could not register receive callback");
    }
  } else {
    Serial.println("Sensor peer unavailable; configure its station MAC");
  }

  auto* service = createService("Thermo Alarm", protocol::alarmService);
  status = createNotifiable(service, protocol::status);
  uint8_t initial[] = {4, 0};
  status->setValue(initial, sizeof(initial));
  auto* mute = service->createCharacteristic(
      protocol::mute, BLECharacteristic::PROPERTY_WRITE);
  mute->setCallbacks(new MuteCallbacks());
  advertise(service, protocol::alarmService);
}

void loop() {
  const uint32_t now = millis();
  protocol::Reading reading{};
  if (xQueueReceive(readings, &reading, 0) == pdTRUE &&
      (!seenPacket || reading.session != previousReading.session ||
       protocol::newer(reading.sequence, previousReading.sequence))) {
    seenPacket = true;
    previousReading = reading;
    rule.receive(reading.centiDegrees, now);
  }

  if (xQueueReceive(muteRequests, &receipt, 0) == pdTRUE) rule.mute();
  updateButton(now);

  const auto flags = rule.flags(now);
  writeOutput((flags & 2) != 0);
  if (flags != previousFlags || receipt != previousReceipt ||
      now - lastPublication >= protocol::heartbeatMs) {
    uint8_t payload[] = {flags, receipt};
    status->setValue(payload, sizeof(payload));
    status->notify();
    previousFlags = flags;
    previousReceipt = receipt;
    lastPublication = now;
  }
  delay(10);
}
