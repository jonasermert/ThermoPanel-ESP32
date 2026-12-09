import Foundation
import Testing

struct RunnerTests {
  @Test func bluetoothUsageDescriptionIsPresent() {
    let description = Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription")
    #expect((description as? String)?.isEmpty == false)
  }
}
