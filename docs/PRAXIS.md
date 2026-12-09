# ThermoPanel ausprobieren

## 1. Mit der Flutter-Simulation anfangen

1. Entpacke die ZIP und öffne den Ordner `ThermoPanel` mit der `pubspec.yaml` in IntelliJ IDEA.
2. Führe `flutter pub get` aus. Wähle anschließend Chrome oder ein installiertes Gerät und starte `lib/main.dart`.
3. Prüfe, dass bei 30 °C beide simulierten Knoten verbunden sind. Tippe auf **36 °C**. Der Tonstatus wechselt für drei Sekunden auf aktiv.
4. Tippe auf **34 °C**. Der Status bleibt „zu hoch“. Tippe auf **32 °C** und dann wieder auf **36 °C**. Ein neuer Puls beginnt.
5. Tippe während des Pulses auf **Stummschalten**. Der Alarmknoten bestätigt den Befehl. Die Übertemperatur bleibt bestehen.
6. Schalte **BLE zum Sensor** aus. Die Messanzeige fällt weg. Der Alarm kann weiterhin über ESP-NOW auf die simulierte Temperatur reagieren.
7. Schalte BLE wieder ein und **ESP-NOW zwischen den Knoten** aus. Du siehst aktuelle Sensorwerte. Nach ungefähr fünf Sekunden meldet der Alarmknoten ausbleibende Sensordaten.
8. Schalte **BLE zum Alarmknoten** aus. Der Alarmzustand im Panel wird unbekannt. Das simulierte Gerät verarbeitet Messungen weiterhin, solange ESP-NOW aktiv ist.

Der Simulator zeigt den Zustand des Tons im UI. In der Firmware entspricht derselbe Zustand dem GPIO-Ausgang. Der Temperaturgraph sammelt ungefähr einen Wert pro Sekunde, hält die letzten 60 Sekunden im Speicher und unterbricht die Linie bei Messlücken.

## 2. Android und die echten ESP32

Richte zuerst beide Knoten nach [HARDWARE.md](HARDWARE.md) ein. Auf deinem Galaxy-Gerät brauchst du Bluetooth und für das Entwickeln die übliche Flutter/ADB-Verbindung.

```sh
flutter devices
flutter run -d DEINE_GERAETE_ID
```

Im Panel **Bluetooth** wählen. Erlaube der App den Zugriff auf Geräte in der Nähe. Ältere Android-Versionen können für BLE-Scans die Standortberechtigung verlangen. Die App sucht anhand der beworbenen Service-UUID nach beiden Knoten. Bringt ein Knoten keine Daten, prüfe erst dessen seriellen Monitor und nutze anschließend **ESP32 erneut suchen**. Bei mehreren identischen Sets in Reichweite immer nur das gewünschte Set für diesen Versuch einschalten. Das Panel verbindet sich pro Rolle mit dem zuerst gefundenen Gerät.

iOS und macOS haben eigene Berechtigungsdialoge und benötigen passende Apple-Entwicklertools fürs Bauen. Unter Linux prüfst du zuerst mit `bluetoothctl show`, ob BlueZ einen Controller sieht. Chrome ist im Projekt als Simulationsziel vorgesehen.

## 3. Raspberry Pi als stationäres Panel

### Flutter Linux Desktop

Benutze Raspberry Pi OS 64 Bit mit grafischer Sitzung und einem Flutter SDK für die Zielarchitektur. Auf dem Pi sollte `uname -m` für ein 64-Bit-ARM-System `aarch64` anzeigen. Prüfe Bluetooth mit `bluetoothctl show`. Installiere die [Flutter-Linux-Voraussetzungen](https://docs.flutter.dev/platform-integration/linux/setup) für dein System und starte im Projektordner.

```sh
flutter doctor -v
flutter pub get
flutter run -d linux
flutter build linux --release
find build/linux -type f -path '*/bundle/thermo_panel'
```

Öffne das gefundene Programm in der grafischen Sitzung. Wenn du es auf ein vergleichbares Zielsystem kopierst, übertrage das ganze Bundle samt `lib` und `data`. Für ein stationäres Panel kannst du das gebaute Programm später in den Autostart deiner grafischen Sitzung aufnehmen.

### flutter-pi

Der alternative Weg nutzt einen eigenen Embedder. Installiere auf dem Pi zunächst eine passende [flutter-pi-Version](https://github.com/ardera/flutter-pi). Flutter SDK und Ziel-Engine müssen zusammenpassen. Das Beispiel nimmt einen Pi 4 mit 64-Bit-OS und einen bereits eingerichteten `flutter-pi`-Runner an.

```sh
flutter pub global activate flutterpi_tool
dart pub global run flutterpi_tool:flutterpi_tool build --arch=arm64 --cpu=pi4 --release
rsync -a build/flutter_assets/ pi@raspberrypi:~/thermopanel-assets/
```

Am Pi in einer zur Installation passenden Konsolensitzung:

```sh
flutter-pi --release ~/thermopanel-assets
```

Teste zuerst Anzeige und Touch im Simulationsmodus. Prüfe anschließend auf deiner Engine und deinem Embedder den BLE-Scan. Der Linux-Desktop-Build ist der primäre Weg für BLE auf dem Pi. Der alternative Embedder wurde für dieses Projekt nicht auf einem echten Pi getestet.

## 4. Was du im Code verfolgen kannst

- **Sensorwert bis zum Widget.** `sensor.cpp` → BLE-Characteristic → `BleDevices` → `PanelController` → Temperaturkarte. Der BLE-Adapter hängt den Listener vor der Subscription ein und verhindert, dass ein überholter initialer Read eine eingetroffene Notification überschreibt.
- **Sensorwert bis zum Alarm.** `sensor.cpp` → ESP-NOW-Datagramm → Empfangs-Queue → `AlarmRule` in `alarm.cpp` → GPIO.
- **Stummschalten.** Dashboard → BLE-Write mit Befehls-ID → Queue im Alarmknoten → Stummschaltung → Status-Notification mit derselben ID.
- **Simulation.** `SimulatedDevices` und das Dart-Regelwerk ersetzen die physische Hardware. Die Widgets hören weiterhin auf dieselben Ereignisse.
- **Lücken.** Eine echte BLE-Trennung verwirft den Zeitstempel sofort. Bei einer offenen Verbindung ohne Nachrichten lässt ein Frischefenster den letzten Wert verfallen.

Als mögliche Erweiterung lässt sich am Pi ein MQTT-Gateway hinzufügen, falls ein zweites Panel die Werte außerhalb der BLE-Reichweite braucht. Der lokale Alarm kann seine ESP-NOW-Strecke dabei behalten.
