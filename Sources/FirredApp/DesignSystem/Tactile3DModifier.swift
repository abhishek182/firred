import SwiftUI

// MARK: - Dynamic Theme Tokens
public struct TactileTheme: Sendable {
    public let colorScheme: ColorScheme

    public init(colorScheme: ColorScheme) {
        self.colorScheme = colorScheme
    }

    /// Dark: #0F1015 (deep obsidian), Light: #E8ECF1 (warm titanium slate)
    public var windowBackground: Color {
        colorScheme == .dark ? Color(hex: "0f1015") : Color(hex: "e8ecf1")
    }

    public var cardBackground: LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [Color(hex: "232632"), Color(hex: "1b1d26"), Color(hex: "13141a")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color.white, Color(hex: "f4f7fa")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    public var insetBackground: LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [Color(hex: "090a0d"), Color(hex: "12141a")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color(hex: "dbe1ea"), Color(hex: "edf1f6")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    /// Dark: pure white (#FFFFFF / #f8fafc), Light: dark slate (#0F172A)
    public var textPrimary: Color {
        colorScheme == .dark ? Color(hex: "ffffff") : Color(hex: "0f172a")
    }

    /// Dark: slate muted (#94A3B8), Light: dark slate muted (#475569)
    public var textSecondary: Color {
        colorScheme == .dark ? Color(hex: "94a3b8") : Color(hex: "475569")
    }

    public var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.12) : Color(hex: "cbd5e1")
    }

    public var selectionBackground: Color {
        colorScheme == .dark ? Color(hex: "272a36") : Color.white
    }
}

// MARK: - Modifiers
public struct Tactile3DCardModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    public init() {}

    public func body(content: Content) -> some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        content
            .background(theme.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(theme.cardBorder, lineWidth: 1)
            )
            .shadow(
                color: colorScheme == .dark ? Color.black.opacity(0.85) : Color(hex: "94a3b8").opacity(0.4),
                radius: colorScheme == .dark ? 12 : 8,
                x: colorScheme == .dark ? 8 : 5,
                y: colorScheme == .dark ? 8 : 5
            )
            .shadow(
                color: colorScheme == .dark ? Color.white.opacity(0.06) : Color.white,
                radius: 6, x: -4, y: -4
            )
    }
}

public struct InsetPanelModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    public init() {}

    public func body(content: Content) -> some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        content
            .background(theme.insetBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(colorScheme == .dark ? Color.black.opacity(0.7) : Color(hex: "cbd5e1").opacity(0.8), lineWidth: 1)
            )
    }
}

public struct Tactile3DSelectionModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    public init() {}

    public func body(content: Content) -> some View {
        content
            .background(
                Group {
                    if colorScheme == .dark {
                        LinearGradient(
                            colors: [Color(hex: "313546"), Color(hex: "242734"), Color(hex: "1a1c25")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    } else {
                        LinearGradient(
                            colors: [Color.white, Color(hex: "f8fafc"), Color(hex: "f1f5f9")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                }
            )
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        colorScheme == .dark 
                            ? Color.white.opacity(0.25) 
                            : Color(hex: "cbd5e1"), 
                        lineWidth: 1
                    )
            )
            .shadow(
                color: colorScheme == .dark ? Color.black.opacity(0.85) : Color.black.opacity(0.12),
                radius: colorScheme == .dark ? 6 : 4,
                x: colorScheme == .dark ? 4 : 2,
                y: colorScheme == .dark ? 6 : 3
            )
    }
}

public extension View {
    func tactile3DCard(interactive: Bool = false) -> some View {
        self.modifier(Tactile3DCardModifier())
    }

    func insetPanel() -> some View {
        self.modifier(InsetPanelModifier())
    }

    func tactile3DSelection() -> some View {
        self.modifier(Tactile3DSelectionModifier())
    }
}

public extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    static let emerald = Color(hex: "10b981")
    static let amber = Color(hex: "f59e0b")
}
