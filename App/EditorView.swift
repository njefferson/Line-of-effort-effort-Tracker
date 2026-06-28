import SwiftUI

/// Editing surface for the selected profile (spec §6): LOEs, zones, colors, profiles.
struct EditorView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    private var profile: Profile { store.state.selectedProfile }

    @State private var newLOEName = ""

    var body: some View {
        NavigationStack {
            Form {
                loeSection
                zoneSection
                colorSection
                profileSection
            }
            .navigationTitle("Edit \(profile.name)")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: LOEs (Spec R17)

    private var loeSection: some View {
        Section("Lines of Effort") {
            ForEach(profile.loes) { loe in
                LOERow(loe: loe)
            }
            .onDelete { idx in
                idx.map { profile.loes[$0].id }.forEach(store.removeLOE)
            }
            .onMove { store.moveLOE(from: $0, to: $1) }

            HStack {
                TextField("New LOE", text: $newLOEName)
                Button("Add") {
                    let n = newLOEName.trimmingCharacters(in: .whitespaces)
                    guard !n.isEmpty else { return }
                    store.addLOE(name: n)
                    newLOEName = ""
                }
                .disabled(newLOEName.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            if profile.loes.count > 7 {
                Text("Tip: 3–7 LOEs keeps contrast readable (R15).")
                    .font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Zones (Spec R18, R9)

    private var zoneSection: some View {
        Section {
            ZoneStepper(title: "Operating", value: profile.zones.operating) { update(operating: $0) }
            ZoneStepper(title: "Warning", value: profile.zones.warning) { update(warning: $0) }
            ZoneStepper(title: "Crisis", value: profile.zones.crisis, minimum: 1) { update(crisis: $0) }
            HStack {
                Text("Total segments"); Spacer()
                Text("\(profile.zones.total)").foregroundStyle(.secondary)
            }
            if let advice = profile.warningBandAdvice {
                Label(advice, systemImage: "exclamationmark.triangle")
                    .font(.caption2).foregroundStyle(.orange)
            }
        } header: {
            Text("Zones")
        } footer: {
            Text("Bands fill bottom-to-top: operating, warning, crisis.")
        }
    }

    private func update(operating: Int? = nil, warning: Int? = nil, crisis: Int? = nil) {
        let z = profile.zones
        store.setZones(ZoneConfig(
            operating: operating ?? z.operating,
            warning: warning ?? z.warning,
            crisis: crisis ?? z.crisis
        ))
    }

    // MARK: Colors (Spec R19, R12, R13)

    private var colorSection: some View {
        Section("Colors") {
            ForEach(Presets.all) { named in
                Button(named.name) { store.setColors(named.scheme) }
            }
            ColorRow(title: "Operating", hex: profile.colors.operating) { set(\.operating, $0) }
            ColorRow(title: "Warning", hex: profile.colors.warning) { set(\.warning, $0) }
            ColorRow(title: "Crisis", hex: profile.colors.crisis) { set(\.crisis, $0) }
            ColorRow(title: "Background", hex: profile.colors.background) { set(\.background, $0) }
            ColorRow(title: "Dimmed", hex: profile.colors.dimmed) { set(\.dimmed, $0) }
        }
    }

    private func set(_ keyPath: WritableKeyPath<Palette, HexColor>, _ color: Color) {
        var c = profile.colors
        c[keyPath: keyPath] = HexColor(color)
        store.setColors(c)
    }

    // MARK: Profiles (Spec R16, R20)

    @State private var newProfileName = ""

    private var profileSection: some View {
        Section("Profiles") {
            ForEach(store.state.profiles) { p in
                HStack {
                    Text(p.name)
                    Spacer()
                    if p.id == store.state.selectedProfileID {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { store.selectProfile(id: p.id) }
            }
            .onDelete { idx in
                idx.map { store.state.profiles[$0].id }.forEach(store.removeProfile)
            }
            HStack {
                TextField("New profile", text: $newProfileName)
                Button("Add") {
                    let n = newProfileName.trimmingCharacters(in: .whitespaces)
                    guard !n.isEmpty else { return }
                    store.addProfile(name: n)
                    newProfileName = ""
                }
                .disabled(newProfileName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}

// MARK: - Rows

private struct LOERow: View {
    @EnvironmentObject var store: Store
    let loe: LOE

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                TextField("Name", text: Binding(
                    get: { loe.name },
                    set: { store.renameLOE(id: loe.id, to: $0) }
                ))
                Spacer()
                Button {
                    store.toggleHold(loeID: loe.id)
                } label: {
                    Image(systemName: loe.held ? "pause.circle.fill" : "play.circle")
                }
                .buttonStyle(.borderless)
            }
            Stepper(value: Binding(
                get: { loe.weight },
                set: { store.setWeight(id: loe.id, to: $0) }
            ), in: 1...5) {
                Text("Weight \(loe.weight)").font(.caption)
            }
            Text("Counter \(loe.counter)\(loe.held ? " · held" : "")")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }
}

private struct ZoneStepper: View {
    let title: String
    let value: Int
    var minimum: Int = 0
    let onChange: (Int) -> Void

    var body: some View {
        Stepper(value: Binding(get: { value }, set: onChange), in: minimum...60) {
            HStack { Text(title); Spacer(); Text("\(value)").foregroundStyle(.secondary) }
        }
    }
}

private struct ColorRow: View {
    let title: String
    let hex: HexColor
    let onChange: (Color) -> Void

    var body: some View {
        ColorPicker(title, selection: Binding(get: { hex.color }, set: onChange), supportsOpacity: false)
    }
}
