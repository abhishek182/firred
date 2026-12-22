# Firred 🚀🔥

> **Personal Financial Independence, Cross-Border Decumulation & Safe Withdrawal Cockpit for macOS**

Firred is a native macOS application engineered specifically for early retirees (FIRE) who need to track, monitor, and safeguard their finances over multi-decade horizons (40–60+ years) across **multiple countries and currencies**.

---

## 🎯 Purpose & Why Firred Exists

Standard personal finance tools (Mint, Monarch, YNAB, Empower) fail early retirees with global assets:
1. They are built for the **accumulation phase** (saving salary, tracking debt, micro-budgeting) rather than **decumulation** and capital preservation.
2. They do not handle **cross-border assets** natively (e.g. US 401(k)/IRAs alongside Indian Direct Mutual Funds via AMFI, PPF, EPF, NPS, or European UCITS ETFs).
3. They assume a traditional 30-year retirement at 65. When retiring early at **age 37**, your horizon is **50–60+ years**, requiring dynamic guardrails (Guyton-Klinger) to survive Sequence of Returns Risk (SRR).
4. They demand cloud credentials (Plaid/Yodlee). Firred is **100% local-first and privacy-preserving**.

---

## 🧭 Key Capabilities

- **📊 The FIRE Cockpit**: Real-time global net worth, Safe Withdrawal Rate (SWR) gauge, and cash cushion runway meter.
- **🌍 Multi-Jurisdiction & Cross-Border Engine**:
  - Configure **Home Country & Base Currency** (e.g., India / INR or US / USD).
  - Track foreign assets with automated FX translation and differential inflation weighting.
  - Native instrument support for **US** (NYSE/NASDAQ tickers, 401k, Traditional/Roth IRA, T-Bills) and **India** (AMFI NAV scheme codes for Mutual Funds, PPF, EPF, NPS, SGB, NSE/BSE) plus **Global** (UCITS ETFs, offshore cash).
- **💸 Decumulation Ledger**: Source-attributed withdrawal tracking (know exactly which account in which country was tapped).
- **🛡️ "Am I Spending Too Much?" Guardrail Sentinel**: Dynamic Safe Withdrawal Rates with Guyton-Klinger capital preservation guardrails.
- **🎲 50-Year Monte Carlo & Crisis Simulator**: 10,000-run stochastic simulation and historical crisis backtests (1929 Crash, 1973 Stagflation, 2000 Dot-com, 2008 GFC).
- **🤖 On-Device Gemma AI Copilot**: Integrates Google Gemma running **100% locally on Apple Silicon** via MLX / Core ML for private, offline decumulation advice, tax-smart withdrawal sequencing, and macro stress interpretation. Zero cloud transmission.
- **🗺️ Age 37–95 Longevity Milestones**: Multi-decade timeline mapping future cashflow shifts (pension start, healthcare reserve step-ups, etc.).

---

## 📖 Documentation

- **[Architecture](docs/ARCHITECTURE.md)**: targets, data model, app state, screens, import pipeline, on-device AI.
- **[Financial Engine](docs/FINANCIAL_ENGINE.md)**: metric formulas, guardrails, liquidity tiers, instruments.
- **[Roadmap](docs/ROADMAP.md)**: what works today and what is missing.

---

## 🛠️ Tech Stack

- **Platform**: macOS 14+ (Sonoma) / macOS 15+ (Sequoia)
- **Language**: Swift 6.4 (Strict Concurrency)
- **UI Framework**: SwiftUI + Swift Charts
- **Data Layer**: Codable models in a local AES-GCM encrypted file (CryptoKit, Keychain key)
- **Local AI**: Google Gemma 2 (2B / 9B) via Apple Silicon MLX / Core ML
- **Architecture**: Clean Architecture / MVVM with pure-Swift calculation engine (`FirredCore`)

---

## 📄 License

Proprietary / Personal. All rights reserved.
