import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline (Spec R23: no time-based refresh)

struct GaugeEntry: TimelineEntry {
    let date: Date
    let profile: Profile
}

struct GaugeProvider: TimelineProvider {
    func placeholder(in context: Context) -> GaugeEntry {
        GaugeEntry(date: Date(), profile: Store.shared.state.selectedProfile)
    }

    func getSnapshot(in context: Context, completion: @escaping (GaugeEntry) -> Void) {
        completion(GaugeEntry(date: Date(), profile: Store.shared.state.selectedProfile))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GaugeEntry>) -> Void) {
        let entry = GaugeEntry(date: Date(), profile: Store.shared.state.selectedProfile)
        // .never: the widget only changes in response to user actions, never on a timer.
        completion(Timeline(entries: [entry], policy: .never))
    }
}

// MARK: - Widget view

struct PriorityGaugeWidgetView: View {
    var entry: GaugeEntry
    @Environment(\.widgetFamily) private var family

    private var profile: Profile { entry.profile }

    private var visibleCount: Int {
        switch family {
        case .systemSmall: return 3
        case .systemMedium: return 5
        default: return 7
        }
    }

    var body: some View {
        let loes = Array(profile.loes.prefix(visibleCount))
        VStack(spacing: 4) {
            if let due = profile.mostDueLOE {
                Text("Most due: \(due.name)")
                    .font(.caption2).lineLimit(1)
                    .foregroundStyle(.secondary)
            } else {
                Text("All clear")
                    .font(.caption2)
                    .foregroundStyle(profile.colors.operating.color)
            }
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(loes.enumerated()), id: \.element.id) { index, loe in
                    // Tapping the bar addresses the LOE directly on the widget (R22).
                    Button(intent: AddressLOEIntent(loeID: loe.id)) {
                        GaugeView(
                            loe: loe,
                            zones: profile.zones,
                            colors: profile.colors,
                            isMostDue: index == profile.mostDueIndex,
                            compact: true
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(loe.held)
                }
            }
        }
        .containerBackground(profile.colors.background.color, for: .widget)
    }
}

// MARK: - Widget declaration

struct PriorityGaugeWidget: Widget {
    let kind = "PriorityGaugeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GaugeProvider()) { entry in
            PriorityGaugeWidgetView(entry: entry)
        }
        .configurationDisplayName("Priority Gauge")
        .description("Glance at which Line of Effort is most due, and address it with a tap.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct PriorityGaugeWidgetBundle: WidgetBundle {
    var body: some Widget {
        PriorityGaugeWidget()
    }
}
