# Firred 🚀🔥

> **Personal Financial Independence & Early Decumulation Cockpit for macOS**

Firred is a native macOS application engineered specifically for early retirees (FIRE) who need to track, monitor, and safeguard their finances over multi-decade horizons (40–60+ years).

---

## 🎯 Purpose & Why Firred Exists

Standard personal finance tools (Mint, Monarch, YNAB, Empower) are built for the **accumulation phase**—tracking paychecks, paying down student debt, and saving for a traditional 30-year retirement at 65.

Once you achieve early retirement at **age 37**, the dynamics completely change:
- **Your income from employment drops to zero.**
- You must carefully manage **decumulation** across multiple asset classes and accounts.
- **Sequence of Returns Risk (SRR)** in the first 5–10 years can make or break your 50+ year plan.
- You need continuous, unambiguous answers to two questions:
  1. *"Am I spending or withdrawing too much right now?"*
  2. *"Which account should I withdraw from next to preserve capital and optimize taxes?"*

Firred gives you the cockpit, guardrails, and stress-testing simulations you need to live peacefully off your assets.

---

## 🧭 Key Capabilities

- **📊 The FIRE Cockpit**: Real-time net worth tracking, current withdrawal rate thermometer, and cash cushion runway meter.
- **🏦 Multi-Source Asset Aggregator**: Track taxable brokerages, tax-advantaged retirement accounts, cash equivalents, real estate, and alternative assets.
- **💸 Decumulation Ledger**: Source-attributed withdrawal tracking (know exactly where every dollar was pulled from).
- **🛡️ "Am I Spending Too Much?" Guardrail Sentinel**: Dynamic Safe Withdrawal Rates (SWR) with Guyton-Klinger capital preservation guardrails.
- **🎲 50-Year Monte Carlo & Crisis Simulator**: 10,000-run stochastic simulation and historical crisis backtests (1929 Crash, 1970s Stagflation, 2000 Dot-com, 2008 GFC).
- **🗺️ Age 37–95 Longevity Milestones**: Multi-decade timeline mapping future cashflow shifts (pension start, healthcare reserve step-ups, etc.).
- **🔒 100% Local-First & Private**: No cloud sync required, zero telemetry, zero credential sharing. Your financial life stays on your Mac.

---

## 📖 Documentation

- **[System Architecture & Design Document](docs/DESIGN_DOC.md)**: Comprehensive architectural blueprint, financial formulas, data models, and UI wireframes.

---

## 🛠️ Tech Stack

- **Platform**: macOS 14+ (Sonoma) / macOS 15+ (Sequoia)
- **Language**: Swift 6.4 (Strict Concurrency)
- **UI Framework**: SwiftUI + Swift Charts
- **Data Layer**: SwiftData (Local SQLite store)
- **Architecture**: Clean Architecture / MVVM with pure-Swift calculation engine (`FirredCore`)

---

## 📄 License

Proprietary / Personal. All rights reserved.
