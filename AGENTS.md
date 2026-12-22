# AGENTS Instructions: Firred Project Guidelines

Refer to [GEMINI.md](file:///Users/abhishek/workspace/firred/GEMINI.md) for full project rules, multi-jurisdiction financial specifications, engineering standards, and coding conventions.

## Quick Summary
- **Context**: Abhishek, FIRE at age 37, 50–60+ year decumulation horizon.
- **Base Currency & Home Country**: India (`INR` / `₹`) or US (`USD` / `$`).
- **Instruments**: Native support for US (ETFs/401k/IRAs) and India (AMFI Direct MFs, PPF, EPF, NPS, SGB) plus Global (UCITS ETFs).
- **Core Guardrails**: Guyton-Klinger dynamic rules (3.0%–3.5% baseline SWR) and 24–36 month cash cushion.
- **Tech Stack**: Swift 6.4, macOS 14/15, SwiftUI, Swift Charts, CryptoKit (local AES-GCM encrypted store, Keychain key), Apple Silicon MLX / Core ML with Gemma 2 on-device.
- **Privacy**: 100% local-first, zero telemetry, air-gapped financial engine.
