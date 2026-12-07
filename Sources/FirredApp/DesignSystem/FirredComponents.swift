import SwiftUI
import FirredCore

// Shared building blocks for the native macOS look (see docs/DESIGN_SYSTEM.md).
// Prefer system controls and semantic colours; these only cover what SwiftUI does not ship.

// MARK: - Spacing

public enum FirredSpacing {
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 12
    public static let l: CGFloat = 16
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
    /// Horizontal padding of a screen's content inside the detail column.
    public static let page: CGFloat = 28
    /// Readable maximum width for screen content.
    public static let contentMaxWidth: CGFloat = 1040
}

// MARK: - Tone

/// Semantic status colour. Always pair with a word or symbol, never colour alone.
public enum StatusTone: Sendable {
    case positive, caution, negative, neutral, accent

    public var color: Color {
        switch self {
        case .positive: return .green
        case .caution: return .orange
        case .negative: return .red
        case .neutral: return .secondary
        case .accent: return .accentColor
        }
    }
}

// MARK: - Card

public struct FirredCardModifier: ViewModifier {
    var padding: CGFloat

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5)
            )
    }
}

public extension View {
    /// The single card style: grouped surface, 12pt continuous corners, hairline border. No shadows.
    func firredCard(padding: CGFloat = 20) -> some View {
        modifier(FirredCardModifier(padding: padding))
    }

    /// Standard scrolling screen layout inside the detail column.
    func firredPage() -> some View {
        self
            .padding(.horizontal, FirredSpacing.page)
            .padding(.vertical, FirredSpacing.l)
            .frame(maxWidth: FirredSpacing.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Status badge

public struct StatusBadge: View {
    let text: String
    let systemImage: String?
    let tone: StatusTone

    public init(_ text: String, systemImage: String? = nil, tone: StatusTone) {
        self.text = text
        self.systemImage = systemImage
        self.tone = tone
    }

    public var body: some View {
        Group {
            if let systemImage {
                Label(text, systemImage: systemImage)
            } else {
                Text(text)
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(tone.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .background(Capsule().fill(tone.color.opacity(0.14)))
        .fixedSize()
    }
}

// MARK: - Help

/// Small ⓘ button that explains a term in plain language.
public struct InfoButton: View {
    let text: String
    @State private var isShown = false

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Button {
            isShown.toggle()
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .help(text)
        .accessibilityLabel("More information")
        .accessibilityHint(text)
        .popover(isPresented: $isShown, arrowEdge: .bottom) {
            Text(text)
                .font(.callout)
                .frame(width: 260, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(12)
        }
    }
}

// MARK: - Stat tile

/// Card with one headline figure: label, value, optional progress, caption.
public struct StatTile: View {
    let title: String
    let value: String
    let caption: String?
    let help: String?
    let progress: Double?
    let progressTone: StatusTone

    public init(
        _ title: String,
        value: String,
        caption: String? = nil,
        help: String? = nil,
        progress: Double? = nil,
        progressTone: StatusTone = .accent
    ) {
        self.title = title
        self.value = value
        self.caption = caption
        self.help = help
        self.progress = progress
        self.progressTone = progressTone
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                if let help { InfoButton(help) }
            }
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
            if let progress {
                ProgressView(value: min(max(progress, 0), 1))
                    .tint(progressTone.color)
            }
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .firredCard()
    }
}

// MARK: - Section header

public struct SectionHeader<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let trailing: Trailing

    public init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if let subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer()
            trailing
        }
    }
}

// MARK: - Asset groups

public extension AssetGroup {
    var systemImage: String {
        switch self {
        case .cash: return "banknote"
        case .mutualFunds: return "chart.pie"
        case .stocksAndETFs: return "chart.line.uptrend.xyaxis"
        case .retirement: return "umbrella"
        case .fixedIncome: return "calendar"
        case .realEstate: return "house"
        case .goldAndOthers: return "seal"
        }
    }

    var tint: Color {
        switch self {
        case .cash: return .teal
        case .mutualFunds: return .blue
        case .stocksAndETFs: return .indigo
        case .retirement: return .orange
        case .fixedIncome: return .gray
        case .realEstate: return .green
        case .goldAndOthers: return .brown
        }
    }
}

/// Tinted rounded-square icon for an asset group.
public struct AssetGroupIcon: View {
    let group: AssetGroup
    let size: CGFloat

    public init(_ group: AssetGroup, size: CGFloat = 32) {
        self.group = group
        self.size = size
    }

    public var body: some View {
        Image(systemName: group.systemImage)
            .font(.system(size: size * 0.5, weight: .medium))
            .foregroundStyle(group.tint)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(group.tint.opacity(0.15))
            )
            .accessibilityHidden(true)
    }
}

/// Availability chip for an account ("Ready now", "1–3 days", "Locked").
public struct AvailabilityChip: View {
    let tier: LiquidityTier

    public init(_ tier: LiquidityTier) {
        self.tier = tier
    }

    private var tone: StatusTone {
        switch tier {
        case .instant: return .positive
        case .standardT3: return .accent
        case .penaltyOrConditional: return .caution
        case .locked: return .neutral
        }
    }

    public var body: some View {
        StatusBadge(tier.availabilityLabel, tone: tone)
            .help(tier.label)
    }
}
