# Firred Financial Engine

The domain rules Firred follows and the formulas the code uses today. Product principles are in [GEMINI.md](../GEMINI.md); code layout is in [ARCHITECTURE.md](ARCHITECTURE.md).

## Principles

- Built for decumulation over 40–60+ year horizons, not accumulation. The main risk is sequence of returns early in retirement.
- Baseline SWR of 3.0–3.5% rather than the 4% rule, which assumes 30 years.
- All money is `Decimal`. `Double` appears only in rates and percentages returned for display.
- Every headline metric is in the profile's base currency (INR or USD).

## Currencies and FX

`CurrencyConverter` stores rates as "1 USD = X" and converts through USD: `amount / rate[source] * rate[target]`. Defaults are fixed: INR 83.50, EUR 0.92, GBP 0.78, SGD 1.34. Nothing updates them. An unknown currency is returned unconverted.

`AppStore.totalNetWorthInBaseCurrency` uses the INR total when the base is INR and the USD total otherwise, so a EUR/GBP/SGD base would be reported in USD. Onboarding only offers INR or USD as base.

## Liquidity tiers

| Tier | `LiquidityTier` | Examples | Counts as liquid |
| --- | --- | --- | --- |
| 0 | `.instant` | Savings, liquid and money market funds, T-bills | Yes, and is Bucket 1 cash |
| 1 | `.standardT3` | Brokerage equities, open-ended MFs, ETFs, NPS Tier 2, SGB | Yes |
| 2 | `.penaltyOrConditional` | FDs with premature penalty, pre-59½ 401(k)/IRA | No |
| 3 | `.locked` | PPF, EPF, NPS Tier 1, real estate | No |

Tier is set per account, not per holding. `Account.isLiquidForFIRE` exists but the metrics below use the tier, not this flag.

## Metrics as implemented

All sums convert each account's `totalBalanceNative` from its native currency to base.

| Metric | Formula | Code |
| --- | --- | --- |
| Net worth | Σ all accounts | `AppStore.totalNetWorthInBaseCurrency` |
| Liquid net worth | Σ accounts in Tier 0–1 | `liquidNetWorthInBaseCurrency` |
| Locked net worth | Σ accounts in Tier 2–3 | `lockedNetWorthInBaseCurrency` |
| Domestic / offshore | Holdings (or whole account if manual balance) whose jurisdiction equals home country; offshore = total − domestic | `domesticAssetsBase`, `offshoreAssetsBase` |
| Annual baseline spend | `monthlyBaselineExpenseNative × 12` | `annualBaselineSpendingBase` |
| CWR | annual baseline spend ÷ liquid net worth × 100 | `SWRCalculator.calculateCurrentWithdrawalRate` |
| Safe spending limit | liquid net worth × target SWR ÷ 100 | `SWRCalculator.calculateSafeSpendingLimit` |
| Bucket 1 cash | Σ Tier 0 accounts | `bucket1CashBase` |
| Runway (months) | bucket 1 cash ÷ monthly baseline spend | `CashCushionRunway.calculateRunwayMonths` |
| Runway adequate | runway ≥ `cashCushionTargetMonths` | `CashCushionRunway.isRunwayAdequate` |
| YTD burn | Σ all logged withdrawals, converted at today's rate | `ytdBurnBase` |
| Remaining cushion | max(0, safe limit − YTD burn) | `remainingSafeCushionBase` |

Notes on the current behaviour:

- CWR uses the planned baseline spend from the profile, not actual withdrawals from the ledger.
- YTD burn sums every withdrawal ever logged; it does not filter to the current year.
- Withdrawals store `amountInBaseCurrency` at entry, but YTD burn re-converts `amountNative` at the current rate.

## Guyton-Klinger guardrails

Onboarding defaults to a 3.5% target and 24-month cushion (both editable under Advanced) and sets the bands at ±20% of target. The empty pre-onboarding profile in `AppStore` uses 3.25% / 3.90% / 2.60% and 30 months. Bands, toggles and percentages are editable later on the Guardrails screen.

`GuytonKlingerGuardrails.evaluate` checks in this order:

1. **Capital preservation** (if enabled): CWR ≥ upper → `.capitalPreservationTriggered`.
2. **Caution** (if capital preservation enabled): CWR ≥ target + (upper − target) / 2 → `.caution`.
3. **Prosperity** (if enabled): CWR ≤ lower → `.prosperityAllowed`.
4. Otherwise `.safeCorridor`.

