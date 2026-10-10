# Firred: Personal FIRE Financial Intelligence & Decumulation Tracker
## macOS Native Financial Health & Safe Withdrawal Monitoring System

---

## 1. Executive Summary & Product Vision

### 1.1 Product Vision
**Firred** is a high-precision, privacy-first, local-native macOS application tailored exclusively for early retirees who have achieved Financial Independence, Retire Early (FIRE). Unlike traditional personal finance applications built for the *accumulation* phase (saving salary, tracking debt, micro-budgeting), Firred is purpose-built for the *decumulation* and *capital preservation* phase across ultra-long retirement horizons (40–60+ years).

### 1.2 The Core Problem
Conventional retirement planning assumes a 30-year horizon starting at age 65, relying on the classic 4% Trinity Study rule of thumb. When retiring early at age **37**:
1. **Ultra-Long Time Horizon (50–60+ years)**: A fixed 4% withdrawal rate carries a significant probability of portfolio depletion over 50+ years due to multiple economic cycles, recessions, and inflation spikes.
2. **Sequence of Returns Risk (SRR)**: The first 5 to 10 years of retirement (ages 37–47) determine long-term portfolio survival. A major market downturn early in retirement with inflexible withdrawals can permanently impair capital.
3. **Withdrawal Ambiguity**: Early retirees constantly face two anxiety-inducing questions:
   - *"Am I spending too much right now?"*
   - *"Which bucket/account should I withdraw from this month to minimize tax drag and avoid selling depressed assets?"*
4. **Privacy & Data Sovereignty**: High-net-worth early retirees are reluctant to link their credentials to cloud aggregators (Plaid, Yodlee) that sell telemetry or suffer breaches. Firred is **100% local-first and offline-capable**.

---

## 2. Target User Persona & Domain Requirements

### 2.1 Persona Profile
- **User**: Abhishek, 37 years old.
- **Milestone**: Recently FIREd; living purely off investments, real estate, cash reserves, and passive yield.
- **Horizon**: 55+ years (planning to age 90–95+).
- **Asset Sources**: Multiple accounts (Taxable brokerage, tax-advantaged retirement accounts, high-yield cash reserves/treasuries, physical or alternative investments, crypto, real estate).
- **Primary Need**: Real-time visibility into net worth, structured withdrawal sequencing, dynamic guardrail monitoring, and scenario stress testing.

### 2.2 Key Questions the App Must Answer Daily
| User Question | How Firred Answers It |
|---|---|
| *"What is my true total net worth right now?"* | Unified Multi-Asset Dashboard with automated currency and valuation tracking. |
| *"Where am I withdrawing money from?"* | Cashflow & Withdrawal Flow Tracker with account-by-account source attribution. |
| *"Am I withdrawing too much?"* | Dynamic Safe Withdrawal Rate (SWR) thermometer vs. Guyton-Klinger Guardrails. |
| *"Am I spending too much this month/year?"* | Discretionary vs. Essential burn rate pacing with safety corridor alerts. |
| *"Could my portfolio survive a 2008 or 1970s crash today?"* | 50-year Monte Carlo & Historical Sequence-of-Returns Crisis Simulator. |
| *"How long is my cash buffer going to last without selling equities?"* | Cash Cushion Runway meter (in months/years). |

---

## 3. Financial Engineering & Mathematical Models

Firred implements rigorous quantitative retirement economics rather than static linear extrapolations.

### 3.1 Extended Horizon Safe Withdrawal Rate (SWR)
The standard 4% rule was calibrated for 30 years with a 95% success rate. Over a 50–60 year horizon:
- **Perpetual / 50-Year Safe Rate**: 3.00% to 3.50% initial real withdrawal rate.
- **Valuation-Informed SWR (CAPE-Based)**:
  $$\text{Target SWR} = \alpha + \beta \times \left(\frac{1}{\text{CAPE}_{\text{current}}}\right)$$
  Where $\alpha \approx 1.5\%$ and $\beta \approx 0.5$, dynamically adjusting the safe rate when broad markets are at record valuation highs.

### 3.2 Guyton-Klinger Dynamic Guardrails
To prevent portfolio depletion during market downturns while avoiding unnecessary austerity during bull runs, Firred incorporates Guyton-Klinger rules:
1. **Capital Preservation Rule (Upper Guardrail)**: If the current withdrawal rate rises more than $20\%$ above the initial target rate (e.g., target is $3.25\%$, guardrail triggered at $3.90\%$), spending is cut by $10\%$.
2. **Prosperity Rule (Lower Guardrail)**: If the current withdrawal rate falls more than $20\%$ below the target (e.g., drops below $2.60\%$), annual spending can increase by $10\%$.
3. **Portfolio Management Rule**: Withdrawals are sourced first from cash yields and over-allocated asset classes (rebalancing via withdrawal), never selling equities when they are below their previous high watermark unless the cash buffer is exhausted.

