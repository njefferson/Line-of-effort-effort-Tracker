import AppIntents
import WidgetKit

/// Interactive-widget intent (spec R22): tapping an LOE on the widget addresses it
/// directly, without opening the app. The widget passes the LOE's stable id.
struct AddressLOEIntent: AppIntent {
    static var title: LocalizedStringResource = "Address LOE"
    static var description = IntentDescription("Reset a Line of Effort's neglect counter to zero.")
    static var isDiscoverable = false   // widget-button use; surfaced separately for Shortcuts

    @Parameter(title: "LOE ID")
    var loeID: String

    init() {}
    init(loeID: UUID) { self.loeID = loeID.uuidString }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: loeID) {
            Store.shared.address(loeID: id)
            WidgetCenter.shared.reloadAllTimelines()   // R23: refresh on user action, not on a timer
        }
        return .result()
    }
}

/// Toggle hold from the widget (spec R4 via R22).
struct ToggleHoldIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Hold"
    static var isDiscoverable = false

    @Parameter(title: "LOE ID")
    var loeID: String

    init() {}
    init(loeID: UUID) { self.loeID = loeID.uuidString }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: loeID) {
            Store.shared.toggleHold(loeID: id)
            WidgetCenter.shared.reloadAllTimelines()
        }
        return .result()
    }
}

// MARK: - Automation by name (Spec R27)

/// Address an LOE by its *name* so external automation (Shortcuts, OmniFocus) can act
/// without knowing internal ids (spec R27, A11). This is the minimum required action.
struct AddressLOEByNameIntent: AppIntent {
    static var title: LocalizedStringResource = "Address LOE by Name"
    static var description = IntentDescription(
        "Reset a Line of Effort by its name in the selected or a named profile."
    )
    static var openAppWhenRun = false

    @Parameter(title: "LOE Name")
    var name: String

    @Parameter(title: "Profile Name", description: "Leave empty to use the selected profile.")
    var profileName: String?

    init() {}
    init(name: String, profileName: String? = nil) {
        self.name = name
        self.profileName = profileName
    }

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let ok = Store.shared.address(named: name, inProfileNamed: profileName)
        WidgetCenter.shared.reloadAllTimelines()
        return .result(value: ok)
    }
}

/// Hold or unhold an LOE by name (spec R27).
struct SetHoldByNameIntent: AppIntent {
    static var title: LocalizedStringResource = "Hold or Unhold LOE by Name"
    static var openAppWhenRun = false

    @Parameter(title: "LOE Name")
    var name: String

    @Parameter(title: "Held")
    var held: Bool

    @Parameter(title: "Profile Name", description: "Leave empty to use the selected profile.")
    var profileName: String?

    init() {}

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let ok = Store.shared.setHold(held, named: name, inProfileNamed: profileName)
        WidgetCenter.shared.reloadAllTimelines()
        return .result(value: ok)
    }
}

/// Spoken / suggested Shortcuts phrases. The "address LOE by name" action is what the
/// OmniFocus bridge calls when a task completes (spec R28, "fed by the task manager").
struct PriorityGaugeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddressLOEByNameIntent(),
            phrases: [
                "Address \(.applicationName)",
                "Address \(\.$name) in \(.applicationName)",
            ],
            shortTitle: "Address LOE",
            systemImageName: "checkmark.circle"
        )
        AppShortcut(
            intent: SetHoldByNameIntent(),
            phrases: [
                "Hold \(\.$name) in \(.applicationName)",
            ],
            shortTitle: "Hold LOE",
            systemImageName: "pause.circle"
        )
    }
}
