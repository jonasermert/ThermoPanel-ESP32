#pragma once

#include <Arduino.h>
#include <BLE2902.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <WiFi.h>
#include <esp_now.h>
#include <esp_wifi.h>

#include "board_config.h"

class AdvertisingCallbacks : public BLEServerCallbacks {
  void onDisconnect(BLEServer* server) override { server->startAdvertising(); }
};

inline BLEService* createService(const char* name, const char* uuid) {
  BLEDevice::init(name);
  auto* server = BLEDevice::createServer();
  server->setCallbacks(new AdvertisingCallbacks());
  return server->createService(uuid);
}

inline BLECharacteristic* createNotifiable(BLEService* service, const char* uuid) {
  auto* characteristic = service->createCharacteristic(
      uuid, BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  characteristic->addDescriptor(new BLE2902());
  return characteristic;
}

inline void advertise(BLEService* service, const char* uuid) {
  service->start();
  auto* advertising = BLEDevice::getAdvertising();
  advertising->addServiceUUID(uuid);
  advertising->setScanResponse(true);
  advertising->start();
}

inline bool startEspNow() {
  WiFi.mode(WIFI_STA);
  WiFi.disconnect();
  Serial.print("Station MAC: ");
  Serial.println(WiFi.macAddress());
  if (esp_wifi_set_channel(board::radioChannel, WIFI_SECOND_CHAN_NONE) != ESP_OK) {
    Serial.println("Could not set ESP-NOW channel");
    return false;
  }
  if (esp_now_init() != ESP_OK) {
    Serial.println("Could not start ESP-NOW");
    return false;
  }
  return true;
}

inline bool configuredMac(const uint8_t* mac) {
  for (size_t i = 0; i < 6; ++i) {
    if (mac[i] != 0) return true;
  }
  return false;
}
