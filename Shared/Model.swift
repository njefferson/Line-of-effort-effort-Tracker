import Foundation

// MARK: - Lines of Effort

/// A durable Line of Effort (LOE). Not a task — a standing area of attention that
/// accrues *neglect* over the user's own actions and is reset by "addressing" it.
struct LOE: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    /// Per-address increment applied to *other* LOEs. Integer ≥ 1. (Spec R17)
    var weight: Int = 1
    /// Accrued neglect. Integer ≥ 0, clamped to the bar total. (Spec R3)
    var counter: Int = 0
    /// A held LOE is frozen: excluded from increments and not addressable. (Spec R4)
    var held: Bool = false

    init(id: UUID = UUID(), name: String, weight: Int = 1, counter: Int = 0, held: Bool = false) {
        self.id = id
        self.name = name
        self.weight = max(1, weight)
        self.counter = max(0, counter)
        self.held = held
    }
}

// MARK: - Zones

/// The three contiguous bands of the bar, measured in segment counts.
/// Sum is the bar's total segment count. (Spec §2, R8, R18)
struct ZoneConfig: Codable, Equatable, Hashable {
    var operating: Int
    var warning: Int
    var crisis: Int

    var total: Int { operating + warning + crisis }

    init(operating: Int, warning: Int, crisis: Int) {
        self.operating = max(0, operating)
        self.warning = max(0, warning)
        self.crisis = max(1, crisis)
    }
}

enum Band: String, Codable {
    case operating, warning, crisis

    var label: String {
        switch self {
        case .operating: return "operating"
        case .warning: return "warning"
        case .crisis: return "crisis"
        }
    }
}

extension ZoneConfig {
    /// Band that a 1-based segment index falls into (bottom-to-top). (Spec R8, R14)
    func band(forSegment seg: Int) -> Band {
        if seg <= operating { return .operating }
        if seg <= operating + warning { return .warning }
        return .crisis
    }

    /// Band that a counter value currently occupies, or nil when at zero.
    func band(forCounter c: Int) -> Band? {
        guard c > 0 else { return nil }
        return band(forSegment: min(c, total))
    }
}

// MARK: - Colors

/// Per-profile color scheme. Meaning is carried by segment *position* (which band),
/// never by color alone, so these are purely cosmetic. (Spec R12, R14)
struct Palette: Codable, Equatable, Hashable {
    var operating: HexColor
    var warning: HexColor
    var crisis: HexColor
    var background: HexColor
    /// Color of unlit / dimmed segments.
    var dimmed: HexColor

    func color(for band: Band) -> HexColor {
        switch band {
        case .operating: return operating
        case .warning: return warning
        case .crisis: return crisis
        }
    }
}

// MARK: - Profile (persona)

/// An independent context (e.g. Work vs Personal) with its own LOEs, zones, colors.
/// Profiles are isolated from one another. (Spec R16, A9)
struct Profile: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var loes: [LOE]
    var zones: ZoneConfig
    var colors: Palette

    init(id: UUID = UUID(), name: String, loes: [LOE], zones: ZoneConfig, colors: Palette) {
        self.id = id
        self.name = name
        self.loes = loes
        self.zones = zones
        self.colors = colors
    }
}

// MARK: - App state

/// The whole persisted state: every profile and the currently selected one.
struct AppState: Codable, Equatable {
    var profiles: [Profile]
    var selectedProfileID: UUID

    var selectedProfile: Profile {
        get { profiles.first(where: { $0.id == selectedProfileID }) ?? profiles[0] }
        set {
            if let i = profiles.firstIndex(where: { $0.id == newValue.id }) {
                profiles[i] = newValue
            }
        }
    }
}
