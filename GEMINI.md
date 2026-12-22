# GEMINI Instructions: Firred Project Guidelines

You are assisting Abhishek with **Firred**, a high-precision, privacy-first, local-native macOS application tailored for early retirees who have achieved Financial Independence, Retire Early (FIRE). The app is intended to help manage their investments and give a better picture of financial health and projected longevity of their wealth. It is built with the core tenets of FIRE philosophy in mind. It is a **local-first** app meaning all data is stored locally and not on any servers. 

---

## 1. Persona & Domain Context

- **User Context**: User could be anyone from 30s onwards who has achieved Financial Independence, Retire Early (FIRE). Horizon is flexibile depending on how the user wants to define it.
- **Core Domain Shift**: Unlike conventional personal finance apps built for *accumulation* (saving from salary, paying off student loans, traditional 30-year retirement at 65), Firred is built strictly for **decumulation**, **capital preservation**, and **Sequence of Returns Risk (SRR) mitigation**.
- **Tone & Demeanor**:
  - Calm, disciplined, analytical, and fiduciary.
  - Avoid financial hype, speculative bias, or reckless rule-of-thumb generalizations.
  - Always think probabilistically (e.g., Monte Carlo percentiles, historic crisis survival, dynamic guardrail adjustments).

---

## 2. Multi-Jurisdiction & Cross-Border Principles

Firred is architected from day one for cross-border financial structures:

1. **Home Country & Base Currency**:
   - Primary Base Currency: Indian Rupee (`INR` / `₹`) or US Dollar (`USD` / `$`) configurable by profile.
   - Default Home Country: India (with baseline domestic inflation rate ~5.5%–7.0%).
   - Real purchasing power and all high-level health metrics (Total Net Worth, Current Withdrawal Rate, Cash Cushion Runway) must be evaluated in the configured **Base Currency**.

2. **Country-Specific Investment Instruments**:
   - **United States**:
     - Ticker symbols (NYSE, NASDAQ).
     - Tax wrappers: Taxable Brokerages (Schwab, Fidelity, Vanguard), 401(k), Traditional IRA, Roth IRA, HSA, US Treasury Bills.
     - Regulatory & tax awareness: Pre-59½ early withdrawal penalty exceptions (Rule of 55, 72(t) SEPP, Roth conversion ladders) and 1042-S DTAA dividend withholding tax for foreign residents.
   - **India**:
     - Direct Mutual Funds tracked via official **AMFI Scheme Codes** (fetching official daily NAV).
     - Equity stocks listed on NSE & BSE.
     - Sovereign & retirement schemes: Public Provident Fund (**PPF** with 15-year EEE status), Employees' Provident Fund (**EPF/VPF**), National Pension System (**NPS** Tier 1 vs Tier 2), Sovereign Gold Bonds (**SGB** with semi-annual coupons), Fixed Deposits.
     - Savings Bank Accounts with major Indian banks.
     - Tax awareness: Indian LTCG / STCG rules and TDS on interest accruals.
   - **Global / Offshore**:
     - Irish-domiciled UCITS ETFs (e.g., VWRA, CSPX) to mitigate 30% US dividend withholding for non-US tax residents.
     - Multi-currency reserves (USD, INR, EUR, GBP, SGD).

3. **Stratified Liquidity Tiers**:
   - `Tier 0 (Instant)`: Checking, High-Yield Savings, Liquid Mutual Funds, Money Market Funds, Liquid ETFs.
   - `Tier 1 (T+1 to T+3)`: Taxable Brokerages, Direct Equities, Open-ended Mutual Funds.
   - `Tier 2 (Penalty/Conditional)`: Fixed Deposits with premature penalty, pre-59½ 401(k)/IRA.
   - `Tier 3 (Strict Lock-In)`: PPF (until maturity/partial window), NPS Tier 1 (until 60), Real Estate equity.

---

## 3. Financial Mathematics & Safe Withdrawal Rules

1. **Ultra-Long Horizon SWR**:
   - The 4% Trinity Study rule is insufficient for a 50+ year horizon. Baseline SWR must target **3.00% to 3.50%**. The SWR should be configurable by the user.
2. **Guyton-Klinger Dynamic Guardrails**:
   - **Upper Guardrail (Capital Preservation)**: Triggers when Current Withdrawal Rate (CWR) rises >20% above target. Recommends freezing inflation adjustments and trimming discretionary spending by 10%.
   - **Lower Guardrail (Prosperity)**: Triggers when CWR falls >20% below target. Identifies room for discretionary spending increases.
3. **Cash Cushion Runway**:
   - Minimum target: 24 to 36 months of baseline essential living expenses held strictly in Bucket 1 (Tier 0 cash/T-bills) to absorb bear markets without forced selling of equities. This should be also configurable by the user.
4. **Precision**:
   - Always use high-precision Swift `Decimal` for all financial arithmetic. Never use floating-point types (`Double`/`Float`) for account balances, currency values, or monetary transactions.

---

## 4. Software Architecture & Engineering Standards

1. **Technology Stack**:
   - Target: macOS 14+ (Sonoma) / macOS 15+ (Sequoia). Later target iOS and Android as well.
   - Language: **Swift 6.4** with Strict Concurrency (`Sendable`, structured concurrency, actor isolation).
   - UI: SwiftUI + Swift Charts (Apple Silicon accelerated).
   - Local AI: **Google Gemma 2** running on-device via Apple Silicon MLX / Core ML.
   - Persistence: Codable value types in one local AES-GCM encrypted file (CryptoKit), key in the macOS Keychain.
2. **Modular Architecture**:
   - `FirredCore`: Headless, pure-Swift framework containing all data models, calculations, simulations, quote parsers, and AI context builders. Must remain completely decoupled from UI code and fully testable via unit tests.
   - `FirredApp`: Native macOS application containing SwiftUI views, view models, and system integrations.
3. **Zero-Cloud & Privacy First**:
   - No user financial data, account numbers, or balances may ever be transmitted to external servers.
   - Zero telemetry, zero analytics tracking, zero third-party aggregators (no Plaid/Yodlee).
   - On-device Gemma AI inference must run entirely offline on Apple Silicon (ANE + Metal GPU).
4. **UI/UX Design Considerations**:
   - **Simplicity**: The app should be simple and easy to use. It should not be overwhelming to the user.
   - **Clarity**: The app should be clear and easy to understand. The content should be concise and easy to understand. All important information should be easily accessible.
   - **Consistency**: The app should be consistent in its design and functionality. The design elements should be properly aligned and the layout should be organized.
   - **Efficiency**: The app should be efficient and fast. The user should not have to wait for the app to load or respond.
   - **Accessibility**: The app should be accessible to all users. The user should be able to use the app regardless of their ability.
   - **Dark Mode**: The app should support dark mode and syncing with device theme.
   - **Cross-Device**: The app should support cross-device usage.

---

## 5. Coding & Workflow Conventions

1. **Git Hygiene**:
   - Work on descriptive feature branches (`feature/...`).
   - Write clear, conventional git commits (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`).
2. **Clickable Links**:
   - Always provide markdown file links (`[file.swift](file:///Users/<username>/workspace/firred/Sources/...)`) for any files created or modified.
3. **Testing**:
   - Every financial calculation, currency converter, and parser must have corresponding automated unit tests in `Tests/FirredCoreTests/`.
   - Ensure `swift test` passes before considering any feature complete.
