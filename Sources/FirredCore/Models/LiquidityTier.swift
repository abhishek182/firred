import Foundation

/// Realizable liquidity classification for early retirement asset buffers.
public enum LiquidityTier: Int, Codable, Sendable, Comparable, CaseIterable, Identifiable {
    /// Immediate cash / instant access (Checking, High-Yield Savings, Liquid Funds).
    case instant = 0
    /// Standard settlement within 1-3 business days (Taxable Brokerage, Open-ended Direct MFs).
    case standardT3 = 1
    /// Accessible with penalty or conditional approval (Fixed Deposit breakage, Pre-59½ 401k/IRA).
    case penaltyOrConditional = 2
    /// Strictly locked until a specific age or maturity date (PPF, NPS Tier 1, Real Estate equity).
    case locked = 3

    public var id: Int { rawValue }

    public static func < (lhs: LiquidityTier, rhs: LiquidityTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var label: String {
        switch self {
        case .instant: return "Instant Cash (T+0)"
        case .standardT3: return "Liquid (T+1 to T+3)"
        case .penaltyOrConditional: return "Penalty / Conditional Access"
        case .locked: return "Strictly Locked (Maturity/Age)"
        }
    }

    /// Whether this tier can be liquidated within normal operational horizon for FIRE spending without penalties.
    public var isImmediatelyRealizable: Bool {
        self == .instant || self == .standardT3
    }
}
