# Wire protocol

All integers are little-endian. Temperatures use signed 16-bit integers scaled by 100. `0x8000` represents an invalid reading.

| BLE service suffix | Characteristic suffix | Operation | Payload |
| --- | --- | --- | --- |
| 0001 | 0002 | Read, Notify | 2 bytes, temperature |
| 0011 | 0012 | Read, Notify | 2 bytes, status flags and last mute receipt |
| 0011 | 0013 | Write with response | 1 byte, receipt ID from 1 to 255 |

For example, the alarm status characteristic UUID is `5ad10012-e318-42be-9198-b0c909abce01`. Complete constants live in `PanelProtocol` and `firmware/include/protocol.h`. Flag bits 0, 1, and 2 mean high temperature, output active, and missing sensor input, respectively. A zero receipt means the alarm board has not processed an app mute request since boot. A GATT write reply confirms the write. A returned receipt in status confirms that the firmware handled the command.

## ESP-NOW frame

| Byte offset | Size | Description |
| --- | --- | --- |
| 0 | 1 | Magic byte `T` |
| 1 | 1 | Protocol version, currently 1 |
| 2 | 4 | Random sender session chosen at boot |
| 6 | 4 | Sequence counter within the session |
| 10 | 2 | Encoded temperature |

The sensor sends its latest reading approximately every second. The alarm accepts newer readings per sender session using unsigned wraparound arithmetic. It uses a one-item receive queue so the BLE or Wi-Fi callbacks never block waiting for the main loop. The app uses BLE, while firmware-to-firmware telemetry uses ESP-NOW directly. There is no application acknowledgment for the periodic temperature frames. The next frame replaces the missed measurement. For safety-critical use, this design would need a different delivery, validation and fail-safe policy.

## Alarm rule

- Arm at boot or after a valid reading at or below 33.00 °C.
- Trip on a reading at or above 35.00 °C while armed.
- Stop the pulse after 3 seconds, on mute, on input fault or on return to normal.
- Preserve the previously observed high-temperature state during a sensor outage. A valid low reading rearms the alarm.
- Report missing input after 5 seconds without a valid frame or immediately on an explicit invalid sample.
- The panel independently expires old data from either BLE connection after 5 seconds. The alarm node's missing flag describes its ESP-NOW input and can appear while direct BLE temperature values are still available.

References: [ESP-NOW](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-reference/network/esp_now.html), [universal_ble](https://pub.dev/packages/universal_ble), [conference talk](https://www.youtube.com/watch?v=OnXsZ0QWSZ8).
