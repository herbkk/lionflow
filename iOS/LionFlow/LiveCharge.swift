import Foundation
import ActivityKit

/// The data a charging / pre-heating Live Activity shows. This file is part of both the app and the widget target
/// (see `project.yml`), so both sides use the same type. It holds no secrets and no position.
@available(iOS 16.1, *)
struct LiveChargeAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var line = ""
        var battery = ""
        var range = ""
    }
    var carName: String
}

@available(iOS 16.1, *)
enum LiveCharge {
    private static func content(_ snap: WidgetSnapshot) -> LiveChargeAttributes.ContentState {
        LiveChargeAttributes.ContentState(line: snap.chargeLine.isEmpty ? snap.cabinText : snap.chargeLine,
                                          battery: snap.batteryText,
                                          range: snap.rangeText + snap.rangeUnit)
    }

    /// Start a live view while the app is in the foreground. Apple only allows starting from the foreground
    /// (or from a Live Activity Intent); background calls may update or end one, but not start one.
    static func startIfActive(_ snap: WidgetSnapshot) {
        guard snap.charging || snap.precond, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard Activity<LiveChargeAttributes>.activities.isEmpty else { return }
        try? Activity.request(attributes: LiveChargeAttributes(carName: snap.name),
                              content: content(snap), pushType: nil)
    }

    /// Safe from any context: updates or ends an existing activity, never starts one.
    static func sync(_ snap: WidgetSnapshot) {
        let active = snap.charging || snap.precond
        let state = content(snap)
        for activity in Activity<LiveChargeAttributes>.activities {
            Task {
                if active { try? await activity.update(using: state) }
                else { try? await activity.end(using: state, dismissalPolicy: .immediate) }
            }
        }
    }
}
