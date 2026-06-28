import SwiftUI

/// The primary app surface (spec R21): view every gauge for the selected profile,
/// address / hold, switch profiles, and reach the editors.
struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var showingEditor = false

    private var profile: Profile { store.state.selectedProfile }

    var body: some View {
        NavigationStack {
            ZStack {
                profile.colors.background.color.ignoresSafeArea()
                VStack(spacing: 20) {
                    mostDueCallout
                    gauges
                    Spacer()
                    controls
                }
                .padding()
            }
            .navigationTitle(profile.name)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { profileMenu }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingEditor = true } label: { Image(systemName: "slider.horizontal.3") }
                }
            }
            .sheet(isPresented: $showingEditor) {
                EditorView().environmentObject(store)
            }
        }
        .tint(profile.colors.warning.color)
    }

    // MARK: Most-due callout (Spec R6, R11, A5)

    @ViewBuilder
    private var mostDueCallout: some View {
        if let due = profile.mostDueLOE {
            VStack(spacing: 4) {
                Text("MOST DUE").font(.caption2).foregroundStyle(.secondary)
                Text(due.name).font(.title2.bold())
                Button {
                    store.address(loeID: due.id)
                } label: {
                    Label("Address \(due.name)", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        } else {
            VStack(spacing: 4) {
                Image(systemName: "checkmark.seal.fill").font(.largeTitle)
                Text("All clear").font(.title2.bold())
            }
            .foregroundStyle(profile.colors.operating.color)
            .padding()
        }
    }

    // MARK: Gauges row (Spec R7, R8, R11)

    private var gauges: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .bottom, spacing: 18) {
                ForEach(Array(profile.loes.enumerated()), id: \.element.id) { index, loe in
                    VStack(spacing: 8) {
                        GaugeView(
                            loe: loe,
                            zones: profile.zones,
                            colors: profile.colors,
                            isMostDue: index == profile.mostDueIndex
                        )
                        .frame(height: 220)

                        addressButton(for: loe)
                        holdButton(for: loe)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private func addressButton(for loe: LOE) -> some View {
        Button {
            store.address(loeID: loe.id)
        } label: {
            Text(loe.held ? "On hold" : "Address")
                .font(.caption2)
                .frame(maxWidth: 56)
        }
        .buttonStyle(.bordered)
        .disabled(loe.held)   // held LOEs are not addressable (R4, A3)
    }

    private func holdButton(for loe: LOE) -> some View {
        Button {
            store.toggleHold(loeID: loe.id)
        } label: {
            Image(systemName: loe.held ? "play.fill" : "pause.fill")
                .font(.caption2)
        }
        .buttonStyle(.borderless)
    }

    // MARK: Footer

    private var controls: some View {
        if let advice = profile.warningBandAdvice {
            return AnyView(
                Label(advice, systemImage: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            )
        }
        return AnyView(EmptyView())
    }

    // MARK: Profile switcher (Spec R16, A9)

    private var profileMenu: some View {
        Menu {
            Picker("Profile", selection: Binding(
                get: { store.state.selectedProfileID },
                set: { store.selectProfile(id: $0) }
            )) {
                ForEach(store.state.profiles) { p in
                    Text(p.name).tag(p.id)
                }
            }
        } label: {
            Label(profile.name, systemImage: "person.crop.circle")
        }
    }
}
