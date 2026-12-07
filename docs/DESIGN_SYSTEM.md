# Firred design system

Native macOS first. Firred follows Apple's Human Interface Guidelines and the macOS 26/27 (Liquid Glass) conventions by using system components, then adds a thin layer of its own for status and account categories. Mockups: [Firred redesign mockups](https://claude.ai/artifact/VLvZ6kCUZWmkf2Dfwe7ojj).

## Principles

- **Plain words first.** Say "withdrawal rate", "Ready now", "Cut back". Finance terms (CWR, SWR, Guyton-Klinger, liquidity tier) go in an `InfoButton` tooltip or small print, never as the main label.
- **One figure per screen gets to be big.** Everything else is body text or a `StatTile`.
- **Status is a word plus a colour**, never colour alone (`StatusBadge`).
- **No clutter.** No 3D shadows, gradients, all-caps monospace labels or decorative badges.

## Window structure

| Part | Implementation |
| --- | --- |
| Sidebar | `NavigationSplitView` + `List(selection:)` with `.listStyle(.sidebar)`. Sections come from `AppSection.visible`. Profile and "Stored only on this Mac" are pinned to the bottom. |
| Title | `.navigationTitle` and `.navigationSubtitle` (one sentence saying what the screen is for). Screens do not draw their own page header. |
| Page actions | `.toolbar` items on the screen (e.g. Add Account, Log Withdrawal). Global items: currency picker, Hide Amounts (⇧⌘P), Ask Gemma. |
| Settings | `Settings` scene (⌘,), `TabView` of grouped `Form`s. Not a sidebar page. |
| Copilot | `.inspector`. |
| Sheets and forms | `Form` with `.formStyle(.grouped)`. |

## Tokens

- **Type:** system font (SF Pro). Body 13pt (`.body`), secondary `.subheadline`/`.footnote` in `.secondary`, section titles `.headline`, tile values `.title2.bold()`, the one hero figure `.system(size: 48, weight: .bold, design: .rounded)`. Always `.monospacedDigit()` on numbers.
- **Colour:** semantic system colours only (`.primary`, `.secondary`, `.accentColor`, `controlBackgroundColor`, `separatorColor`). Status: `StatusTone` (`.green`, `.orange`, `.red`). Asset groups: `AssetGroup.tint`.
- **Spacing:** `FirredSpacing` (4, 8, 12, 16, 24, 32). Screen padding 28, content max width 1040.
- **Shape:** cards 12pt continuous corners with a hairline separator border (`.firredCard()`).

## Components (`Sources/FirredApp/DesignSystem/FirredComponents.swift`)

| Component | Use |
| --- | --- |
| `.firredCard(padding:)` | The only card style. |
| `.firredPage()` | Padding and max width for a screen's scroll content. |
| `StatusBadge(_:systemImage:tone:)` | Status capsule: On track, Cut back, Installed. |
| `InfoButton(_:)` | ⓘ with a popover that explains a term. |
| `StatTile` | Label, value, optional progress and caption in a card. |
| `SectionHeader` | Section title, optional subtitle and trailing control. |
| `AssetGroupIcon` | Tinted SF Symbol tile for an `AssetGroup` (Cash, Mutual Funds, Stocks & ETFs, Retirement, Fixed Income, Real Estate, Gold & Others). |
| `AvailabilityChip` | "Ready now", "1–3 days", "Locked" from `LiquidityTier`. |

For empty states use the system `ContentUnavailableView`.

## History

The earlier tactile theme (`TactileTheme`, `ThemeTokens`, 3D card shadows, gradients, `Color(hex:)`) has been removed. Do not reintroduce hardcoded hex colours; use semantic colours, `StatusTone` or `AssetGroup.tint`.
