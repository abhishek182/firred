# Firred: Personal FIRE Financial Intelligence & Decumulation Tracker
## macOS Native Multi-Jurisdiction Financial Health, Cross-Border Asset Tracking & On-Device AI System

---

## 1. Executive Summary & Product Vision

### 1.1 Product Vision
**Firred** is a high-precision, privacy-first, local-native macOS application tailored exclusively for early retirees who have achieved Financial Independence, Retire Early (FIRE). Unlike traditional personal finance applications built for the *accumulation* phase (saving salary, tracking debt, micro-budgeting), Firred is purpose-built for the **decumulation**, **capital preservation**, and **cross-border portfolio management** phase across ultra-long retirement horizons (40–60+ years).

### 1.2 Core Pillars
1. **Ultra-Long Decumulation Horizon (50–60+ Years)**: Custom-engineered for early retirement at age 37, going far beyond the standard 30-year Trinity Study assumptions.
2. **Multi-Jurisdiction & Cross-Border Native**: Distinct tracking methodologies, currency dynamics, and tax wrappers for assets held across different nations (e.g., US stocks/401(k)/IRAs vs. Indian Mutual Funds/PPF/EPF/NPS vs. European UCITS ETFs vs. global real estate).
3. **Dynamic Guardrail Sentinels**: Real-time evaluation of Guyton-Klinger capital preservation bounds and cash cushion runways to definitively answer: *"Am I withdrawing too much?"* and *"Am I spending too much?"*.
4. **On-Device AI with Gemma (Local Apple Silicon Copilot)**: Zero-cloud, 100% private financial intelligence running Google's Gemma models directly via Apple Metal / Core ML / MLX to provide contextual decumulation strategies, portfolio stress interpretations, and tax-smart withdrawal recommendations.
5. **100% Local-First & Air-Gapped**: Zero telemetry, zero cloud aggregator breaches (no Plaid/Yodlee credential harvesting), and total data sovereignty.

---

## 2. Target User Persona & Cross-Border Domain Requirements

### 2.1 Persona Profile
- **User**: Abhishek, 37 years old.
- **Milestone**: Recently FIREd; living off a globally diversified asset base.
- **Horizon**: 55+ years (planning to age 90–95+).
- **Home Country & Tax Residency**: Configurable primary home base (e.g., India or US) that sets the **Base Currency** for living expenses, purchasing power, and primary tax rules.
- **Asset Geography**: Globally distributed investments across multiple jurisdictions:
  - **United States**: Taxable brokerages (Schwab, Fidelity, Vanguard), US ETFs (VTI, VOO, QQQ), Retirement accounts (401(k), Traditional IRA, Roth IRA), Treasury bills.
  - **India**: Mutual Funds (Direct Plans tracked via AMFI NAV), Direct Equities (NSE/BSE), Sovereign Gold Bonds (SGB), Public Provident Fund (PPF), Employee Provident Fund (EPF), National Pension System (NPS), Fixed Deposits, Residential/Commercial Real Estate.
  - **Global / Offshore**: Irish-domiciled UCITS ETFs (VWRA, CSPX) for non-US tax efficiency, offshore cash, or multi-currency reserves (USD, INR, EUR, GBP, SGD, AED).

### 2.2 Critical Questions Answered Daily
| User Question | How Firred Answers It |
|---|---|
| *"What is my true global net worth in my home currency?"* | Unified multi-currency engine with real-time/historical FX conversion and purchasing power parity adjustments. |
| *"Where am I withdrawing money from this month?"* | Source-attributed decumulation ledger with cross-border tax bucket awareness. |
| *"Am I withdrawing too much given different inflation rates?"* | Dynamic Safe Withdrawal Rate (SWR) gauge weighted by home country inflation vs. foreign asset appreciation. |
| *"Which country/account should I liquidate next?"* | Withdrawal sequencing engine prioritizing tax drag, currency exchange friction, and asset allocation drift. |
| *"What does Gemma AI recommend when markets drop 20%?"* | On-device Gemma assistant analyzes your private portfolio offline and outlines specific guardrail adaptations. |
| *"How long is my cash cushion runway?"* | Liquid reserve meter tracking how many years of home-country living expenses are covered without selling equities. |

---

## 3. Cross-Border Financial Engineering & Mathematics

