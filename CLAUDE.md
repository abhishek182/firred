# CLAUDE.md

Firred: native macOS (14+) decumulation cockpit for FIRE retirees. Local-first, zero telemetry. Domain rules and product spec live in [GEMINI.md](GEMINI.md); this file is the working guide for the codebase.

## Build, run, test

```bash
swift build                      # all targets
swift run FirredApp              # launch the macOS app
swift run FirredCLI [files...]   # run statement parsers on files (defaults to samples/*)
swift test                       # FirredCoreTests
swift test --filter GuytonKlingerTests
scripts/setup_gemma_model.sh     # download Gemma 2 2B 4-bit (MLX) to ~/Library/Application Support/Firred/Models
scripts/setup_gemma_model.sh --bundle   # …or into Sources/FirredApp/Resources/Models (gitignored)
```

SPM only, no Xcode project. If the build fails with `unable to resolve module dependency` (`_NumericsShims`, `cLogSupport`), `.build` is stale from a branch that linked MLX: `rm -rf .build` and rebuild. `samples/` is gitignored and holds real statements: never commit or print their contents.

## Targets

- **FirredCore** (library, no UI, no third-party deps): models, calculations, parsers, quote services, Gemma prompt/JSON helpers. Everything testable lives here.
  - `Models/` value types (`UserProfile`, `Account`, `Holding`, `WithdrawalRecord`, `RealEstateAsset`, `FixedIncomeEntry`, `PortfolioSummary`, enums for currency, jurisdiction, liquidity tier, instrument category). `SampleData` is for previews and tests only.
  - `Calculations/` `SWRCalculator`, `GuytonKlingerGuardrails`, `CashCushionRunway`, `CurrencyConverter`.
  - `Services/Parsers/` broker statement parsers (Zerodha, INDmoney CSV/PDF, Schwab, Merrill CSV, CAMS CAS PDF, XLSX) behind `StatementParserRouter`.
  - `Services/AMFIQuoteService` AMFI NAV fetch/parse. `Services/AI/` extractor protocol.
  - `AI/` `GemmaContextBuilder` (prompt) and `GemmaStatementJSONParser` (model output to accounts).
  - `Persistence/FirredModelContainer` SwiftData container with an empty schema; not used by the app yet.
- **FirredApp** (executable, SwiftUI): `AppStore` (`@Observable @MainActor`, single source of truth, persists JSON), `Views/<Screen>/`, `DesignSystem/` (tactile theme, gradients, `CurrencyFormatter`), `Services/AI/` (MLX model loading and extraction).
- **FirredCLI**: parser smoke test over sample files.
- **FirredCoreTests**: XCTest.

## Current state (keep in mind before claiming a feature works)

- Persistence: `AppStore` writes `profile.json`, `accounts.json`, `withdrawals.json` to `~/Library/Application Support/Firred/`. Theme and onboarding flag are in `UserDefaults`. Not encrypted, not SwiftData.
- `AppStore.refreshQuotes()` is a stub (sleeps, updates the timestamp). `CurrencyConverter` defaults are hardcoded FX rates. `AMFIQuoteService` exists but is not wired into the app.
- Simulations screen is a static mockup; there is no Monte Carlo engine.
- Gemma code is guarded by `#if canImport(MLXLMCommon) && canImport(MLXLLM)`. On `main`, `FirredApp` does not list the MLX products in `Package.swift`, so the MLX path compiles out and extraction uses the heuristic fallback. The Copilot drawer shows canned text with no inference behind it.

## Conventions

- Money is `Decimal`, never `Double`/`Float`. `Double` only for display percentages and chart values.
- Aggregate metrics (net worth, CWR, runway) are computed in the profile's base currency (INR or USD) via `CurrencyConverter`.
- Swift 6 strict concurrency: core types are `Sendable` value types; UI state is `@MainActor`.
- New calculation, converter or parser logic goes in FirredCore with tests in `Tests/FirredCoreTests/`. `swift test` must pass.
- Nothing financial leaves the device: no analytics, no aggregator APIs, no cloud inference. Network is limited to public quote/NAV/FX sources and model download.
- Views read and mutate state through `AppStore` methods (`addAccount`, `updateWithdrawal`, …), which call `persist()`.
- Branches `feature/…` or `fix/…`; conventional commits (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`).

## Docs

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): how it is built.
- [docs/FINANCIAL_ENGINE.md](docs/FINANCIAL_ENGINE.md): formulas and domain rules as implemented.
- [docs/ROADMAP.md](docs/ROADMAP.md): gaps and next steps.

Code is the source of truth. When a change alters behaviour these docs describe, update them in the same commit.
