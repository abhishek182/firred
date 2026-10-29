# Firred: macOS User Interface Mockup & Visual Specifications

> **Interactive Prototype**: You can open [docs/mockup/index.html](file:///Users/abhishek/workspace/firred/docs/mockup/index.html) in any browser or macOS web view to experience the live interactive layout.

---

## 1. Design Overview & Layout Philosophy

Firred follows Apple's **macOS Sequoia / Sonoma Human Interface Guidelines (HIG)**, adopting a modern **3-Pane `NavigationSplitView`** layout optimized for early decumulation monitoring:

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│ [🔴 🟡 🟢] Firred — Early Decumulation Cockpit   [₹ INR / $ USD] [Mask] [+ Log Withdrawal]│
├───────────────────┬────────────────────────────────────────────┬────────────────────────┤
│ PANE 1: SIDEBAR   │ PANE 2: PRIMARY COCKPIT                    │ PANE 3: INSPECTOR      │
│                   │                                            │                        │
│ • The Cockpit     │ ┌────────────────────────────────────────┐ │ 🤖 Gemma 2 Copilot     │
│ • Accounts & NW   │ │ Total Global Net Worth: ₹24.50 Cr      │ │ (Local Apple Silicon)  │
│ • Withdrawals     │ │ +₹1.18 Cr (+5.1% YTD) • $2.93M USD     │ │                        │
│ • Guardrails      │ └────────────────────────────────────────┘ │ Optimal Decumulation:  │
│ • 50y Simulations │                                            │ Pull ₹2.5L from Liquid │
│ • Milestones      │ ┌──────────────┬─────────────┬───────────┐ │ Fund. US Equities are  │
│                   │ │ SWR Gauge    │ Cash Runway │ YTD Burn  │ │ elevated; avoid tax    │
│                   │ │ 3.14% (Safe) │ 34.2 Months │ ₹54.20 L  │ │ drag / repatriation.   │
│                   │ └──────────────┴─────────────┴───────────┘ │                        │
│                   │                                            │ Sequence Risk Defense: │
│                   │ ┌────────────────────────────────────────┐ │ 34-month cash cushion  │
│                   │ │ Global Allocation (US vs India)        │ │ guarantees zero forced │
│                   │ │ 48.5% US • 31% IN MF • 12.5% Sov • 8%  │ │ equity selling.        │
│                   │ └────────────────────────────────────────┘ │                        │
│                   │                                            │ [Ask Gemma prompt...]  │
└───────────────────┴────────────────────────────────────────────┴────────────────────────┘
```

---

## 2. Key Interactive Features Demonstrated

### 2.1 Unified macOS Titlebar
- **Traffic Lights**: Native window controls (🔴 Close, 🟡 Minimize, 🟢 Zoom).
- **Global Vitals Pill**: Always-visible real-time status (`SWR: 3.14% • Safe` | `Runway: 34 Mos`).
- **One-Click Currency Switcher**: Toggles all balances between **₹ INR (Base)** and **$ USD**.
- **Privacy Mask Mode (`Cmd+Shift+P`)**: Blurs all financial values across the screen instantly for working in coffee shops or public environments.
- **Quick Action**: `+ Log Withdrawal` shortcut.

### 2.2 Pane 1: macOS Sidebar
- Grouped navigation into **Fiduciary Cockpit** and **Protection & Modeling**.
- User profile card showing FIRE milestone (`Abhishek • FIRE @ Age 37 • 55y Horizon`).

### 2.3 Pane 2: The Decumulation Cockpit
1. **Total Net Worth Banner**:
   - Primary currency valuation (`₹24,50,00,000` / `$2,934,000`).
   - Liquid FIRE Capital vs. Locked/Illiquid split (PPF & NPS Tier 1).
2. **The 3 Vital Early Retirement Gauges**:
   - **Annualized Withdrawal Rate (3.14%)**: Visual Guyton-Klinger corridor bar with lower (2.60%) and upper preservation guardrail (3.90%) thresholds.
   - **Cash Cushion Runway (34.2 Months)**: Battery gauge displaying months of essential living expenses covered purely by Bucket 1 cash without forced selling.
   - **Year-to-Date Burn Pacer**: Current burn vs. maximum safe annual cap.
3. **Cross-Border Asset Distribution**:
   - 🇺🇸 US Equities: 48.5% (VTI, QQQ).
   - 🇮🇳 India Direct Mutual Funds: 31.0% (AMFI NAV tracked).
   - 🇮🇳 Sovereign Debt & Gold: 12.5% (PPF 15y, EPF, SGB).
   - 🌐 Cash & T-Bills: 8.0% (Runway buffer).
4. **Recent Decumulation Ledger**:
   - Source-attributed withdrawal entries showing liquidity tier and tax optimality.

### 2.4 Pane 3: On-Device Gemma AI Inspector
- 100% offline, air-gapped badge (powered by Apple Silicon Neural Engine).
- Contextual decumulation advice cards suggesting optimal liquidation order.
- Interactive prompt box for offline questions.
