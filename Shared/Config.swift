import Foundation

/// App-wide identifiers that must match the entitlements and the Xcode project.
///
/// If you change the bundle prefix in `project.yml`, change `appGroup` to match the
/// App Group capability you enable on BOTH the app and the widget extension targets.
/// The App Group is what lets the app and the widget share a single source of truth
/// (spec R25): a value addressed from either surface is written to the same container.
enum Config {
    /// Shared App Group container id. Must be enabled on the app *and* the widget.
    static let appGroup = "group.com.noahjefferson.PriorityGauge"

    /// Key under which the encoded `AppState` is stored in the shared defaults.
    static let stateKey = "PriorityGauge.AppState.v1"
}
