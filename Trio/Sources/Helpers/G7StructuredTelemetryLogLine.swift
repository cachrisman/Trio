import Foundation
import G7SensorKit

/// Canonical key order for G7 cloud logs: `module` → `sensor_name` → `event` → optional fields.
/// Pipeline code may append further keys (e.g. battery) after this string.
enum G7StructuredTelemetryLogLine {
    /// G7SensorKit telemetry (`module=g7_core`).
    static func formatCoreTelemetry(sensorName: String, payload: G7TelemetryPayload) -> String {
        if payload.fields.isEmpty {
            return "module=g7_core sensor_name=\(sensorName) event=\(payload.event)"
        }
        return "module=g7_core sensor_name=\(sensorName) event=\(payload.event) \(payload.fields)"
    }

    /// Watch direct BLE observer (`module=g7_ble`).
    static func formatBleModule(sensorName: String, event: String, fields: String) -> String {
        if fields.isEmpty {
            return "module=g7_ble sensor_name=\(sensorName) event=\(event)"
        }
        return "module=g7_ble sensor_name=\(sensorName) event=\(event) \(fields)"
    }
}