### 3.1 Home Country vs. Foreign Asset Economics
When an early retiree resides in one country (e.g., India) with assets partly in another (e.g., US), retirement math undergoes three major structural shifts:
1. **Differential Inflation**:
   - Indian baseline inflation historically averages $5.5\% - 7.0\%$, whereas US inflation averages $2.5\% - 3.5\%$.
   - The real return on foreign assets must be adjusted for **Currency Depreciation / Appreciation (FX Drift)**:
     $$\text{Real Return}_{\text{Home}} \approx (1 + R_{\text{Foreign}}) \times (1 + \Delta\text{FX}) / (1 + I_{\text{Home}}) - 1$$
2. **Cross-Border Tax Drag & Withholding**:
   - US investments held by non-US residents face $25\% - 30\%$ withholding tax on dividends (subject to DTAA treaty rates).
   - Indian investments face capital gains tax (LTCG / STCG) and TDS rules.
   - SWR must be calculated on an **after-tax, net-in-pocket** basis.
3. **Safe Withdrawal Rates for 50+ Year Horizons**:
   - Baseline SWR: $3.00\% - 3.25\%$ (conservative) to $3.50\%$ (moderate).
   - Valuation-informed adjustment using blended CAPE ratios across US and Indian equity markets.

### 3.2 Guyton-Klinger Dynamic Guardrails
To prevent portfolio depletion during bear markets without forcing chronic under-spending:
1. **Capital Preservation Rule (Upper Guardrail)**: If the current withdrawal rate rises $> 20\%$ above target (e.g., exceeds $3.90\%$ when target is $3.25\%$), freeze inflation increases and trim discretionary spending by $10\%$.
2. **Prosperity Rule (Lower Guardrail)**: If the withdrawal rate falls $> 20\%$ below target (e.g., drops below $2.60\%$), increase discretionary spending by $10\%$.
3. **Cross-Border Rebalancing via Withdrawal**: Sourced first from cash yield and over-allocated geographic/asset classes, minimizing repatriation and conversion friction.

---

## 4. Multi-Country Instrument Tracking Architecture

Firred features a specialized instrument abstraction layer supporting distinct tracking protocols per country:

```
┌────────────────────────────────────────────────────────────────────────┐
│                   Instrument Tracking Abstraction                      │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │
         ┌─────────────────────────┼─────────────────────────┐
         ▼                         ▼                         ▼
┌──────────────────┐      ┌──────────────────┐      ┌──────────────────┐
│  United States   │      │      India       │      │ Global / Custom  │
├──────────────────┤      ├──────────────────┤      ├──────────────────┤
│ - Ticker Symbol  │      │ - AMFI Scheme    │      │ - Multi-Currency │
│   (VTI, QQQ, AAPL│        Code (Mutual Fnd)│        (EUR, GBP, SGD)  │
│ - SEC / IRS Tax  │      │ - NSE/BSE Symbol │      │ - UCITS ETFs     │
│   Wrappers:      │      │ - Tax Wrappers:  │        (VWRA, CSPX)     │
│   • 401(k) / IRA │      │   • PPF / EPF    │      │ - Physical Gold/ │
│   • Roth IRA     │      │   • NPS (Tier 1) │        Silver Vault     │
│   • Taxable Brok.│      │   • SGB (Govt Gld│      │ - Direct Real    │
│ - 1042-S DTAA    │      │   • Direct Eq/MF │        Estate Holdings │
│   Treaty Support │      │ - LTCG / STCG    │      │ - Private Equity │
└──────────────────┘      └──────────────────┘      └──────────────────┘
```

### 4.1 United States Instruments
- **Tickers & Quotes**: Standard US exchanges (NYSE, NASDAQ). Automated valuation via local cache and open quote providers.
- **Account Tiers**: Taxable Brokerage, 401(k) / 403(b), Traditional IRA, Roth IRA, HSA.
- **Regulatory Rules**: 10% early withdrawal penalty exemptions before age 59½ (Rule of 55, 72(t) SEPP distributions, Roth conversion ladder tracking).

### 4.2 Indian Investment Instruments
- **Mutual Funds (Direct Plans)**: Tracked natively via AMFI scheme codes (Association of Mutual Funds in India), fetching official daily Net Asset Values (NAV).
- **Government & Fixed Income Instruments**:
  - **PPF (Public Provident Fund)**: 15-year tenure tracking, sovereign guaranteed interest, EEE (Exempt-Exempt-Exempt) tax status.
  - **EPF / VPF**: Provident fund with voluntary component and annual interest accrual.
  - **NPS (National Pension System)**: Tier 1 (locked till 60 with 60% tax-free lump sum / 40% annuity) vs. Tier 2 (liquid).
  - **SGB (Sovereign Gold Bonds)**: 2.5% semi-annual coupon tracking + tax-free redemption at maturity.
  - **RBI Floating Rate Savings Bonds / Fixed Deposits**: Quarterly/Annual payout schedule tracking with TDS estimation.
