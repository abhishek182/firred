# Firred Onboarding — Design Document

Oct 29, 2026 · @Abhishek

Designs the three-step first-launch wizard for Firred. Supersedes `docs/ONBOARDING_MOCKUP.md`.

## Overview and open question

A non-skippable 880 × 640 sheet gated on `hasCompletedOnboarding`, in the Tactile theme: (1) Profile and currencies, (2) Spending and longevity, (3) Statement import. Everything runs on-device; no network calls.

**Open question to resolve before building:** does "Embedded Gemma" mean a generative Gemma (Gemma 2 2B per `DESIGN_DOC.md`, or Gemma 4 E2B; roughly 1.5–3 GB at Q4) or EmbeddingGemma (308M params, under 200 MB, embeddings only)? This design assumes generative, because only a generative model can map unfamiliar columns to a schema. If it is EmbeddingGemma, Gemma's role shrinks to nearest-neighbour classification of instrument names, and the generic-CSV fallback becomes the main path.

Principle: deterministic parsers first; Gemma only maps columns and categories into a strict JSON schema and never invents numbers; anything below the confidence threshold lands in `InstrumentCategory.other` or the review queue.

## Step 1 — Profile and currencies

Collects who the user is and which currencies their investments are held in; the currencies also bias parser routing in step 3.

| Field | Input | Maps to |
| --- | --- | --- |
| Name | Text, required | `UserProfile.name` |
| Age | Stepper, 18–80 | `currentAge` |
| Home country | Picker over `CountryJurisdiction` | `homeCountry`; auto-sets `baseCurrency` |
| Investment currencies | Multi-select chips (INR, USD, EUR, GBP, SGD) | `activeJurisdictions` |

Picking a home country pre-selects its currency chip; the user can add more (for example INR home plus a USD brokerage).

## Step 2 — Spending and longevity

The user enters annual spending and how many years assets must last; both feed the SWR gauge and guardrails from day one.

| Field | Input | Maps to |
| --- | --- | --- |
| Annual expenses | Decimal, in base currency | `monthlyBaselineExpenseNative` = annual ÷ 12 |
| Years assets must last | Stepper, 10–70 | `lifeExpectancyAge` = age + years |
| Target SWR (Advanced) | Default 3.5% | `targetSWRPercent` |
| Cash cushion (Advanced) | Default 24 months | `cashCushionTargetMonths` |

The UI shows live previews ("≈ monthly" and "until age N"). The annual-to-monthly conversion is needed because `AppStore` and `SWRCalculator` work from the monthly figure.

## Step 3 — Import statements

Three sub-phases: drop zone, extraction progress, review.

1. **Drop zone.** Accepts PDF, CSV, XLSX and TXT by drag or file picker. Each file shows as a chip with a detected-type badge; an inline password field appears for locked PDFs (CAMS). "Skip for now" completes onboarding with no accounts.
2. **Extraction.** For each file: Stage 1 runs `StatementParserRouter` (CAMS, Zerodha, Schwab, Merrill, INDmoney, plus the new XLSX path) at confidence 1.0. If the format is unknown or the parse is partial, Stage 2 sends the text to Gemma, which returns schema-locked JSON with a per-holding confidence. Stage 3 applies thresholds: 0.70 or above is auto-accepted; 0.30–0.70 goes to the review queue; below 0.30 is accepted as `.other` silently.
3. **Review.** A table of Instrument, Source file, Gemma's guess, Confidence and a category picker over `InstrumentCategory`, with "Looks right" and "Keep as Other" bulk actions.

## XLSX parser

`StatementParserRouter` currently handles only pdf, csv and txt. Add a dependency-free `XLSXParser.parseFirstSheet(at:) -> [[String]]` that unzips the workbook, reads `xl/sharedStrings.xml` and `xl/worksheets/sheet1.xml` with `XMLParser`, and resolves shared-string, inline-string and numeric cells. The router's CSV logic is refactored into `parseCSVLikeRows([[String]])` so XLSX reuses the same header sniffing and fallback. Also fix `parseGenericCSV`, which hardcodes USD / US equity: thread `activeCurrencies` through `parseFile` and infer currency from it.

## Gemma extraction protocol

In `FirredCore`, a `GemmaStatementExtractor` protocol with `extractAccounts(from:currencies:) async throws -> [GemmaExtractedAccount]`. Each `GemmaExtractedHolding` carries symbol, name, quantity, value, currency, suggested category, confidence and source row. The MLX-backed implementation lives in `FirredApp` and uses constrained JSON-schema generation (`MLXGuidedGeneration`; Gemma support there is unconfirmed and needs a spike). `GemmaContextBuilder` gains `buildStatementExtractionPrompt`, which instructs the model to copy numbers verbatim and lower confidence when unsure.

Safeguards: a validator cross-checks parsed totals against statement totals where present; `ParsedAccount` gains `confidence: Double = 1.0`; the prompt is truncated to a safe length per chunk. Privacy: all inference is in-process and PDF passwords live in memory only during parsing.

## Data model and AppStore changes

`UserProfile` needs no new fields. An ephemeral `OnboardingDraft` holds wizard input and produces the profile via `toUserProfile()`; an `@Observable OnboardingStore` runs the step state machine and extraction, and is discarded on completion.

`AppStore` currently initialises from `SampleData` and has no mutators. Add `completeOnboarding(profile:importedAccounts:)`, `addAccount(_:)`, `updateProfile(_:)` and a stub `persist()` (real persistence moves to SwiftData in a later phase). `AccountsView` must be rewired to read `store.accounts` instead of hardcoded rows.

## Launch gate and file inventory

`FirredApp.swift` presents `OnboardingWizardView` as a non-dismissable sheet over `MainWindowView` while `store.profile.hasCompletedOnboarding` is false.

| New file (under `Sources/`) | Purpose |
| --- | --- |
| `FirredApp/Views/Onboarding/` (Wizard, Store, Draft, Step1–3, DropZone, ExtractionProgress, ReviewTable, ReviewItem, StepHeader, CurrencyChipGrid) | Wizard UI and state |
| `FirredCore/Services/AI/GemmaStatementExtractor.swift` | Protocol and result types |
| `FirredApp/Services/AI/GemmaStatementExtractorImpl.swift` | MLX implementation |
| `FirredCore/Services/Parsers/XLSXParser.swift` | XLSX reader |

Modified: `FirredApp.swift`, `AppStore.swift`, `StatementModels.swift`, `StatementParserRouter.swift`, `GemmaContextBuilder.swift`, `AccountsView.swift`.

## Tests

Per project rules, every parser and calculation gets unit tests and `swift test` must pass.

- **Onboarding mapping:** 1,800,000 annual becomes 150,000 monthly; age 40 plus 47 years gives `lifeExpectancyAge` 87; country change syncs base currency; step validation gates.
- **XLSX:** fixture workbook yields consistent rows; router parses it into accounts.
- **Gemma pipeline with a mock extractor:** confidence 0.92 is auto-accepted; 0.28 is queued or bucketed as Other; extracted values must equal the source text (golden-file check against statement totals).
- **Generic CSV:** non-USD active currency is respected instead of the USD default.
