import Foundation

/// Named color presets (spec R13) and first-run seed content (spec §12).
enum Presets {

    /// Go / Caution / Stop: operating = green, warning = yellow, crisis = red.
    static let goCautionStop = Palette(
        operating: HexColor("#34C759"),
        warning:   HexColor("#FFD60A"),
        crisis:    HexColor("#FF3B30"),
        background: HexColor("#000000"),   // R13 default assumes a dark background
        dimmed:    HexColor("#2C2C2E")
    )

    /// Cold / Action / Crisis (thermal): operating = dark blue, warning = light blue,
    /// crisis = white. Assumes a dark background (white-as-crisis only reads on dark).
    static let thermal = Palette(
        operating: HexColor("#0A2A6B"),
        warning:   HexColor("#4DA6FF"),
        crisis:    HexColor("#FFFFFF"),
        background: HexColor("#000000"),
        dimmed:    HexColor("#1C1C1E")
    )

    struct NamedScheme: Identifiable {
        var id: String { name }
        let name: String
        let scheme: Palette
    }

    static let all: [NamedScheme] = [
        NamedScheme(name: "Go / Caution / Stop", scheme: goCautionStop),
        NamedScheme(name: "Cold / Action / Crisis", scheme: thermal),
    ]

    /// Default zones (spec §12): total ≈ 20, crisis = 3, warning ≥ largest weight.
    /// With a max weight of 3 a warning of 6 honors R9 (twice the weight).
    static let defaultZones = ZoneConfig(operating: 11, warning: 6, crisis: 3)

    /// Two example profiles seeded on first run; everything stays user-editable.
    static func seedState() -> AppState {
        let work = Profile(
            name: "Work",
            loes: [
                LOE(name: "Delivery", weight: 3),
                LOE(name: "Team", weight: 2),
                LOE(name: "Planning", weight: 2),
                LOE(name: "Admin", weight: 1),
            ],
            zones: defaultZones,
            colors: goCautionStop
        )
        let personal = Profile(
            name: "Personal",
            loes: [
                LOE(name: "Health", weight: 3),
                LOE(name: "Family", weight: 3),
                LOE(name: "Home", weight: 2),
                LOE(name: "Finances", weight: 1),
                LOE(name: "Friends", weight: 1),
            ],
            zones: defaultZones,
            colors: goCautionStop
        )
        return AppState(profiles: [work, personal], selectedProfileID: work.id)
    }
}
