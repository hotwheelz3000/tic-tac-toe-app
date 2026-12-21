import SwiftUI
import UIKit

struct Swatch: Identifiable {
    let name: String
    let hex: UInt32
    var id: UInt32 { hex }
}

enum Palette {
    static let green: UInt32 = 0x52782E
    static let red: UInt32 = 0xE5342B

    static let swatches = [
        Swatch(name: "Black", hex: 0x111111),
        Swatch(name: "Red", hex: red),
        Swatch(name: "Orange", hex: 0xF5821F),
        Swatch(name: "Yellow", hex: 0xF2C200),
        Swatch(name: "Green", hex: green),
        Swatch(name: "Blue", hex: 0x1F6FEB),
        Swatch(name: "Purple", hex: 0x7A3FD1),
        Swatch(name: "Pink", hex: 0xF0479B),
    ]
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    var hex: UInt32 {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ value: CGFloat) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return byte(r) << 16 | byte(g) << 8 | byte(b)
    }
}
