# Firred Roadmap

What exists, what is missing, and a suggested order. Status reflects `main` as of December 2026.

## Done

- **Core engine**: models, `SWRCalculator`, `GuytonKlingerGuardrails`, `CashCushionRunway`, `CurrencyConverter`, with unit tests.
- **Onboarding**: three-step wizard with deterministic parsers, confidence thresholds and review table.
- **Statement parsers**: CAMS CAS PDF, INDmoney PDF/CSV, Zerodha, Schwab, Merrill, XLSX, generic CSV.
- **Cockpit**: CWR hero with guardrail status and safe-to-spend this month, spending this year, cash runway. Allocation summary lives in Accounts.
- **Accounts**: add, edit, delete with manual balances; real estate as an asset class.
- **Withdrawal ledger**: add, edit, delete.
- **Transfer matching**: own transfers paired across bank statements, credits tagged as portfolio withdrawal, dividend, interest or other; portfolio withdrawals logged to the ledger apart from spend. See [FINANCIAL_ENGINE.md](FINANCIAL_ENGINE.md#transfer-matching-and-monthly-spend).
- **Guardrails**: live status with editable bands, rule toggles and percentages.
- **Persistence**: one AES-GCM encrypted file with a Keychain-held key, schema version, migration from the old plain JSON files, passphrase-encrypted backup and restore in Settings.
- **Theme**: light, dark and system, synced to `NSApp.appearance`.

## Gaps

Ordered roughly by how much they affect the numbers the user sees.

### 1. Correctness of existing metrics

Done: YTD burn covers the current calendar year at entry-time FX, net worth works in any base currency, and `Account.isLiquidForFIRE` drives liquid net worth and cash runway. See [FINANCIAL_ENGINE.md](FINANCIAL_ENGINE.md#metrics-as-implemented).

- The toolbar and Settings currency pickers only offer INR and USD, so a EUR, GBP or SGD base can't be picked there once the user has switched away.
- Past spend uses the rate at entry; use the transaction date's rate once there is a historical FX source.

### 2. Persistence

Done, see [ARCHITECTURE.md](ARCHITECTURE.md#persistence). Encrypted JSON was chosen over SwiftData because SwiftData has no built-in encryption and the value-type models would need a mapping layer. Remaining:

- Sign the app with a stable identity. macOS ties Keychain access to the code signature, so each unsigned rebuild asks for access again. A signed app could also use the data protection Keychain.
- Optional Touch ID or password lock when the app opens.

### 3. Prices and FX

- `refreshQuotes()` is a stub. Wire `AMFIQuoteService` to fetch AMFI's NAV file and update Indian MF holdings by scheme code.
- Add sources for US tickers and FX rates, with a local cache and `lastPriceUpdate` per holding.
- Replace hardcoded FX defaults with cached rates and show their date.
- Only public market data goes out; no portfolio data in requests.

### 4. Ongoing imports

- Statement import exists only inside onboarding. Add an "Import statement" action that merges into existing accounts (match by institution and account, update holdings, flag removals).
- Bank statement and spending import is in progress on `feature/savings-cashflow-statement-parser`.
- Transfer matching: HDFC rows are wrong (PDFKit column order), so transfers to or from HDFC don't pair yet.
- Decide whether CWR should use trailing portfolio withdrawals instead of spend records. Lumpy flows (one FD maturity) make a partial-year annualisation misleading.
- Settings UI for portfolio hints (bond issuers, P2P platforms) and extra self hints; today only the profile name is a self hint.
- Credit card statements, so the swipe-to-bill gap is covered.

### 5. Guardrail actions

- Apply the capital preservation cut and prosperity raise to the spending baseline, with history.
- Compute prior-year portfolio return from snapshots so the inflation-skip rule triggers on data, not a toggle.
- Annual inflation adjustment of the baseline using `homeCountryInflationPercent`.
- Requires periodic net worth snapshots, which do not exist yet.

### 6. Simulations

`SimulationsView` is a static mockup.

- Monte Carlo engine in FirredCore: configurable return and inflation assumptions per asset class and jurisdiction, guardrail-aware spending, horizon from profile; report success rate and percentile paths. Deterministic seed for tests.
- Historical replays (1929, 1973, 2000, 2008, plus Indian market episodes) need bundled return series.
- Run off the main actor; show progress.

### 7. On-device Gemma

- Verify extraction quality on real statements. On a synthetic HDFC statement Gemma 2 2B dropped a row and shifted amounts between rows; the balance reconciliation check catches this for bank statements. Holdings extraction has no equivalent check yet (compare against statement totals).
- Consider a stronger small model (e.g. Gemma 3) or constrained JSON decoding if row accuracy stays poor.
- Copilot: wire `GemmaContextBuilder.buildDecumulationPrompt` to the drawer with streaming output; remove the canned text.
- Model download and status UI in Settings instead of the shell script.

### 8. Tax and cross-border modelling

Not started: LTCG/STCG and TDS for India, US dividend withholding under DTAA, pre-59½ penalties and exceptions (Rule of 55, 72(t), Roth ladder), after-tax withdrawal planning, differential inflation and FX drift.

### 9. Fixed income

`FixedIncomeEntry` has types, default rates and tiers but no UI or accrual. Add entry and edit, interest accrual, maturity dates, and lock-in tracking (PPF partial withdrawal window, NPS Tier 1 until 60).

## Platform

macOS 14+ only. iOS and cross-device sync are out of scope until persistence and encryption are settled; any sync must stay end-to-end encrypted with no Firred server.
