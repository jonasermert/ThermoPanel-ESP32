# ThermoPanel

A Flutter and ESP32 project for a local temperature monitor. The app opens in simulation mode. Real hardware uses two ESP32 boards, with BLE for the panel and ESP-NOW between the boards.

**Start here for the walkthrough:** [Praxisanleitung](docs/PRAXIS.md). The [hardware guide](docs/HARDWARE.md) covers the firmware, wiring and physical tests. [Protocol](docs/PROTOCOL.md) documents the bytes and state transitions.

## Get started

Flutter 3.50.x is the reference toolchain. Install Flutter and the tooling for your target platform, then open the project root in IntelliJ IDEA.

```sh
flutter pub get
flutter devices
flutter run -d chrome
```

Chrome is a convenient target for the simulation. Use Android or Flutter Linux Desktop for the first BLE hardware tests. The repository also contains iOS and macOS runners. The Raspberry Pi guide covers both Linux Desktop and the separate flutter-pi embedder.

## What you can try

- Change temperature with the slider or jump to 32, 34 or 36 °C.
- Observe a 35 °C trigger, 33 °C reset and a three-second output pulse.
- Mute the output and see the alarm node acknowledge the command.
- Simulate each BLE connection and the ESP-NOW connection independently.
- Connect to the two real ESP32 services and watch the live status and 60-second history.
- Run the sensor board with temperatures from its serial monitor or with a PT100 and a MAX31865.

The app receives the authoritative alarm state from the real alarm board. The simulator runs the equivalent logic in Dart. Stale readings and alarm status expire independently. Firmware runs the local alarm while the app is closed.

The dashboard follows the system light or dark appearance. It displays the current reading and device status in separate cards, with a 60-second chart that marks both alarm thresholds. The simulation setpoint remains available if a view is resized or a simulated connection is interrupted.

## Layout

| Directory | Contents |
| --- | --- |
| `lib/panel/domain/` | Hysteresis and binary BLE codecs |
| `lib/panel/data/` | BLE and simulation adapters behind a shared event interface |
| `lib/panel/application/` | Riverpod state, freshness, history and command acknowledgment |
| `lib/panel/presentation/` | Responsive Material dashboard, history graph and simulation controls |
| `firmware/` | PlatformIO sensor and alarm firmware plus host-side C++ tests |
| `test/` | Flutter domain, protocol and dashboard tests |

## Verify

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
```

```sh
cd firmware
pio run
c++ -std=c++17 -Wall -Wextra -Werror -Iinclude native_test/alarm_test.cpp -o /tmp/thermopanel-test
/tmp/thermopanel-test
```

This is a low-voltage learning project for a local setup. The BLE write characteristic is intended for a trusted lab. The project source is supplied with this archive. Flutter, its packages and the firmware libraries retain their own licenses.