### 3.3 Three-Bucket Decumulation Architecture
Firred categorizes all assets into three functional liquidity tiers:
```
┌─────────────────────────────────────────────────────────────┐
│ Bucket 1: Liquid Cash Cushion (1–3 Years Living Expenses)   │
│ - High Yield Savings, Short T-Bills, Money Market Funds      │
│ - Purpose: Shields against selling in bear markets          │
└──────────────────────────────┬──────────────────────────────┘
                               │ Refilled periodically
┌──────────────────────────────▼──────────────────────────────┐
│ Bucket 2: Income & Defensive (3–7 Years Living Expenses)     │
│ - Intermediate Bonds, Dividend Aristocrats, Fixed Income     │
│ - Purpose: Provides yield and stability                     │
└──────────────────────────────┬──────────────────────────────┘
                               │ Rebalanced / Harvested
┌──────────────────────────────▼──────────────────────────────┐
│ Bucket 3: Growth Engines (8+ Years Horizon)                 │
│ - Broad Equities (Global/Index), Real Estate, Growth Funds  │
│ - Purpose: Long-term inflation beating capital compounding  │
└─────────────────────────────────────────────────────────────┘
```

---

## 4. System Architecture & Tech Stack

Firred is architected as an Apple-native, high-performance macOS desktop application leveraging the modern Swift 6 ecosystem.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           Firred macOS App                              │
│                                                                         │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                    Presentation Layer (SwiftUI)                    │  │
│  │  - NavigationSplitView (3-pane layout)                             │  │
│  │  - Swift Charts (Time-series, Donut Allocations, Monte Carlo Fans) │  │
│  │  - AppKit Native Menu Bar & System Notification Alerts             │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Observes state                     │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                 ViewModel & State Management Layer                 │  │
│  │  - Swift 6 `@Observable` macro architecture                       │  │
│  │  - Reactive recalculation with background actors                  │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Coordinates                        │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │               FirredCore: Financial Modeling Engine               │  │
│  │  - SWR & Guyton-Klinger Guardrail Engine                          │  │
│  │  - Monte Carlo Simulator (10,000 iterations over 60 years)        │  │
│  │  - Sequence of Returns Stress Tester (1929, 1973, 2000, 2008)     │  │
│  │  - Withdrawal Sequencing & Tax Bucket Sorter                      │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Persists / Reads                   │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                  Persistence & Security Layer                     │  │
│  │  - SwiftData / Encrypted SQLite (Local-first, zero telemetry)     │  │
│  │  - macOS Keychain (for sensitive account metadata/keys)           │  │
│  │  - Encrypted JSON / CSV Export & Automated Local Snapshots        │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

### 4.1 Technology Stack Details
- **UI Framework**: SwiftUI (macOS 15+ Sequoia / macOS 14+ Sonoma target), utilizing `NavigationSplitView`, inspectors, and keyboard navigation (`Cmd+1` to `Cmd+6`).
- **Charts & Visualizations**: Apple `Swift Charts` for native hardware-accelerated rendering.
- **Language**: Swift 6.4 with Strict Concurrency (`Sendable`, structured concurrency, actors for Monte Carlo calculations).
- **Data Persistence**: `SwiftData` with SQLite backing store.
- **Privacy & Security**: Zero analytics, zero cloud transmission, local App Sandbox with user-directed file access.

---

## 5. Functional Module Breakdown

### Module 1: The FIRE Cockpit (Executive Dashboard)
- **Net Worth Hero Banner**: Live total net worth, 24-hour delta, 30-day delta, and Year-to-Date trajectory.
- **Withdrawal Rate Gauge**:
  - Current Annualized Withdrawal Rate (CWR) displayed as a dynamic radial meter.
  - Color-coded safety zones:
    - 🟢 **Safe / Plentiful**: $< 3.25\%$
    - 🟡 **Nominal Corridor**: $3.25\% - 3.75\%$
    - 🟠 **Upper Guardrail Warning**: $3.75\% - 4.25\%$
    - 🔴 **Action Required (Preservation Trigger)**: $> 4.25\%$
- **Cash Cushion Runway**: Visual battery meter showing months/years of essential expenses covered purely by Bucket 1 cash reserves without selling equities.
- **Quick Withdrawal Action**: One-click logging of withdrawal events with intelligent account recommendation.

