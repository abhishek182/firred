# Firred Architecture

How Firred is built today. For what each number means see [FINANCIAL_ENGINE.md](FINANCIAL_ENGINE.md); for what is missing see [ROADMAP.md](ROADMAP.md). Code is the source of truth; update this file when it changes.

## Package layout

Single Swift package (`Package.swift`, tools 6.0, macOS 14+). No Xcode project.

| Target | Kind | Depends on | Role |
| --- | --- | --- | --- |
| `FirredCore` | library | Foundation, PDFKit, Compression, CryptoKit, CommonCrypto, Security | Models, calculations, parsers, AMFI parsing, Gemma prompt and JSON helpers. No UI. |
| `FirredApp` | executable | FirredCore, SwiftUI, AppKit, MLXLLM, Tokenizers | macOS app: `AppStore`, screens, design system, MLX model loading. |
| `FirredCLI` | executable | FirredCore | Runs `StatementParserRouter` over files and prints what it found. |
| `FirredCoreTests` | XCTest | FirredCore | Tests across calculators, parsers, transfer matching, encrypted storage, real estate, sample data. |

`FirredApp` links `MLXLLM` and `MLXLMCommon` from `mlx-swift-lm`, plus `Tokenizers` from `swift-transformers` for loading the tokenizer from the local model folder (see [On-device AI](#on-device-ai)).

```
Sources/
├── FirredCore/
│   ├── Models/          UserProfile, Account, Holding, WithdrawalRecord, RealEstateAsset,
│   │                    FixedIncomeEntry, PortfolioSummary, CurrencyCode, CountryJurisdiction,
│   │                    LiquidityTier, InstrumentCategory, SampleData
│   ├── Calculations/    SWRCalculator, GuytonKlingerGuardrails, CashCushionRunway, NetWorthCalculator, CurrencyConverter,
│   │                    TransferMatcher, MonthlyCashflowCalculator
│   ├── Services/
│   │   ├── Parsers/     StatementParserRouter, StatementModels, XLSXParser, CAMSCASPDFParser,
│   │   │                INDmoneyPDFParser, INDmoneyCSVParser, ZerodhaCSVParser,
│   │   │                CharlesSchwabCSVParser, MerrillLynchCSVParser
│   │   ├── AI/          GemmaStatementExtractor (protocol + result types)
│   │   └── AMFIQuoteService
│   ├── AI/              GemmaContextBuilder, GemmaStatementJSONParser
│   └── Persistence/     EncryptedDataStore, FirredSnapshot, DataKeyProvider, BackupFile, DataStoreError
├── FirredApp/
│   ├── App/FirredApp.swift
│   ├── AppStore.swift
│   ├── DesignSystem/    FirredComponents (cards, badges, stat tiles, asset group icons), AppTheme, CurrencyFormatter
│   ├── Services/AI/     GemmaModelManager, GemmaStatementExtractorImpl
│   └── Views/           MainWindowView, Sidebar, Cockpit, Accounts, Withdrawals, Guardrails,
│                        Simulations, Settings, Copilot, Onboarding
└── FirredCLI/main.swift
```

## Data model

All models are `Codable`, `Sendable` value types. Money is `Decimal`; rates and percentages are `Double`.

- **`UserProfile`**: name, age, `lifeExpectancyAge` (horizon = difference), `homeCountry`, `baseCurrency`, `activeJurisdictions`, `monthlyBaselineExpenseNative`, SWR target and guardrail bands, rule toggles and cut/raise percentages, cash cushion target months, home inflation, Gemma flags, `hasCompletedOnboarding`.
- **`Account`**: name, institution, jurisdiction, native currency, `primaryCategory`, `liquidityTier`, `isLiquidForFIRE`, `holdings`, optional `manualBalanceNative`, optional `realEstateDetails`. `totalBalanceNative` is the manual balance if set, else the sum of holdings. Real estate accounts store net equity as the manual balance.
- **`Holding`**: symbol, name, jurisdiction, currency, category, quantity, average cost, current price, `lastPriceUpdate`; derives market value, cost basis, unrealized gain.
- **`RealEstateAsset` / `RealEstateDetails`**: property type, location, market value, mortgage, optional purchase price and rent; derives net equity, LTV, gross yield. Stored on an `Account` with category `.realEstate`.
- **`WithdrawalRecord`**: date, native amount and currency, base-currency amount fixed at entry with its `recordedBaseCurrency`, source account (id, name, jurisdiction), `ExpenseType` (essential, discretionary, one-off capital), category, notes.
- **`FixedIncomeEntry`**: PPF, EPF, NPS T1/T2, SGB, FD, US T-bill with default tier, category and rate. Used by models and tests; no screen creates them yet.
- Enums: `CurrencyCode` (INR, USD, EUR, GBP, SGD), `CountryJurisdiction` (US, IN, UK, EU, SG, Global), `LiquidityTier` (0–3), `InstrumentCategory` (US, India, global and other categories).

## App state: `AppStore`

`@Observable @MainActor final class AppStore`, injected with `.environment(store)` from `FirredApp`. It is the only owner of app state.

- **State**: `profile`, `accounts`, `withdrawals`, `converter`, `baseCurrency`, `selectedTab`, privacy mask, copilot drawer flag, theme, quote refresh flags.
- **Derived metrics** (computed properties, recalculated on read): net worth in base currency; liquid vs locked net worth; domestic vs offshore split; per-tier balances; monthly and annual baseline spending; CWR; safe spending limit; bucket 1 cash; runway months; YTD burn; remaining cushion; guardrail status; allocation slices. Formulas are in [FINANCIAL_ENGINE.md](FINANCIAL_ENGINE.md).
- **Mutations**: `completeOnboarding`, `add/update/deleteAccount`, `add/update/deleteHolding`, `add/update/deleteWithdrawal`, `updateProfile`, `setBaseCurrency`, `togglePrivacy`, `cycleTheme`, `resetAllData`. Each data mutation calls `persist()`.
- **Persistence**: `persist()` saves a `FirredSnapshot` through `EncryptedDataStore`; `init()` loads it. If there is no data or onboarding is incomplete it starts empty. If data exists but can't be opened, `storageProblem` is set, `DataRecoveryView` replaces the main window and nothing is saved. Failed saves show an alert. The theme and an onboarding flag go to `UserDefaults`. See [Persistence](#persistence).
- **Quotes**: `refreshQuotes()` only waits one second and updates `lastQuoteRefreshDate`. Holding prices change only through import or manual edit.
- `init(profile:accounts:withdrawals:converter:)` with explicit values never reads or writes disk, for previews and tests.

## Screens

`FirredApp` opens one `WindowGroup` (unified toolbar, min 900 × 640) with `MainWindowView`, a `Settings` scene (⌘,) with `SettingsView`, and presents `OnboardingWizardView` as a non-dismissable sheet while `profile.hasCompletedOnboarding` is false. `MainWindowView` is a `NavigationSplitView`: a source-list `SidebarView` driven by `AppSection` (raw values match `AppStore.selectedTab`), and a detail column whose title and subtitle sit in the window toolbar with the currency picker, privacy toggle (⇧⌘P), Ask Gemma toggle and, on Accounts, Refresh Prices. The Copilot is an `.inspector`.

| Sidebar item | View | What works |
| --- | --- | --- |
| Overview | `CockpitView` | Hero card: plain-language guardrail status, withdrawal rate with help tooltip, three-zone corridor (room to spend more / safe range / cut back) with a marker, and what is left to spend this month. Tiles: net worth (opens Accounts), spent this year vs planned (opens Spending), cash runway vs target. Monthly check-in banner when due. Built from `FirredComponents`; all live from `AppStore`. |
| Accounts | `AccountsView` | Summary card: net worth (home vs abroad), usable within a few days, locked or slow to sell, and an allocation bar by category. Accounts grouped into collapsible `AssetGroup` categories (Cash & Savings, Mutual Funds, Stocks & ETFs, Fixed Income, Retirement, Gold & Others, Real Estate) via `AssetGroupSummary`, each with icon, share and subtotal; rows show an availability chip and an actions menu. Add (account or property) in the toolbar; empty state via `ContentUnavailableView`. Add, edit, delete accounts with manual balance; add and edit real estate. |
| Spending | `WithdrawalsView` | Tiles: spent this year vs safe annual limit, this month vs budget, withdrawal rate. Monthly statement check-in per savings account. Withdrawals / Patterns segmented view: withdrawal list (edit and delete via menu, context menu or double-click; statement-derived portfolio withdrawals are locked) and `SpendingPatternsView`. Import Bank Statement and Log Withdrawal in the toolbar. |
| Guardrails | `GuardrailsView` | Status card (plain status, one-sentence explanation, three-zone corridor). Your plan: target rate and both guardrails as steppers, plus a ±20% shortcut. Rules in plain language (cut back when spending runs high, spend more after strong years, skip the inflation raise after a losing year), each with on/off switch, state badge, its setting and the Guyton-Klinger rule name in small print. Reset to Defaults in the toolbar. Inflation-skip status reads a manual `isPriorYearReturnNegative` flag. |
| (hidden) | `SimulationsView` | Static mockup, not in the sidebar until a Monte Carlo engine exists (`AppSection.visible`). |

`SettingsView` (Settings window) has General (appearance, main currency, monthly reminder), Profile (name, ages, home country), On-device AI (Gemma toggle, model status) and Data (storage folder, export and restore backup, delete all data) tabs, each a grouped `Form`.

Every screen uses native controls plus the shared components in `FirredComponents.swift`; see [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md). `AppStore.applyAppearance()` syncs `NSApp.appearance` with the chosen theme.

## Persistence

All data lives in `~/Library/Application Support/Firred/firred.data`: an 8-byte header (`FIRRED01`, authenticated), then AES-256-GCM over a JSON `SnapshotDocument` (schema version, save date, `FirredSnapshot`). Every save rewrites the file atomically, then reads it back and decrypts it to check.

- **Key**: random 256-bit key in the login Keychain (`KeychainKeyProvider`, service `app.firred.datastore`). A missing key is never silently replaced while a data file exists. An unsigned or ad-hoc signed build gets a new code signature on every rebuild, so macOS asks for Keychain access again.
- **Migration**: when only the old plain files exist (`profile`, `accounts`, `withdrawals`, `bank_transactions`, `statement_imports` `.json`), they are read, encrypted, checked and then deleted. If one can't be read, nothing changes and the recovery screen names it. Plain files that differ from an existing encrypted file are kept and flagged in Settings. Deleting does not reach older copies in Time Machine or APFS snapshots.
- **Schema version**: `SnapshotDocument.currentSchemaVersion`. New fields with a default need no bump; anything that converts old data bumps it and adds a case to `SnapshotDocument.decode`. Files from a newer version are refused.
- **Backups**: `BackupFile` (`.firredbackup`) encrypts the same document with a passphrase (PBKDF2-SHA256, 600,000 rounds, random salt), so it opens on another Mac. Restoring replaces everything. A lost Keychain key can only be recovered from a backup.
- **Recovery**: restoring or starting over from the recovery screen renames the unreadable file to `firred.data.unreadable-…`. Delete All Data removes the data file, those copies, old plain files and the key.

## Onboarding and statement import

Three steps in `OnboardingWizardView`, state in `OnboardingStore` (`@Observable`), wizard input in `OnboardingDraft`:

1. **Profile and currencies**: name, age, home country (sets base currency), investment currencies (sets `activeJurisdictions`).
2. **Spending and longevity**: annual expenses (stored as monthly = annual / 12), years assets must last (`lifeExpectancyAge` = age + years), advanced target SWR and cushion months.
3. **Import statements**: drop zone, extraction, review.

Import pipeline per file (`OnboardingStore.runExtraction`):

1. Files are copied to a staging directory. Locked PDFs get an inline password field; the password is held in memory only.
2. **Stage 1, deterministic**: `StatementParserRouter.parseFile` routes by extension. PDF: extract text, INDmoney PDF if it matches, else CAMS CAS. CSV/TXT: sniff headers for Zerodha, INDmoney, Schwab, Merrill, else generic rows. XLSX: `XLSXParser` (dependency-free unzip + `XMLParser`) feeds the same CSV-like path. Generic rows infer currency from `activeCurrencies`.
3. **Stage 2, AI fallback**: for unknown or partial results, text goes to a `GemmaStatementExtractor`, which returns accounts with per-holding confidence.
4. **Stage 3, thresholds**: confidence ≥ 0.70 is accepted, 0.30–0.70 goes to the review table, below 0.30 is accepted as `.other`.
5. **Review**: table with category pickers and bulk "Looks right" / "Keep as Other". `finishOnboarding` builds the profile, calls `AppStore.completeOnboarding`, and clears staging. "Skip for now" completes with no accounts.

After onboarding there is no import entry point; accounts are maintained by hand on the Accounts screen.

## On-device AI

- `GemmaModelManager` (FirredApp) finds weights in the app bundle `Resources/Models/gemma-2-2b-it-4bit` or `~/Library/Application Support/Firred/Models/gemma-2-2b-it-4bit` (`scripts/setup_gemma_model.sh` downloads them from the `mlx-community` Hugging Face repo) and loads them with MLX via `LLMModelFactory` and a local `TokenizerLoader` (`LocalTokenizerLoader`, swift-transformers). Nothing is downloaded at load time. `<end_of_turn>` is registered as an extra EOS token.
- `GemmaModelManager.generate(prompt:maxTokens:)` wraps the prompt as a single user turn (the tokenizer's chat template adds Gemma's markers), runs greedy decoding through `ModelContainer.generate`, and returns the streamed text.
- `GemmaStatementExtractorImpl` builds the prompt with `GemmaContextBuilder.buildStatementExtractionPrompt` and parses output with `GemmaStatementJSONParser` (pulls the JSON block, drops `//` comment lines and trailing commas, maps categories and currencies). On any MLX error it falls back to a heuristic extractor.
- `GemmaBankStatementExtractorImpl` does the same for savings/checking statements, chunked at 4,500 characters. It then runs `BankStatementHeuristicParser` on the same text and returns `BankStatementExtractionResult.merged(ai:heuristic:sourceText:)`: AI numbers that do not appear in the statement text are dropped (the model tends to copy example values), label-based heuristic balances win over AI balances, and AI rows are kept unless they fail to reconcile (opening + credits − debits = closing, ±1) and the heuristic rows do. Prompt schemas use `<placeholders>`, not sample values, for the same reason.
- `BankStatementHeuristicParser` reads balances from labels ("Opening Balance", "Your Closing Balance on…", a `<date> B/F <balance>` row) and treats `Total:` and closing-balance lines as the end of a table. Row amount is the last non-zero column before the running balance. It also reads the statement's own debit/credit totals ("Total Withdrawals : X Total Deposits: Y", or HDFC's stacked "Debit Amount / Credit Amount" summary) and keeps them only if opening + credits − debits = closing. `totalOutflowNative` uses those totals, then reconciling rows. The import sheet shows it as Total Outflow and warns when rows don't reconcile.
- Known gap: HDFC PDFs extract column-by-column with PDFKit's `page.string`, so HDFC rows are wrong; balances and summary totals are right. Fix needs position-aware extraction.
- All MLX code sits behind `#if canImport(MLXLMCommon) && canImport(MLXLLM)`, which is true with the current `Package.swift`.
- `GemmaContextBuilder.buildDecumulationPrompt` exists but nothing calls it. `GemmaCopilotDrawerView` shows fixed text and an input field that only clears itself.

## CLI

`swift run FirredCLI [paths...]` parses each file with `StatementParserRouter` (currencies INR and USD) and prints format, accounts and holdings. With no arguments it tries files under `samples/`, which is gitignored.

`swift run FirredCLI --cashflow [--self NAME] [--rows] statements...` treats each bank statement as one account, runs `TransferMatcher` across them and prints matched transfers and balance-delta spend per account. `--rows` lists each row with its role; keep that output local.

## Privacy

No analytics or telemetry code. Network access in the codebase today is only the model download script. Statement files and passwords stay local; staging copies are deleted after onboarding, or at the next launch if setup was interrupted. Saved data is encrypted at rest.
