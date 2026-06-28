import SwiftUI

/// A `Codable` color stored as a hex string so color schemes persist in JSON and are
/// human-editable. Supports `#RGB`, `#RRGGBB`, and `#RRGGBBAA`.
struct HexColor: Codable, Equatable, Hashable {
    var hex: String

    init(_ hex: String) {
        self.hex = HexColor.normalize(hex)
    }

    /// Build from a SwiftUI `Color` by resolving its RGBA components.
    init(_ color: Color) {
        #if canImport(UIKit)
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ v: CGFloat) -> String { String(format: "%02X", Int((v * 255).rounded())) }
        self.hex = "#\(c(r))\(c(g))\(c(b))" + (a < 1 ? c(a) : "")
        #else
        self.hex = "#000000"
        #endif
    }

    var color: Color {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let scanner = Scanner(string: s)
        var value: UInt64 = 0
        scanner.scanHexInt64(&value)
        let r, g, b, a: Double
        switch s.count {
        case 3: // RGB
            r = Double((value >> 8) & 0xF) / 15
            g = Double((value >> 4) & 0xF) / 15
            b = Double(value & 0xF) / 15
            a = 1
        case 8: // RRGGBBAA
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default: // RRGGBB
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        return Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    private static func normalize(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return t.hasPrefix("#") ? t : "#\(t)"
    }
}