### Module 2: Net Worth & Multi-Source Asset Aggregator
- **Account Hierarchies**:
  - **Liquid Cash**: Checking, High Yield Savings, Money Market, Treasury Bills.
  - **Taxable Brokerages**: Domestic Equities, Global Equities, Fixed Income, ETFs.
  - **Tax-Advantaged Accounts**: 401(k), Traditional IRA, Roth IRA, Pension, EPF/PPF, NPS.
  - **Real Estate & Tangibles**: Primary Residence, Rental Properties, Physical Gold/Metals.
  - **Alternative / Speculative**: Venture, Crypto, Angel allocations (categorized with custom risk haircuts).
  - **Liabilities**: Mortgages, Outstanding Balances.
- **Asset Allocation vs. Target**:
  - Live allocation vs. user-defined policy (e.g., 75% Equities, 15% Bonds, 10% Cash).
  - Drift indicators with dollar amounts needed to rebalance via future withdrawals.

### Module 3: Withdrawal Flow & Cashflow Attribution
- **Transaction & Withdrawal Logger**:
  - Date, Amount, Source Account, Destination Account/Living Expense.
  - Category tagging: **Essential Baseline** (Housing, Groceries, Utilities, Healthcare) vs. **Discretionary** (Travel, Hobbies, Luxury, Gifts) vs. **One-Off Capital Outlay** (Home repairs, Vehicle purchase).
- **Withdrawal Sequencing Intelligence**:
  - Advises which account to withdraw from next based on tax efficiency, cash levels, and asset allocation drift.
- **Burn Rate Pacer**:
  - Current month-to-date and year-to-date spending vs. annualized safe spending limit.

### Module 4: "Am I Spending Too Much?" Guardrail Sentinel
- **Real-Time Spending Pacer**:
  - Projects end-of-year total spending based on historical run-rate and seasonality.
- **Guardrail Rule Verification**:
  - Continuously monitors Guyton-Klinger bounds.
  - If spending is pacing into the warning corridor, alerts the user with concrete recommendations (e.g., *"Reduce discretionary spend by $450/month to stay within the 3.50% corridor"*).
- **Inflation Adjustment Engine**:
  - Automatically indexes baseline spending against official or user-defined inflation rates.

### Module 5: 50-Year Monte Carlo & Historical Crisis Simulator
- **Multi-Decade Monte Carlo**:
  - Simulates 10,000 independent portfolio trajectories from age 37 to age 95 (58-year timeline).
  - Factors in asset return distributions, asset correlation matrices, dividend yields, and inflation volatility.
  - Outputs 10th, 25th, 50th (median), 75th, and 90th percentile wealth corridors.
- **Historical Crisis Backtesting**:
  - Stress tests the user's *current* portfolio through historical scenarios:
    1. **1929 Great Depression**: 86% market crash + deflation.
    2. **1973–1974 Stagflation**: Severe inflation + stagnant equity returns.
    3. **2000 Dot-com Bubble**: Extended 3-year bear market.
    4. **2008 Global Financial Crisis**: Rapid 50% drawdown followed by recovery.
  - Displays exactly whether and when the portfolio would have survived or depleted.

### Module 6: Life Milestones & Longevity Roadmapper
- **Chronological Timeline (Age 37 to 95)**:
  - Age 37: Early Retirement commencement.
  - Age 50–55: Children independence / college completion.
  - Age 59½: Penalty-free access to US tax-advantaged retirement accounts (or jurisdiction equivalent).
  - Age 62–70: Social Security / State Pension cash inflows kick in.
  - Age 75+: Healthcare spending step-up reserve.
- Visual timeline with dynamic cashflow step-ups and step-downs.

---

## 6. Data Model & Schema Specification

The data layer uses SwiftData models structured for local persistence:

```swift
// Domain Entity Overview

@Model
final class Account {
    @Attribute(.unique) var id: UUID
    var name: String
    var institution: String
    var accountType: AccountCategory // Cash, TaxableBrokerage, TaxAdvantaged, RealEstate, Liability
    var currency: String
    var currentBalance: Decimal
    var targetAllocationPercent: Double
    var isIncludedInLiquidFIRENetWorth: Bool
    var holdings: [Holding]
    var withdrawals: [WithdrawalRecord]
}

@Model
final class Holding {
    @Attribute(.unique) var id: UUID
    var tickerOrSymbol: String
    var assetName: String
    var assetClass: AssetClass // EquityDomestic, EquityInternational, FixedIncome, CashEquivalent, Commodity, Crypto, RealEstate
    var quantity: Decimal
    var averageCostBasis: Decimal
    var currentPrice: Decimal
    var lastUpdated: Date
}

@Model
final class WithdrawalRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var amount: Decimal
    var currency: String
    var expenseType: ExpenseType // Essential, Discretionary, OneOffCapital
    var category: String // Housing, Food, Travel, Healthcare, Tax, Misc
    var sourceAccountName: String
    var notes: String
}

@Model
final class FIREPlanConfig {
    var userCurrentAge: Int // e.g. 37
    var lifeExpectancyAge: Int // e.g. 95
    var targetSWRPercent: Double // e.g. 3.25%
    var upperGuardrailPercent: Double // e.g. 3.90%
    var lowerGuardrailPercent: Double // e.g. 2.60%
    var cashCushionTargetMonths: Int // e.g. 24 or 36 months
    var inflationRateAnnualPercent: Double // e.g. 3.0%
}
```