The profile also stores `capitalPreservationCutPercent` and `prosperityRaisePercent` (default 10%) and an inflation-skip rule. These drive the text on the Guardrails screen only; nothing applies a cut, raise or skip to the spending baseline. The inflation-skip rule's trigger is a manual toggle (`isPriorYearReturnNegative`), not a computed return.

## Instruments

`InstrumentCategory` covers:

- **US**: stocks and ETFs, 401(k)/403(b), Traditional IRA, Roth IRA, Treasury bills.
- **India**: direct mutual funds, NSE/BSE equity, PPF, EPF, NPS, SGB, fixed deposits.
- **Global and other**: cash and money market, UCITS ETFs, real estate, precious metals, crypto, other.

`FixedIncomeType` carries default rates (PPF 7.10%, EPF 8.25%, NPS 9.50%, SGB 2.50%, FD 7.00%, US T-bill 5.25%) and default tiers. No accrual or maturity logic uses them yet.

Real estate is an account with category `.realEstate`, Tier 3 by default, whose balance is market value minus mortgage. It counts toward total and locked net worth but not liquid net worth.

## Transfer matching and monthly spend

`TransferMatcher.classify` looks at every imported bank row across all accounts and gives each a `CashflowRole`.

- **Own transfer pairs**: a debit in one account and a credit in another, same currency, identical amount, dates within 3 days. A shared bank reference (10+ digit UPI RRN or IMPS ref, or a long UTR) always pairs. Without one, both legs must look like bank transfers (not card bills, ATM, dividends, interest or portfolio flows) and either a self hint (the profile name) appears in a narration or the amount is at least 10,000. Best pairs win: reference match, then fewest days apart, then credit after debit. One-to-one.
- **Unpaired credits**, first rule that applies: interest words → `interest`; dividend/IDCW words → `dividend`; ACH/NACH/ECS/CMS credit without redemption words → `dividend` (AMCs pay IDCW and companies pay dividends this way); broker, AMC/RTA, FD maturity or redemption words, or a user portfolio hint → `portfolioWithdrawal`; self hint or "own a/c" style words → `ownTransfer` (flagged unmatched); else `otherInflow`.
- **Unpaired debits**: broker, AMC, SIP or FD/RD creation → `investment`; self hint or self-transfer words → `ownTransfer` (unmatched); else `spend`.

`MonthlyCashflowCalculator.cashflow` per account and month: spend = opening + inflows − closing − (own transfers out + investments out). Inflows use the statement's stated credit total when given. Transfers cancel: the receiving account's inflow is offset by its higher closing balance, and the sender removes the debit as non-spend. Debits the parser missed still land in spend. Without both balances it falls back to the sum of `spend` rows.

In the app, `AppStore.reconcileCashflow` runs after every bank statement import: paired debits become excluded `selfTransfer` rows (that statement's spend records are rebuilt), and every `portfolioWithdrawal` credit becomes a ledger record with `sourceKind == .portfolioWithdrawal`. Spend metrics (CWR, YTD burn, this month, spending patterns) read `spendWithdrawals`, which leaves those records out.

Monthly check-in (`StatementCheckIn`): a check-in asks for last calendar month's statements, since a month's statement only exists after it ends. A statement's month is the month holding the midpoint of its transaction dates (so a 7 Nov – 6 Dec cycle is November). An account counts as done when it has a statement for the due month or later. Parsers pass dates through `StatementDate`, which moves two-digit years ("15-11-26" read as 26 AD) into 2000–2099; `AppStore` repairs such dates in saved imports on load.

## Statement sources

Deterministic parsers, each with unit tests:

| Source | Format | Parser |
| --- | --- | --- |
| CAMS / KFintech CAS | PDF (password optional) | `CAMSCASPDFParser` |
| INDmoney holdings | PDF, CSV | `INDmoneyPDFParser`, `INDmoneyCSVParser` |
| Zerodha holdings | CSV | `ZerodhaCSVParser` |
| Charles Schwab positions | CSV | `CharlesSchwabCSVParser` |
| Merrill Lynch holdings | CSV | `MerrillLynchCSVParser` |
| Any spreadsheet | XLSX (first sheet) | `XLSXParser` then router |
| Unknown CSV | CSV/TXT | Router generic rows, currency from active currencies |

`AMFIQuoteService.parseAMFIText` parses AMFI's semicolon-delimited NAV file into records by scheme code. It does not fetch the file and nothing in the app calls it.

## Not modelled yet

Taxes (LTCG/STCG, TDS, US withholding under DTAA, pre-59½ penalties and exceptions), differential inflation and FX drift between home and foreign assets, valuation-based SWR adjustment, and Monte Carlo or historical backtests. These are tracked in [ROADMAP.md](ROADMAP.md).