- **Direct Equities**: NSE and BSE listed equities with Indian LTCG/STCG capital gains tax categories.

### 4.3 Liquidity & Lock-In Tiers
Every instrument is tagged with its **Realizable Liquidity Profile**:
- **Tier 0 (Instant)**: Checking, High-Yield Savings, Liquid Mutual Funds, US Money Market.
- **Tier 1 (T+1 to T+3)**: Taxable Brokerage Equities, Indian Direct Mutual Funds, Gold ETFs.
- **Tier 2 (Penalty / Conditional)**: Pre-59½ US 401(k)/IRA, Fixed Deposits with premature penalty.
- **Tier 3 (Strict Lock-In)**: PPF (until maturity/partial withdrawal window), NPS Tier 1 (until age 60), Real Estate illiquid equity.

---

## 5. On-Device AI Architecture: Gemma Integration

To maintain absolute financial privacy while providing state-of-the-art AI reasoning, Firred incorporates **Google Gemma** running **100% locally on Apple Silicon**.

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    Firred On-Device AI Subsystem                        │
│                                                                         │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                     Gemma Copilot UI Panel                        │  │
│  │  - Contextual Decumulation Advisor ("Where should I withdraw?")   │  │
│  │  - Guardrail Breach Explainer ("Why was spending flagged?")       │  │
│  │  - Macro Stress Test Analyst ("Interpret 2008 crash replay")      │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Safe Prompt Context (Anonymized)   │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                   Local Financial Context Builder                 │  │
│  │  - Aggregates portfolio percentages, country allocations, SWR,    │  │
│  │    runway months, and recent withdrawals into structured prompts  │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Generates inferences               │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │              Local LLM Execution Engine (Apple Silicon)           │  │
│  │  - Options: Apple MLX Swift / Core ML / Embedded llama.cpp        │  │
│  │  - Models: Gemma 2 2B / 9B (quantized 4-bit / 8-bit for M-series) │  │
│  │  - Hardware: Apple Silicon Neural Engine (ANE) + Metal GPU        │  │
│  │  - Privacy Guarantee: Zero network requests, 0 byte leakage       │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

### 5.1 Local Gemma Use Cases
1. **Intelligent Decumulation Sequencing**:
   - *Prompt Context*: Current cash buffer in INR, USD brokerage equity gains, Indian debt mutual fund balances, current exchange rates.
   - *Gemma Output*: Step-by-step recommendation on which account to withdraw from this quarter to minimize tax drag and maintain optimal asset allocation.
2. **Guardrail Breach Action Plans**:
   - When the user's spending triggers the Guyton-Klinger Capital Preservation Guardrail, Gemma generates personalized, realistic expenditure triage plans based on user-designated discretionary vs. non-discretionary categories.
3. **Cross-Border Policy & Macro Analysis**:
   - Explains the implications of US-India DTAA updates, currency fluctuations, or RBI/IRS regulatory shifts on the user's specific asset distribution.

---

## 6. System Architecture & Tech Stack

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           Firred macOS App                              │
│                                                                         │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                    Presentation Layer (SwiftUI)                    │  │
│  │  - NavigationSplitView (3-pane layout, macOS Sequoia / Sonoma)    │  │
│  │  - Multi-Currency Swift Charts (Asset Allocations, Monte Carlo)   │  │
│  │  - On-Device Gemma Assistant Inspector Drawer                     │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Observes state                     │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                     ViewModel & State Layer                       │  │
│  │  - Swift 6 `@Observable` macro architecture                       │  │
│  │  - Background calculation actors for simulations & LLM inference  │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Coordinates                        │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                 FirredCore Financial & AI Engine                  │  │
│  │  - Cross-Border SWR & Guyton-Klinger Guardrail Algorithms         │  │
│  │  - Multi-Country Instrument Processors (US Ticker, AMFI NAV)      │  │
│  │  - 50-Year Monte Carlo & Historical Crisis Simulator              │  │
│  │  - Local Gemma Inference Bridge (MLX / Core ML / Metal)           │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │ Persists / Reads                   │
│  ┌─────────────────────────────────▼─────────────────────────────────┐  │
│  │                   Persistence & Security Layer                    │  │
│  │  - SwiftData with encrypted SQLite backing store                  │  │
│  │  - macOS Keychain (for local database encryption key)             │  │
│  │  - Encrypted JSON / CSV Export & Automated Snapshots              │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