---

## 7. macOS User Interface & Interaction Design

### 7.1 macOS Navigation Hierarchy
- **Sidebar (Primary Navigation)**:
  - 📊 **Cockpit** (`Cmd+1`): Live summary, withdrawal rate gauge, runway meter.
  - 🏦 **Net Worth & Accounts** (`Cmd+2`): Full balance sheet, asset breakdown.
  - 💸 **Withdrawals & Burn** (`Cmd+3`): Decumulation ledger, monthly pacing.
  - 🛡️ **Guardrail Sentinel** (`Cmd+4`): "Am I spending too much?" analysis.
  - 🎲 **Stress Test & Monte Carlo** (`Cmd+5`): 50-year longevity & crisis backtests.
  - 🗺️ **Milestones & Roadmap** (`Cmd+6`): Age 37–95 lifecycle timeline.
  - ⚙️ **Settings & Preferences** (`Cmd+,`): Plan parameters, currency, data backups.
- **Top Toolbar**:
  - Global Net Worth badge.
  - Current SWR pill (`3.18% • Safe`).
  - `+ New Withdrawal` Quick Action button (`Cmd+N`).
  - Privacy Mode toggle (`Cmd+Shift+P`: masks dollar numbers for public screen safety).
- **Inspector Pane (Right Panel)**:
  - Contextual details for selected account, transaction, or simulation run.

### 7.2 macOS Design Philosophy
- Pure SwiftUI native controls respecting macOS Human Interface Guidelines.
- Native Dark and Light mode support with vibrant system materials (`.ultraThinMaterial`).
- Keyboard-first interaction and Menu Bar integration.
- Offline-first: Instant launch, zero loading spinners.

---

## 8. Implementation Roadmap

The project is structured into 5 iterative phases:

### Phase 1: Core Foundation & Domain Engine (`FirredCore`)
- Initialize Xcode / Swift Package project structure.
- Build domain entities (`Account`, `Holding`, `WithdrawalRecord`, `FIREPlanConfig`).
- Implement SWR calculator, Guyton-Klinger Guardrail algorithms, and Cash Cushion Runway models.
- Unit test suite for financial calculations with 100% precision testing.

### Phase 2: Persistence & Local Storage
- Configure SwiftData container with local SQLite store.
- Implement sample data seeds and database migrations.
- Build local JSON/CSV import/export engine for secure user data backup.

### Phase 3: Dashboard & Net Worth Aggregator UI
- Implement `NavigationSplitView` architecture.
- Build the **FIRE Cockpit** dashboard with native Swift Charts.
- Build **Accounts & Net Worth** manager with multi-bucket categorization.
- Implement Privacy Masking mode (`Cmd+Shift+P`).

### Phase 4: Withdrawal Tracking & "Am I Spending Too Much?" Sentinel
- Build withdrawal transaction ledger and source account selector.
- Implement real-time spending pace vs. guardrail visualization.
- Visual warning states for guardrail breaches with actionable recovery guidance.

### Phase 5: Monte Carlo Simulator & Milestone Roadmap
- Build background-threaded Monte Carlo simulation engine (10,000 runs).
- Implement historical crisis replay (1929, 1973, 2000, 2008).
- Build the interactive Age 37–95 milestone roadmap.
- Final polish, keyboard shortcuts, menu bar extra, and release packaging.

---

## 9. Security, Privacy & Integrity Guarantees

1. **Air-Gapped by Default**: No user credentials, net worth data, or transactions are ever transmitted over the network.
2. **Encrypted at Rest**: Leverages macOS FileVault and optional database-level encryption.
3. **Auditability**: Plain-text JSON/CSV export capabilities ensure the user is never locked into a proprietary format.
4. **Deterministic Math**: Financial computations use high-precision Swift `Decimal` to avoid floating-point rounding errors.
