# ESP32-Aufbau und Hardwaretests

## Teile für den Aufbau

- Zwei klassische ESP32-DevKit-Boards mit ESP32-WROOM und USB-Datenkabeln. Die PlatformIO-Umgebung verwendet `esp32dev`.
- Für die erste Alarmprobe eine LED mit 330-Ω-Serienwiderstand. Ein Taster ist optional.
- Für echte Messungen ein PT100 mit drei Leitern und ein MAX31865-Modul in der PT100-Ausführung.
- Optional ein aktiver 3,3-V-Summer mit geeignetem Treibermodul. Die Anleitung verwendet ausschließlich USB-versorgte Kleinspannung und demonstriert den Ausgang zuerst mit einer LED.

## Firmware vorbereiten

Installiere [PlatformIO Core](https://docs.platformio.org/en/latest/core/installation/index.html) und öffne ein Terminal im Ordner `firmware`. Verbinde die Boards zunächst einzeln. Ermittle jeweils den seriellen Port mit `pio device list`.

| Umgebung | Zweck |
| --- | --- |
| `sensor_mock` | Sensorknoten mit serieller Temperatureingabe |
| `sensor_pt100` | Sensorknoten mit MAX31865 und PT100 |
| `alarm` | Alarmknoten mit Ausgang und optionalem Taster |

### MAC-Adressen eintragen

1. Lade `sensor_mock` auf das Sensorboard und `alarm` auf das Alarmboard. Ersetze in den Befehlen `PORT` durch den jeweiligen Port.
2. Öffne den Monitor mit 115200 Baud und drücke am Board einmal Reset. Lies die Zeile `Station MAC:` ab. Schließe den Monitor vor dem nächsten Upload.
3. Trage beide Adressen als sechs Hex-Bytes in `include/board_config.h` ein. Aus `AA:BB:CC:01:02:03` wird zum Beispiel `{0xAA, 0xBB, 0xCC, 0x01, 0x02, 0x03}`. Der Alarmknoten filtert nach `sensorMac`. Der Sensor sendet an `alarmMac`. Beide laufen auf Kanal 6.
4. Flashe beide Knoten erneut.

```sh
pio run -e sensor_mock -t upload --upload-port PORT
pio run -e alarm -t upload --upload-port PORT
pio device monitor --port PORT --baud 115200 --eol LF
```

Am Sensor-Monitor sind `36.0`, `33.0` und `fault` gültige Eingaben. `fault` simuliert einen ungültigen Sensorwert. Die nächste gültige Zahl setzt den Mock zurück. Beide Knoten veröffentlichen jede Sekunde ihren jeweiligen Zustand.

## Alarmboard anschließen

| ESP32 | Anschluss |
| --- | --- |
| GPIO 2 | Über 330 Ω an die Anode der LED |
| GND | Kathode der LED |
| GPIO 27 | Eine Seite des optionalen Tasters |
| GND | Andere Seite des optionalen Tasters |

Es gibt ESP32-Boardvarianten mit einer bereits an GPIO 2 angeschlossenen LED und Varianten mit anderer Belegung. Passe `outputPin` und `outputActiveHigh` an dein Board an. Nutze für einen Summer ein fürs Modul geeignetes Niederspannungs-Treibermodul. GPIO steuert dessen Logikeingang. Versorgung und zulässige Pegel richten sich nach dem Modul-Datenblatt. Der Taster ist entprellt und beendet den Puls lokal. [ESP32-DevKitC-Pinbelegung](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp32-devkitc/user_guide.html)

## PT100 auf dem Sensorboard

Die folgende Zuordnung gilt für den klassischen ESP32 mit dem Standard-SPI-Bus und ein MAX31865-PT100-Breakout, das für 3,3-V-Logik geeignet ist. Verdrahte stromlos.

| ESP32 | MAX31865-Breakout |
| --- | --- |
| 3V3 | VIN am passenden 3,3-V-tauglichen Breakout |
| GND | GND |
| GPIO 18 | SCK / CLK |
| GPIO 23 | SDI / MOSI |
| GPIO 19 | SDO / MISO |
| GPIO 5 | CS |

Konfiguriere die Lötjumper und Sensorklemmen nach der Anleitung **deines** Breakouts für einen 3-Leiter-PT100. Die Firmware startet mit `MAX31865_3WIRE`, 100 Ω Nennwiderstand und 430 Ω Referenz. Kontrolliere den Referenzwiderstand des Moduls und korrigiere `referenceOhms` bei Abweichung. Nach erfolgreicher Probe mit `sensor_mock` lade `sensor_pt100` auf dasselbe Board. Bei einer anderen Leiterzahl musst du Firmware und Jumper gemeinsam anpassen. [Adafruit-MAX31865-Anschlüsse und Jumper](https://learn.adafruit.com/adafruit-max31865-rtd-pt100-amplifier/pinouts)

```sh
pio run -e sensor_pt100 -t upload --upload-port PORT
```

## Abnahme auf dem Tisch

| Versuch | Erwartung |
| --- | --- |
| Sensor sendet 36 °C, App geschlossen | LED leuchtet rund drei Sekunden |
| Danach 34 °C und erneut 36 °C | LED pulst nicht erneut |
| Danach 33 °C und erneut 36 °C | Neuer Puls |
| Während Puls lokal Taster drücken | LED erlischt, Übertemperatur bleibt gemeldet |
| In der App stummschalten | Alarmknoten meldet die Befehls-ID zurück |
| Sensor ausschalten | Temperaturalterung oder Trennung sichtbar, Alarmknoten meldet Datenlücke nach fünf Sekunden |
| Sensor bricht Messung mit `fault` ab | App erhält „keine Messung“, Alarmknoten meldet Datenlücke unmittelbar nach dem nächsten Paket |
| Sensor neu starten | Neue Sendesitzung wird akzeptiert |
| Handy trennen und später neu suchen | BLE-Verbindungen und Gerätestatus lassen sich neu aufbauen |

Die Funkverbindungen dieses Laboraufbaus sind unverschlüsselt. MAC-Filter und Service-UUIDs unterscheiden Rollen und Geräte, bieten aber keine Authentifizierung. Verwende den Aufbau mit LED oder kleinem Summer als Lernmittel.
