import Foundation

/// The inverse-DA6 mechanic, expressed as pure mutations on a `Profile`.
///
/// Keeping the math here (not in the UI or the store) makes it the single,
/// directly-testable definition of the rules in spec §3 and the acceptance
/// scenarios in §13.
extension Profile {

    /// Spec R1 + R3 + R4. Addressing an LOE:
    ///   - sets its own counter to 0, and
    ///   - increases every *other* non-held LOE's counter by that other LOE's own weight,
    ///   - clamping every counter at the bar total (increments saturate).
    /// A held LOE cannot be addressed (R4); the call is a no-op.
    @discardableResult
    mutating func address(loeID: UUID) -> Bool {
        guard let target = loes.firstIndex(where: { $0.id == loeID }) else { return false }
        guard !loes[target].held else { return false }      // R4: held is not addressable

        let cap = zones.total
        for i in loes.indices where i != target {
            guard !loes[i].held else { continue }            // R4: held excluded from increments
            loes[i].counter = min(loes[i].counter + loes[i].weight, cap)   // R1 + R3 clamp
        }
        loes[target].counter = 0                             // R1: addressing resets
        return true
    }

    /// Spec R5. Index of the "most due" LOE: the non-held LOE with the highest
    /// counter greater than zero. Ties resolve by list order (earliest wins).
    /// Returns nil when every LOE is zero or held ("all clear").
    var mostDueIndex: Int? {
        var best: Int?
        for i in loes.indices {
            guard !loes[i].held, loes[i].counter > 0 else { continue }
            if let b = best {
                if loes[i].counter > loes[b].counter { best = i }  // strict > keeps earliest on ties
            } else {
                best = i
            }
        }
        return best
    }

    var mostDueLOE: LOE? {
        guard let i = mostDueIndex else { return nil }
        return loes[i]
    }

    /// True when there is nothing due: all counters zero, or all LOEs held. (Spec R5, A5)
    var isAllClear: Bool { mostDueIndex == nil }

    /// Toggle the held flag, freezing the counter in place. (Spec R4)
    mutating func toggleHold(loeID: UUID) {
        guard let i = loes.firstIndex(where: { $0.id == loeID }) else { return }
        loes[i].held.toggle()
    }
}

// MARK: - Zone guidance (Spec R9)

extension Profile {
    /// The largest weight among this profile's LOEs (used for warning-band guidance).
    var maxWeight: Int { loes.map(\.weight).max() ?? 1 }

    /// R9: the warning band SHOULD be at least the largest weight, ideally twice it.
    /// Returns advisory text when the configuration leaves no usable warning runway,
    /// so a column could jump operating → crisis in a single address.
    var warningBandAdvice: String? {
        let mw = maxWeight
        if zones.warning < mw {
            return "Warning band (\(zones.warning)) is narrower than the largest weight (\(mw)). "
                 + "A single address can jump an LOE from operating into crisis."
        }
        if zones.warning < mw * 2 {
            return "Warning band (\(zones.warning)) works, but ≥ \(mw * 2) (twice the largest "
                 + "weight) gives more runway before crisis."
        }
        return nil
    }
}
