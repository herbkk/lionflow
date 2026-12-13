import AppIntents

/// Siri and Shortcuts entry points. An intent runs without UI, so Face ID / the PIN dialog from `RootView` cannot
/// be shown: every command intent checks the explicit opt-in in Settings first. The read-only status intent is
/// always allowed. Control Center controls and the Action button can reuse these intents later.
@available(iOS 16.0, *)
private func intentCommand(_ body: @escaping @MainActor () -> String) async -> String {
    await MainActor.run(body: body)
}

@available(iOS 16.0, *)
struct PreheatIntent: AppIntent {
    static let title: LocalizedStringResource = "Pre-heat my car"
    static let description = IntentDescription("Starts pre-heating on your connected car.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = await intentCommand {
            let m = AppHolder.shared.model
            guard m.prefs.allowIntentsWithoutConfirm else { return "Enable Siri and Shortcuts in LionFlow Settings first." }
            guard m.remoteReady else { return "Set up remote control in LionFlow first." }
            guard m.ui.commandInProgress == nil else { return "Another command is still running." }
            m.prewakeForAction()
            m.preconditioning(true)
            return "Starting pre-heating."
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

@available(iOS 16.0, *)
struct ChargeIntent: AppIntent {
    static let title: LocalizedStringResource = "Start charging my car"
    static let description = IntentDescription("Starts charging on your connected car.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = await intentCommand {
            let m = AppHolder.shared.model
            guard m.prefs.allowIntentsWithoutConfirm else { return "Enable Siri and Shortcuts in LionFlow Settings first." }
            guard m.remoteReady else { return "Set up remote control in LionFlow first." }
            guard m.ui.commandInProgress == nil else { return "Another command is still running." }
            m.prewakeForAction()
            m.charging(true)
            return "Starting charging."
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

@available(iOS 16.0, *)
struct LockIntent: AppIntent {
    static let title: LocalizedStringResource = "Lock my car"
    static let description = IntentDescription("Locks your connected car.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = await intentCommand {
            let m = AppHolder.shared.model
            guard m.prefs.allowIntentsWithoutConfirm else { return "Enable Siri and Shortcuts in LionFlow Settings first." }
            guard m.remoteReady else { return "Set up remote control in LionFlow first." }
            guard m.ui.commandInProgress == nil else { return "Another command is still running." }
            m.prewakeForAction()
            m.lockCar(true)
            return "Locking the car."
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

@available(iOS 16.0, *)
struct CarStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "My car's battery"
    static let description = IntentDescription("Reads the last known battery or fuel level and range.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = await intentCommand { () -> String in
            let m = AppHolder.shared.model
            guard let st = m.ui.status else { return "No car data yet. Open LionFlow once." }
            let value = Caps.battery(st) ? st.batteryPct : st.fuelPct
            let level = value.map { "\(Int($0)) %" } ?? "unknown"
            let raw = Caps.battery(st) ? st.rangeKm : st.fuelRangeKm
            let miles = m.prefs.distanceUnit == "mi"
            let range = raw.map { "\(Int(($0 * (miles ? 0.621371 : 1)).rounded())) \(miles ? "mi" : "km")" } ?? "unknown"
            return "\(Caps.battery(st) ? "Battery" : "Fuel") \(level), range \(range)."
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

@available(iOS 16.0, *)
struct LionFlowShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: PreheatIntent(), phrases: ["Pre-heat my \(.applicationName)"]),
        AppShortcut(intent: ChargeIntent(), phrases: ["Start charging my \(.applicationName)"]),
        AppShortcut(intent: LockIntent(), phrases: ["Lock my \(.applicationName)"]),
        AppShortcut(intent: CarStatusIntent(), phrases: ["How much charge does my \(.applicationName) have?"]),
    }
}