### 6.1 Tech Stack
- **Platform**: macOS 14+ (Sonoma) / macOS 15+ (Sequoia)
- **Language**: Swift 6.4 (Strict Concurrency, structured concurrency)
- **UI**: SwiftUI, Swift Charts, AppKit native enhancements
- **Local AI**: Gemma 2 (2B / 9B) via Apple Silicon MLX / Core ML
- **Data Persistence**: SwiftData + SQLite (local-first, encrypted)
- **Financial Math**: High-precision Swift `Decimal` for all arithmetic

---

## 7. Data Models & Schema Specification

```swift
// SwiftData Schema Architecture

enum CountryJurisdiction: String, Codable, CaseIterable {
    case unitedStates = "US"
    case india = "IN"
    case unitedKingdom = "UK"
    case europeanUnion = "EU"
    case singapore = "SG"
    case global = "GLOBAL"
}

enum CurrencyCode: String, Codable, CaseIterable {
    case inr = "INR"
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case sgd = "SGD"
}

enum InstrumentCategory: String, Codable {
    // US Instruments
    case usStockOrETF = "US_EQUITY"
    case us401k = "US_401K"
    case usTraditionalIRA = "US_TRAD_IRA"
    case usRothIRA = "US_ROTH_IRA"
    case usTreasuryBill = "US_TBILL"
    
    // Indian Instruments
    case inMutualFundDirect = "IN_MF_DIRECT"
    case inDirectEquity = "IN_EQUITY"
    case inPPF = "IN_PPF"
    case inEPF = "IN_EPF"
    case inNPS = "IN_NPS"
    case inSGB = "IN_SGB"
    case inFixedDeposit = "IN_FD"
    
    // Universal
    case cashSavings = "CASH"
    case realEstate = "REAL_ESTATE"
    case preciousMetals = "METALS"
    case crypto = "CRYPTO"
    case other = "OTHER"
}

enum LiquidityLockTier: Int, Codable {
    case instant = 0       // Immediate cash / liquid funds
    case standardT3 = 1    // Liquid within 1-3 business days
    case earlyPenalty = 2  // Access with penalty (e.g., pre-59.5 401k, broken FD)
    case locked = 3        // Strictly locked until age/date (PPF, NPS Tier 1)
}

@Model
final class UserProfileConfig {
    var homeCountry: CountryJurisdiction // Primary tax residency (e.g., India or US)
    var baseCurrency: CurrencyCode        // Primary reporting currency (e.g., INR or USD)
    var currentAge: Int                   // 37
    var lifeExpectancyAge: Int            // 95
    var targetSWRPercent: Double          // e.g. 3.25%
    var upperGuardrailPercent: Double     // e.g. 3.90%
    var lowerGuardrailPercent: Double     // e.g. 2.60%
    var cashCushionTargetMonths: Int      // e.g. 24 or 36 months
    var homeCountryInflationPercent: Double // e.g. 6.0% for India, 3.0% for US
    var isGemmaAIEnabled: Bool            // On-device local AI feature toggle
    var gemmaModelVariant: String         // e.g. "gemma-2-2b-it-4bit"
}

@Model
final class Account {
    @Attribute(.unique) var id: UUID
    var name: String
    var institution: String               // e.g. "Charles Schwab", "Zerodha", "SBI", "Vanguard"
    var jurisdiction: CountryJurisdiction // US, IN, etc.
    var nativeCurrency: CurrencyCode      // USD, INR, etc.
    var category: InstrumentCategory
    var liquidityTier: LiquidityLockTier
    var currentBalanceNative: Decimal
    var isLiquidForFIRE: Bool             // Included in immediate SWR pool
    var holdings: [Holding]
    var withdrawals: [WithdrawalRecord]
}

@Model
final class Holding {
    @Attribute(.unique) var id: UUID
    var symbolOrIdentifier: String        // US: "VTI", IN: "120503" (AMFI scheme code) or "RELIANCE"
    var name: String                      // e.g. "Vanguard Total Stock Market", "Parag Parikh Flexi Cap Direct"
    var jurisdiction: CountryJurisdiction
    var nativeCurrency: CurrencyCode
    var quantity: Decimal
    var averageCostBasisNative: Decimal
    var currentPriceNative: Decimal
    var lastPriceUpdate: Date
}

@Model
final class WithdrawalRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var amountNative: Decimal
    var currency: CurrencyCode
    var amountInBaseCurrency: Decimal     // Converted to User's Base Currency at transaction date
    var sourceAccountId: UUID
    var sourceAccountName: String
    var sourceJurisdiction: CountryJurisdiction
    var expenseType: ExpenseType          // Essential, Discretionary, OneOffCapital
    var category: String                  // Housing, Living, Healthcare, Travel, Tax
    var notes: String
}
```

