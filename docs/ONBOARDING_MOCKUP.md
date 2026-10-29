# Firred: Onboarding & Data Entry UI/UX Mockups

This document specifies the exact visual screens, interaction architecture, and information hierarchy for the first-run onboarding wizard and the ongoing data maintenance workflows in **Firred**.

---

## Table of Contents
1. [Onboarding Architecture Overview](#1-onboarding-architecture-overview)
2. [Screen 1: User Profile & Longevity Calibration](#2-screen-1-user-profile--longevity-calibration)
3. [Screen 2: Geographic Footprint & Asset Jurisdictions](#3-screen-2-geographic-footprint--asset-jurisdictions)
4. [Screen 3: Investment Statement Ingestion (PDF & CSV File Drop)](#4-screen-3-investment-statement-ingestion-pdf--csv-file-drop)
5. [Screen 3b: CAMS CAS PDF Password Decryption Modal](#5-screen-3b-cams-cas-pdf-password-decryption-modal)
6. [Screen 3c: Statement Import Review & Reconciliation Table](#6-screen-3c-statement-import-review--reconciliation-table)
7. [Screen 4: Fixed Income Group (PPF, EPF, NPS, SGB, FDs)](#7-screen-4-fixed-income-group-ppf-epf-nps-sgb-fds)
8. [Screen 5: Grand Reveal & Launch The Cockpit](#8-screen-5-grand-reveal--launch-the-cockpit)
9. [Ongoing Data Maintenance (Monthly Statement Drop & Delta Sync)](#9-ongoing-data-maintenance-monthly-statement-drop--delta-sync)

---

## 1. Onboarding Architecture Overview

The onboarding experience runs inside a native macOS modal sheet (`880px × 640px`) upon first launch or when initiated from **Settings → Profile & Onboarding**.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ [🔴 🟡 🟢]  Firred Setup Assistant                                                     │
├────────────────────────────────────────────────────────────────────────────────────────┤
│   Step 1: Profile      Step 2: Geography    Step 3: Statements    Step 4: Fixed Income │
│  ●───────────────○────────────────────○─────────────────────○────────────────────────  │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│                                 [ Dynamic Step Content ]                               │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Quit Setup ]                                      [ Back ]    [ Continue → ]        │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Screen 1: User Profile & Longevity Calibration

Calibrates the early retirement time horizon (e.g., 55+ years) and anchors high-level decumulation guardrails.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                               Step 1 of 4: Profile & Longevity Calibration             │
│                      Configure your early retirement horizon and baseline guardrails   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│  PERSONAL IDENTITY                                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ Name / Nickname:           [ Abhishek                                          ] │  │
│  │ Current Age:               [ 37 ] years old                                      │  │
│  │ Planning Life Expectancy:  [ 95 ] years old   (Decumulation Horizon: 58 Years)   │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  HOME JURISDICTION & BASE CURRENCY                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ Home Country / Tax Residency:  [ 🇮🇳 India (Domestic Resident)                 ▼ ] │  │
│  │ Reporting Base Currency:       [ (•) ₹ INR (Indian Rupee)   ( ) $ USD (US Dollar) ] │
│  │ Expected Home Inflation:       [ 6.0 ] % p.a.                                    │  │
│  │ Monthly Essential Expenses:    [ ₹ 1,50,000 ] / month                            │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  SAFE WITHDRAWAL & GUARDRAILS (Guyton-Klinger Bounds)                                  │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ Target Safe Withdrawal Rate (SWR):   [ 3.25 ] %   (Trinity 4% is unsafe for 50y)│  │
│  │ Upper Guardrail (Preservation Trim): [ 3.90 ] %   (+20% trigger to freeze burn)  │  │
│  │ Lower Guardrail (Prosperity Boost):  [ 2.60 ] %   (-20% trigger to unlock spend) │  │
│  │ Cash Cushion Target (Bucket 1):      [ 36 ] Months of essential living expenses  │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Quit Setup ]                                                    [ Continue → ]      │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Screen 2: Geographic Footprint & Asset Jurisdictions

Identifies where the user's capital, custodial institutions, and tax wrappers reside.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                          Step 2 of 4: Geographic Footprint & Jurisdictions             │
│                   Where is your wealth custody and tax residency distributed?          │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│  SELECT ALL JURISDICTIONS WHERE YOU HOLD INVESTMENTS:                                  │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ [✓] 🇮🇳  India (Resident & Sovereign Accounts)                         ACTIVE     │  │
│  │     Enables: AMFI Daily NAV sync, LTCG/STCG tax brackets, PPF, EPF, NPS, SGB     │  │
│  │     Native Currency: INR (₹)                                                     │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ [✓] 🇺🇸  United States (Brokerages & Retirement Plans)                 ACTIVE     │  │
│  │     Enables: US Ticker EOD quotes, 401(k), Trad/Roth IRA, 1042-S DTAA treaty math│  │
│  │     Native Currency: USD ($)                                                     │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ [ ] 🌐  Global / Offshore (Ireland UCITS / UK / Singapore)           OPTIONAL    │  │
│  │     Enables: LSE UCITS ETFs (VWRA, CSPX), Multi-Currency Cash (EUR, GBP, SGD)    │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  CURRENCY DYNAMICS SUMMARY:                                                            │
│  • Primary Reporting Currency: ₹ INR                                                   │
│  • Foreign Asset Exposure: $ USD (Real return adjusted for FX Drift vs Indian CPI)     │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Quit Setup ]                                      [ ← Back ]    [ Continue → ]      │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Screen 3: Investment Statement Ingestion (PDF & CSV File Drop)

A frictionless dropzone built for the specific statement exports from **CAMS CAS PDF**, **Zerodha**, **INDmoney**, **Charles Schwab**, and **Merrill Lynch**.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                         Step 3 of 4: Import Investment Statements                      │
│                  Drag & drop your brokerage exports or mutual fund statements          │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│   ┌────────────────────────────────────────────────────────────────────────────────┐   │
│   │                                                                                │   │
│   │                         📄      📊      📈      📁                             │   │
│   │                                                                                │   │
│   │                   Drop Your Statement Files Here to Ingest                     │   │
│   │                                                                                │   │
│   │   Supported Local Formats:                                                     │   │
│   │   • 🇮🇳 CAMS / KFintech Consolidated Account Statement (PDF)                     │   │
│   │   • 🇮🇳 Zerodha Kite / Console Holdings (CSV)                                   │   │
│   │   • 🇮🇳 INDmoney Portfolio Export (CSV)                                         │   │
│   │   • 🇺🇸 Charles Schwab Positions Export (CSV)                                   │   │
│   │   • 🇺🇸 Merrill Lynch / Merrill Edge Holdings (CSV)                             │   │
│   │                                                                                │   │
│   │              [ Browse Files... ]          [ Skip Statement Import ]            │   │
│   │                                                                                │   │
│   │   🔒 Zero Cloud: Parsed entirely on your Mac's RAM. No network transmission.   │   │
│   └────────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                        │
│  FILES READY TO INGEST (2 Detected):                                                   │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ 📄 cams_cas_september_2026.pdf       (1.8 MB)  • Encrypted [ Unlock Required ]   │  │
│  │ 📊 schwab_brokerage_positions.csv    (42 KB)   • Parsed: 4 Positions detected    │  │
│  │ 📈 zerodha_holdings_october.csv      (18 KB)   • Parsed: 6 Positions detected    │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Quit Setup ]                                      [ ← Back ]    [ Review Data → ]   │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 5. Screen 3b: CAMS CAS PDF Password Decryption Modal

Prompts only when an encrypted CAS PDF is detected. Decrypted strictly in-memory using Apple `PDFKit`.

```
┌─────────────────────────────────────────────────────────────┐
│ 🔒 Encrypted CAMS / KFintech Statement                      │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  cams_cas_september_2026.pdf is password-protected.        │
│                                                             │
│  Usually your PAN card number in UPPERCASE (e.g., ABCDE1234F)│
│  or your date of birth as specified by CAMS.               │
│                                                             │
│  Password / PAN:                                            │
│  [ ABCDE1234F                           ] [👁️ Show]        │
│                                                             │
│  ℹ️ Your password is only used in volatile memory to read   │
│  the document text and is never stored on disk.             │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│  [ Cancel File ]                         [ Unlock & Ingest ]│
└─────────────────────────────────────────────────────────────┘
```

---

## 6. Screen 3c: Statement Import Review & Reconciliation Table

Presents a clear, structured preview of all detected holdings, accounts, and assigned liquidity tiers before writing to local database.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                        Review Extracted Accounts & Holdings                            │
│           Verify the accounts, quantities, valuations, and realizable liquidity tiers   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│ 🇮🇳 INDIA ASSETS (CAMS CAS PDF + Zerodha Console)                                        │
│ ┌──────────────────────────────────────┬─────────────┬──────────────┬────────────────┐ │
│ │ Instrument / Fund Name               │ Units/Qty   │ Value (INR)  │ Liquidity Tier │ │
│ ├──────────────────────────────────────┼─────────────┼──────────────┼────────────────┤ │
│ │ Parag Parikh Flexi Cap Direct (MF)   │ 14,250.31   │ ₹ 89,45,000  │ Tier 1 (Liquid)│ │
│ │ UTI Nifty 50 Index Fund Direct (MF)  │ 18,900.00   │ ₹ 54,20,000  │ Tier 1 (Liquid)│ │
│ │ ICICI Prudential Liquid Fund Direct  │ 5,200.00    │ ₹ 22,00,000  │ Tier 0 (Cash)  │ │
│ │ Reliance Industries (RELIANCE - Eq)  │ 500 shares  │ ₹ 14,25,000  │ Tier 1 (Liquid)│ │
│ └──────────────────────────────────────┴─────────────┴──────────────┴────────────────┘ │
│                                                                                        │
│ 🇺🇸 UNITED STATES ASSETS (Charles Schwab + Merrill Lynch)                              │
│ ┌──────────────────────────────────────┬─────────────┬──────────────┬────────────────┐ │
│ │ Symbol & Description                 │ Shares      │ Value (USD)  │ Liquidity Tier │ │
│ ├──────────────────────────────────────┼─────────────┼──────────────┼────────────────┤ │
│ │ VTI - Vanguard Total Stock Mkt ETF   │ 850 shares  │ $ 208,250    │ Tier 1 (Liquid)│ │
│ │ VXUS - Vanguard Total Intl Stock ETF │ 1,200 shares│ $  74,400    │ Tier 1 (Liquid)│ │
│ │ SWVXX - Schwab Value Advantage Cash  │ 35,000 shs  │ $  35,000    │ Tier 0 (Cash)  │ │
│ │ VOO - Vanguard S&P 500 ETF (Merrill) │ 300 shares  │ $ 135,000    │ Tier 1 (Liquid)│ │
│ └──────────────────────────────────────┴─────────────┴──────────────┴────────────────┘ │
│                                                                                        │
│ SUMMARY OF INGESTED PORTFOLIO:                                                         │
│ • Total Tracked Valuation: ₹ 5,16,21,000 (approx. $ 618,000 USD equivalent)           │
│ • Instant Cash Runway (Tier 0): 34.1 Months of living expenses                         │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Edit Mapping ]                                   [ ← Re-Upload ]  [ Confirm Data → ]│
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 7. Screen 4: Fixed Income Group (PPF, EPF, NPS, SGB, FDs)

A dedicated, streamlined form for non-brokerage instruments. Can be updated anytime in the app.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                         Step 4 of 4: Fixed Income & Sovereign Schemes                  │
│             Enter government provident funds, pension schemes, gold bonds & FDs        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│  CURRENT FIXED INCOME ENTRIES:                                                         │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ 🏛️ Public Provident Fund (PPF)     SBI Main Branch    ₹ 22,50,000  @ 7.10% (Tier 3)│  │
│  │ 🏢 Employees' Provident Fund (EPF) EPFO / Ex-Employer ₹ 38,00,000  @ 8.25% (Tier 3)│  │
│  │ 🛡️ National Pension System (NPS)   HDFC Pension (T-1) ₹ 18,50,000  @ 9.50% (Tier 3)│  │
│  │ 🪙 Sovereign Gold Bonds (SGB)      2020-21 Series VI  ₹ 12,00,000  @ 2.50% (Tier 1)│  │
│  │ 🏦 Fixed Deposit (FD)              HDFC 3Y Cumulative ₹ 15,00,000  @ 7.20% (Tier 2)│  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
│  + ADD NEW FIXED INCOME INSTRUMENT:                                                    │
│  ┌──────────────────────────────────────────────────────────────────────────────────┐  │
│  │ Instrument Type: [ 🏛️ Public Provident Fund (PPF)                             ▼ ]│  │
│  │ Account Label:   [ SBI PPF Account 2                                           ] │  │
│  │ Institution:     [ State Bank of India                                         ] │  │
│  │ Current Balance: [ ₹ 5,00,000                                                  ] │  │
│  │ Sovereign Rate:  [ 7.10 ] % p.a.          Maturity Year: [ 2032                ] │  │
│  │ Notes:           [ 15-year EEE tax-exempt sovereign guarantee                  ] │  │
│  │                                                                                  │  │
│  │                                               [ + Add This Instrument ]          │  │
│  └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                        │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [ Skip for Now ]                                    [ ← Back ]    [ Complete Setup → ]│
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 8. Screen 5: Grand Reveal & Launch The Cockpit

Summarizes the global net worth, baseline SWR, and cash cushion before entering the main app.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                                 Setup Complete! 🚀                                     │
│                     Your Private FIRE Intelligence Engine is Ready                     │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│                             TOTAL GLOBAL NET WORTH                                     │
│                            ₹ 6,22,21,000 (INR)                                         │
│                          ≈ $ 745,000 USD Equivalent                                    │
│                                                                                        │
│  ┌───────────────────────────┬───────────────────────────┬───────────────────────────┐ │
│  │ Current Safe SWR          │ Cash Cushion Runway       │ Cross-Border Split        │ │
│  │ 2.89% (Safe Corridor)     │ 34.6 Months (Tier 0 Cash) │ 54% India • 46% US        │ │
│  │ Upper Guardrail: 3.90%    │ Target: 36 Months         │ Currency Drift: Tracked   │ │
│  └───────────────────────────┴───────────────────────────┴───────────────────────────┘ │
│                                                                                        │
│  🔒 LOCAL-FIRST GUARANTEE:                                                             │
│  • Your financial profile is encrypted locally on disk via macOS Keychain backing.     │
│  • Zero analytics, zero third-party aggregators, zero cloud exposure.                 │
│  • Gemma 2 on-device AI is ready to optimize your quarterly decumulation flow.        │
│                                                                                        │
│                               [ Launch The FIRE Cockpit ]                              │
│                                                                                        │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 9. Ongoing Data Maintenance (Monthly Statement Drop & Delta Sync)

In the regular app, the user maintains data using two effortless actions in the **Accounts** screen:

### Action 1: "Import Statement / Delta Sync" (`Cmd+I`)
1. Click **Import Statement** in the toolbar.
2. Drop the latest monthly CAMS CAS PDF or Schwab/Zerodha CSV.
3. The engine performs an **Intelligent Delta Merge**:
   - Matches existing folios/tickers.
   - Updates unit quantities (reinvested dividends, purchases, sales).
   - Preserves custom tags, notes, and allocation overrides.

### Action 2: "Update Fixed Income Balances"
- Click any fixed-income instrument (PPF, EPF, FD) to edit its balance or log accrued interest.
