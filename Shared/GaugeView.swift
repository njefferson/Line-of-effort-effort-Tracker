import SwiftUI

/// A single LOE rendered as a vertical bar of discrete segments, filling from the
/// bottom. The number of lit segments equals the counter exactly, so two bars can be
/// compared by counting (spec R7, A7). Zone is conveyed by segment *position* (R8, R14);
/// color is cosmetic. Boundaries are kept crisp — no blur, no opacity effects (§10).
struct GaugeView: View {
    let loe: LOE
    let zones: ZoneConfig
    let colors: Palette
    let isMostDue: Bool
    /// Compact mode trims labels/markers for the widget.
    var compact: Bool = false

    private var total: Int { zones.total }

    var body: some View {
        VStack(spacing: compact ? 3 : 5) {
            if !compact {
                mostDueMarker
            }
            segments
            label
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    // Marker that distinguishes the most-due LOE at a glance (spec R11).
    private var mostDueMarker: some View {
        Image(systemName: "arrowtriangle.down.fill")
            .font(.caption2)
            .foregroundStyle(isMostDue ? colors.crisis.color : .clear)
            .accessibilityHidden(true)
    }

    private var segments: some View {
        GeometryReader { geo in
            let gap: CGFloat = 1.5
            let h = (geo.size.height - gap * CGFloat(total - 1)) / CGFloat(max(total, 1))
            VStack(spacing: gap) {
                // Render top (highest) to bottom so fill-from-bottom reads naturally.
                ForEach(Array(stride(from: total, through: 1, by: -1)), id: \.self) { seg in
                    let lit = seg <= min(loe.counter, total)
                    let band = zones.band(forSegment: seg)
                    Rectangle()
                        .fill(lit ? colors.color(for: band).color : colors.dimmed.color)
                        .frame(height: max(h, 1))
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if loe.held { heldBadge }
        }
        .frame(width: compact ? 22 : 34)
        // Crisp corners; no shadow/blur that would soften segment boundaries.
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay {
            if isMostDue {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(colors.crisis.color, lineWidth: 2)
            }
        }
    }

    private var heldBadge: some View {
        Image(systemName: "pause.fill")
            .font(.system(size: compact ? 7 : 9, weight: .bold))
            .padding(2)
            .foregroundStyle(colors.background.color)
            .background(Circle().fill(.secondary))
            .padding(2)
            .accessibilityHidden(true)
    }

    private var label: some View {
        VStack(spacing: 0) {
            // Exact numeric readout — value available without relying on color (R14).
            Text("\(min(loe.counter, total))")
                .font(.system(.caption, design: .rounded).monospacedDigit())
            if !compact {
                Text(loe.name)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: 52)
            }
        }
        .foregroundStyle(.primary)
    }

    private var accessibilityText: String {
        let v = min(loe.counter, total)
        let bandName = zones.band(forCounter: v)?.label ?? "clear"
        var s = "\(loe.name): \(v) of \(total), \(bandName) zone"
        if loe.held { s += ", on hold" }
        if isMostDue { s += ", most due" }
        return s
    }
}
