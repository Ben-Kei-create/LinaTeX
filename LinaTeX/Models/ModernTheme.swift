import SwiftUI
import UIKit

// MARK: - LinaTeX Design System

/// Neutral adaptive surfaces and a single terminal-inspired green.
/// Use onAccent with a filled primary/status surface; code blocks stay ink
/// colored in both appearances so syntax highlighting remains legible.
struct ModernTheme {
    private static func adaptive(_ light: UInt32, _ dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255,
                alpha: alpha
            )
        })
    }

    static let bgPrimary = adaptive(0xF3F5F3, 0x101613)
    static let bgCard = adaptive(0xFFFFFF, 0x18201C)
    static let bgSubtle = adaptive(0xE8EDE9, 0x242E28)
    static let bgElevated = adaptive(0xFFFFFF, 0x202A24)

    static let textPrimary = adaptive(0x14231B, 0xECF5EF)
    static let textSecondary = adaptive(0x465B4D, 0xB2C1B7)
    static let textTertiary = adaptive(0x56695D, 0xA0B4A5)
    static let textMuted = adaptive(0x65796B, 0x8EA296)
    static let primary = adaptive(0x146446, 0x77E5AA)
    static let primaryLight = primary
    static let primarySoft = adaptive(0xDFEEE5, 0x1C3729)
    static let secondary = primary
    static let secondaryLight = primary
    static let secondarySoft = primarySoft
    static let accent = primary
    static let accentSoft = primarySoft
    static let onAccent = adaptive(0xFFFFFF, 0x14251B)

    static let success = primary
    static let successSoft = primarySoft
    static let warning = adaptive(0x855200, 0xFFCA72)
    static let warningSoft = adaptive(0xF5E9D0, 0x3F3020)
    static let danger = adaptive(0xAF303A, 0xFF9099)
    static let dangerSoft = adaptive(0xF9E4E6, 0x43272C)

    static let border = adaptive(0xD1DBD3, 0x34433A)
    static let borderLight = adaptive(0xE4EAE5, 0x2A3630)
    static let borderStrong = adaptive(0xA6B8AB, 0x56685A)
    static let shadowColor = adaptive(0x14231B, 0x000000, alpha: 0.05)
    static let shadowColorMedium = adaptive(0x14231B, 0x000000, alpha: 0.12)

    // Existing gradient interfaces remain available throughout the app, but
    // backgrounds no longer carry multicolored washes behind content.
    static let backgroundGradient = LinearGradient(
        colors: [bgPrimary, bgPrimary], startPoint: .top, endPoint: .bottom
    )
    static let primaryGradient = LinearGradient(
        colors: [Color(hex: 0x163B2D), Color(hex: 0x11271F)], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let secondaryGradient = primaryGradient
    static let heroGradient = primaryGradient
    static let cardGradient = LinearGradient(
        colors: [bgCard, bgCard], startPoint: .top, endPoint: .bottom
    )
    static let accentGradient = LinearGradient(
        colors: [.clear, .clear], startPoint: .top, endPoint: .bottom
    )

    static let codeBg = Color(hex: 0x11211A)
    static let codeBgSoft = bgSubtle
    static let codeText = Color(hex: 0x84F0B5)
    static let terminalInk = Color(hex: 0x11211A)
    static let terminalMint = Color(hex: 0x84F0B5)
    static let terminalSecondary = Color(hex: 0xC0D3C6)
}

// MARK: - Level Colors

extension CourseLevel {
    var modernColor: Color { ModernTheme.primary }
    var modernSoft: Color { ModernTheme.primarySoft }
    var modernGradient: LinearGradient { ModernTheme.primaryGradient }

    /// Levels are differentiated by words and icons, not color alone.
    var modernSymbol: String {
        switch self {
        case .basics: return "terminal"
        case .standard: return "folder"
        case .advanced: return "slider.horizontal.3"
        case .expert: return "cpu"
        }
    }

    var modernEmoji: String {
        switch self {
        case .basics: return "🌱"
        case .standard: return "🚀"
        case .advanced: return "⚡"
        case .expert: return "🔮"
        }
    }
}

// MARK: - Typography
// Semantic font styles respect Dynamic Type rather than using fixed sizes.
struct ModernFont {
    static let displayLarge: Font = .largeTitle.weight(.bold)
    static let displayMedium: Font = .title.weight(.bold)
    static let displaySmall: Font = .title2.weight(.bold)

    static let headlineLarge: Font = .title3.weight(.semibold)
    static let headlineMedium: Font = .headline
    static let headlineSmall: Font = .headline

    static let bodyLarge: Font = .body
    static let bodyMedium: Font = .body
    static let bodySmall: Font = .subheadline
    static let bodyEmphasized: Font = .body.weight(.semibold)
    static let bodyEmphasizedSmall: Font = .subheadline.weight(.semibold)
    static let labelLarge: Font = .subheadline.weight(.semibold)
    static let labelMedium: Font = .footnote.weight(.semibold)
    static let labelSmall: Font = .caption.weight(.medium)
    static let caption: Font = .caption
    static let captionSmall: Font = .caption
    static let codeLarge: Font = .system(.body, design: .monospaced)
    static let codeMedium: Font = .system(.subheadline, design: .monospaced)
    static let codeSmall: Font = .system(.caption, design: .monospaced)
}

// MARK: - View Modifiers

struct ModernCard: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(ModernTheme.bgCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(ModernTheme.border, lineWidth: 1)
            )
            .shadow(color: ModernTheme.shadowColor, radius: 3, x: 0, y: 1)
    }
}

struct ModernCardElevated: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(ModernTheme.bgCard)
            )
            .shadow(color: ModernTheme.shadowColorMedium, radius: 8, x: 0, y: 3)
    }
}

struct ModernPill: ViewModifier {
    var color: Color = ModernTheme.primary

    func body(content: Content) -> some View {
        content
            .font(ModernFont.labelSmall)
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(color.opacity(0.12))
            )
    }
}

extension View {
    func modernCard(padding: CGFloat = 16, cornerRadius: CGFloat = 16) -> some View {
        modifier(ModernCard(padding: padding, cornerRadius: cornerRadius))
    }

    func modernCardElevated(padding: CGFloat = 16, cornerRadius: CGFloat = 16) -> some View {
        modifier(ModernCardElevated(padding: padding, cornerRadius: cornerRadius))
    }

    func modernPill(color: Color = ModernTheme.primary) -> some View {
        modifier(ModernPill(color: color))
    }
}
