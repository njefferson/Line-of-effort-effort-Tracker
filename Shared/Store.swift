import Foundation
import Combine

/// The single source of truth shared by the app and the widget (spec R24, R25).
///
/// State is persisted as JSON in the App Group's shared `UserDefaults`, so a value
/// addressed from the app, the widget, or an App Intent is written to the same place
/// and read back by every surface. There is no time-based mutation anywhere (R2).
final class Store: ObservableObject {
    static let shared = Store()

    @Published private(set) var state: AppState

    private let defaults: UserDefaults

    private init() {
        self.defaults = UserDefaults(suiteName: Config.appGroup) ?? .standard
        self.state = Store.load(from: defaults) ?? Presets.seedState()
        // Persist the seed so the widget sees identical state on first run.
        save()
    }

    // MARK: Loading / saving

    private static func load(from defaults: UserDefaults) -> AppState? {
        guard let data = defaults.data(forKey: Config.stateKey) else { return nil }
        return try? JSONDecoder().decode(AppState.self, from: data)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Config.stateKey)
        }
    }

    /// Re-read from shared storage. Call when the app returns to the foreground so it
    /// picks up changes the widget made while the app was backgrounded (R25).
    func reload() {
        if let fresh = Store.load(from: defaults), fresh != state {
            state = fresh
        }
    }

    /// Apply a mutation to the selected profile and persist atomically.
    private func mutateSelected(_ body: (inout Profile) -> Void) {
        var s = state
        var p = s.selectedProfile
        body(&p)
        s.selectedProfile = p
        state = s
        save()
    }

    // MARK: - Mechanic (selected profile)

    func address(loeID: UUID) { mutateSelected { $0.address(loeID: loeID) } }
    func toggleHold(loeID: UUID) { mutateSelected { $0.toggleHold(loeID: loeID) } }

    // MARK: - Editing: LOEs (Spec R17)

    func addLOE(name: String, weight: Int = 1) {
        mutateSelected { $0.loes.append(LOE(name: name, weight: weight)) }
    }

    func renameLOE(id: UUID, to name: String) {
        mutateSelected { p in
            if let i = p.loes.firstIndex(where: { $0.id == id }) { p.loes[i].name = name }
        }
    }

    func setWeight(id: UUID, to weight: Int) {
        mutateSelected { p in
            if let i = p.loes.firstIndex(where: { $0.id == id }) { p.loes[i].weight = max(1, weight) }
        }
    }

    func removeLOE(id: UUID) {
        mutateSelected { p in p.loes.removeAll { $0.id == id } }
    }

    func moveLOE(from source: IndexSet, to destination: Int) {
        mutateSelected { $0.loes.move(fromOffsets: source, toOffset: destination) }
    }

    // MARK: - Editing: zones & colors (Spec R18, R19)

    func setZones(_ zones: ZoneConfig) {
        mutateSelected { p in
            p.zones = zones
            // Keep counters valid against the (possibly smaller) new total. (R3)
            for i in p.loes.indices { p.loes[i].counter = min(p.loes[i].counter, zones.total) }
        }
    }

    func setColors(_ colors: Palette) { mutateSelected { $0.colors = colors } }

    // MARK: - Editing: profiles (Spec R16, R20)

    func selectProfile(id: UUID) {
        guard state.profiles.contains(where: { $0.id == id }) else { return }
        state.selectedProfileID = id
        save()
    }

    func addProfile(name: String) {
        let p = Profile(name: name, loes: [], zones: Presets.defaultZones, colors: Presets.goCautionStop)
        state.profiles.append(p)
        state.selectedProfileID = p.id
        save()
    }

    func renameProfile(id: UUID, to name: String) {
        if let i = state.profiles.firstIndex(where: { $0.id == id }) {
            state.profiles[i].name = name
            save()
        }
    }

    func removeProfile(id: UUID) {
        guard state.profiles.count > 1 else { return }   // always keep at least one
        state.profiles.removeAll { $0.id == id }
        if state.selectedProfileID == id {
            state.selectedProfileID = state.profiles[0].id
        }
        save()
    }

    // MARK: - Automation by name (Spec R27, A11)

    /// Address an LOE by name. When `profileName` is nil, the selected profile is used.
    /// Matching is case-insensitive. Returns true if a matching LOE was addressed.
    @discardableResult
    func address(named loeName: String, inProfileNamed profileName: String? = nil) -> Bool {
        mutateByName(loeName, profileName) { profile, loeID in profile.address(loeID: loeID) }
    }

    /// Set the held flag for an LOE by name. Returns true on success.
    @discardableResult
    func setHold(_ held: Bool, named loeName: String, inProfileNamed profileName: String? = nil) -> Bool {
        mutateByName(loeName, profileName) { profile, loeID in
            if let i = profile.loes.firstIndex(where: { $0.id == loeID }) {
                profile.loes[i].held = held
                return true
            }
            return false
        }
    }

    private func mutateByName(
        _ loeName: String,
        _ profileName: String?,
        _ body: (inout Profile, UUID) -> Bool
    ) -> Bool {
        var s = state
        let pIndex: Int?
        if let profileName {
            pIndex = s.profiles.firstIndex { $0.name.caseInsensitiveCompare(profileName) == .orderedSame }
        } else {
            pIndex = s.profiles.firstIndex { $0.id == s.selectedProfileID }
        }
        guard let pi = pIndex else { return false }
        guard let loe = s.profiles[pi].loes.first(where: {
            $0.name.caseInsensitiveCompare(loeName) == .orderedSame
        }) else { return false }

        var profile = s.profiles[pi]
        let ok = body(&profile, loe.id)
        guard ok else { return false }
        s.profiles[pi] = profile
        state = s
        save()
        return true
    }
}