---

## 8. macOS UI/UX & Interaction Design

### 8.1 3-Pane Navigation Hierarchy
```
┌─────────────────┬──────────────────────────────────┬─────────────────────────────┐
│ Sidebar         │ Primary Content Area             │ Contextual Inspector        │
├─────────────────┼──────────────────────────────────┼─────────────────────────────┤
│ 📊 Cockpit      │ • Total Net Worth (Base + FX)    │ • Gemma Local Copilot       │
│ 🏦 Accounts     │ • Withdrawal Rate Gauge          │   "Ask Gemma about current  │
│ 🌍 Cross-Border │ • Cash Cushion Runway (Months)   │    withdrawal sequence"     │
│ 💸 Withdrawals  │ • Multi-Country Allocation Chart │ • Selected Account Details  │
│ 🛡️ Guardrails   │ • Quick Action: Log Withdrawal   │ • Tax Wrapper Insights      │
│ 🎲 Stress Test  │ • Guyton-Klinger Status Badge    │ • Historical Backtest Spec  │
│ 🗺️ Milestones   │                                  │                             │
│ ⚙️ Settings     │                                  │                             │
└─────────────────┴──────────────────────────────────┴─────────────────────────────┘
```

### 8.2 Dedicated Cross-Border Views
- **Currency Switcher**: Toggle the entire UI between **Base Currency** (e.g. `₹ INR`) and secondary currency (e.g. `$ USD`) with one keystroke (`Cmd+T`).
- **Country Breakdown Visualizer**: Interactive Swift Charts Donut diagram showing allocation by jurisdiction (e.g. 55% US, 40% India, 5% Singapore/Global) with currency exposure breakdown.
- **AMFI & US Quote Refresh**: Offline-first local cache with manual or automated background sync for quotes and NAVs.
- **Privacy Mode (`Cmd+Shift+P`)**: Blurs/masks all financial values with sensitive dot patterns for use in public spaces or coffee shops.

---

## 9. Phased Implementation Roadmap

### Phase 1: Core Foundation & Multi-Jurisdiction Engine (`FirredCore`)
- Establish project architecture with clean domain separation.
- Implement domain entities with multi-country, multi-currency, and instrument support.
- Implement SWR calculator, cross-border inflation weighting, and Guyton-Klinger Guardrail algorithms.
- Comprehensive unit test suite with high-precision decimal tests.

### Phase 2: Local Persistence & Sample Datasets
- SwiftData container setup with SQLite backing store and macOS Keychain integration.
- Pre-packaged templates for US instruments (401k/IRA/ETFs) and Indian instruments (Mutual Funds/PPF/EPF/NPS/SGB).
- Local JSON/CSV export and import mechanisms for complete offline backup.

### Phase 3: The FIRE Cockpit & Multi-Currency macOS UI
- Build native `NavigationSplitView` architecture.
- Develop the **FIRE Cockpit** dashboard with live SWR gauge, runway meter, and multi-country asset donut charts.
- Implement Privacy Masking mode (`Cmd+Shift+P`).

### Phase 4: Decumulation Ledger & Guardrail Sentinel
- Build withdrawal transaction ledger with source account attribution.
- Implement real-time spending pace vs. guardrail visualization.
- Implement visual warnings when withdrawal pace crosses capital preservation thresholds.

### Phase 5: 50-Year Monte Carlo & Historical Crisis Simulator
- Build multi-threaded Monte Carlo simulation engine (10,000 iterations over 55+ years).
- Implement historical stress-test scenarios (1929 Crash, 1973 Stagflation, 2000 Dot-com, 2008 GFC).
- Build the Age 37–95 longevity milestone roadmap.

### Phase 6: On-Device Gemma AI Copilot Integration
- Integrate local inference engine (Apple MLX Swift / Core ML) with Gemma 2 (2B / 9B quantized).
- Implement local context sanitizer & prompt generator.
- Build the **Gemma Assistant Inspector** for interactive withdrawal optimization and portfolio insights.
