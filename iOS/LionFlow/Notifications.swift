import Foundation
import UserNotifications

/// Local alerts from car-status changes. Called by `WidgetBridge.update()`, which runs both when the app is open
/// and after a background read, so foreground refreshes cannot silently skip an alert. Every alert follows one of
/// the six settings flags that already existed in `Core/Settings.swift`.
@MainActor
final class CarNotifier {
    static let shared = CarNotifier()
    private var last: State?

    private struct State: Codable, Equatable {
        var charging = false
        var chargeStatus: String? = nil
        var preheat = false
        var locked: Bool? = nil
        var battery: Double? = nil
        var serviceKm: Double? = nil
    }

    /// Ask only when the user switches an alert on, never at launch.
    static func ask() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func check(_ model: AppModel) {
        let s = model.prefs
        guard let st = model.ui.status, !model.isDemo, !st.moving else { return }
        let now = State(charging: st.isCharging, chargeStatus: st.chargingStatus,
                        preheat: st.preconditioningOn, locked: st.locked,
                        battery: st.batteryPct, serviceKm: st.kmToService)
        let old: State?
        if let last = last {
            old = last
        } else if let data = model.settings.notifySnapshot.data(using: .utf8),
                  let saved = try? JSONDecoder().decode(State.self, from: data) {
            old = saved
        } else {
            old = nil
        }
        last = now
        if let data = try? JSONEncoder().encode(now), let text = String(data: data, encoding: .utf8) {
            model.settings.notifySnapshot = text
        }
        guard let old = old else { return }

        if s.notifyChargeDone && old.charging && !now.charging && now.chargeStatus == "Finished" {
            post("charge-done", "Charging finished", "The car is fully charged.")
        }
        if s.notifyChargeStopped && old.charging && !now.charging && now.chargeStatus != "Finished" {
            post("charge-stopped", "Charging stopped", "Charging stopped before the car was full.")
        }
        if s.notifyPreheat && old.preheat && !now.preheat {
            post("preheat-done", "Pre-heating finished", "The cabin is at temperature.")
        }
        if s.notifyUnlocked && old.locked == true && now.locked == false {
            post("car-unlocked", "Car unlocked", "The car is unlocked and parked.")
        }
        if s.notifyLowBattery && !now.charging,
           let b = now.battery, let before = old.battery, before >= 20, b < 20 {
            post("low-battery", "Battery low", "About \(Int(b)) % left.")
        }
        if s.notifyService, let km = now.serviceKm, let before = old.serviceKm, before > 0, km <= 0 {
            post("service-due", "Service due", "The car reports that service is due.")
        }
    }

    private func post(_ id: String, _ title: String, _ body: String) {
        let center = UNUserNotificationCenter.current()
        center.getAuthorizationStatus { status in
            guard status == .authorized || status == .provisional else { return }
            let content = UNMutableNotificationContent()
            content.title = tr(title)
            content.body = tr(body)
            content.sound = .default
            // nil trigger: deliver now. The identifier also dedupes repeats of the same transition.
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
        }
    }
}
