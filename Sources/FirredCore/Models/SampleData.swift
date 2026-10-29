import Foundation

/// Canonical mock data for early retirement decumulation cockpit and previews.
public enum SampleData {
    public static var profile: UserProfile {
        UserProfile(
            name: "Abhishek",
            currentAge: 37,
            lifeExpectancyAge: 95,
            homeCountry: .india,
            baseCurrency: .inr,
            monthlyBaselineExpenseNative: 540_900, // Monthly living expense requirement ~ ₹5.41L
            activeJurisdictions: [.india, .unitedStates],
            hasCompletedOnboarding: true,
            targetSWRPercent: 3.25,
            upperGuardrailPercent: 3.90,
            lowerGuardrailPercent: 2.60,
            cashCushionTargetMonths: 36,
            homeCountryInflationPercent: 6.0,
            isGemmaAIEnabled: true,
            gemmaModelVariant: "gemma-2-2b-it-4bit"
        )
    }

    public static var accounts: [Account] {
        [
            // 1. Bucket 1 Cash / Liquid (SBI Liquid Mutual Fund - Instant T+0)
            Account(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                name: "SBI Liquid Fund Direct Growth",
                institution: "State Bank of India",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .cashSavings,
                liquidityTier: .instant,
                isLiquidForFIRE: true,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "119598",
                        name: "SBI Liquid Fund - Direct Plan - Growth",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .cashSavings,
                        quantity: 38814.12,
                        averageCostBasisNative: 3600.0,
                        currentPriceNative: 3735.75, // Market value = ~₹1,45,00,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 2. Bucket 1 High Yield Savings (HDFC Bank)
            Account(
                id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                name: "HDFC Savings & Sweep FD",
                institution: "HDFC Bank",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .cashSavings,
                liquidityTier: .instant,
                isLiquidForFIRE: true,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "HDFC-CASH",
                        name: "HDFC High-Yield Savings Buffer",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .cashSavings,
                        quantity: 4_000_000,
                        averageCostBasisNative: 1.0,
                        currentPriceNative: 1.0, // ₹40,00,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 3. Indian Direct Mutual Funds (Parag Parikh + UTI Nifty 50) - Liquid (T+2)
            Account(
                id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
                name: "Zerodha Coin Direct MFs",
                institution: "Zerodha",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .inMutualFundDirect,
                liquidityTier: .standardT3,
                isLiquidForFIRE: true,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "122639",
                        name: "Parag Parikh Flexi Cap Fund - Direct - Growth",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .inMutualFundDirect,
                        quantity: 64285.71,
                        averageCostBasisNative: 60.50,
                        currentPriceNative: 70.00, // ₹4,50,00,000
                        lastPriceUpdate: Date()
                    ),
                    Holding(
                        symbolOrIdentifier: "120716",
                        name: "UTI Nifty 50 Index Fund - Direct - Growth",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .inMutualFundDirect,
                        quantity: 193437.5,
                        averageCostBasisNative: 135.0,
                        currentPriceNative: 160.0, // ₹3,09,50,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 4. US Brokerage (Charles Schwab - VTI, QQQ) - Liquid (T+1)
            Account(
                id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
                name: "Charles Schwab Individual Brokerage",
                institution: "Charles Schwab & Co.",
                jurisdiction: .unitedStates,
                nativeCurrency: .usd,
                primaryCategory: .usStockOrETF,
                liquidityTier: .standardT3,
                isLiquidForFIRE: true,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "VTI",
                        name: "Vanguard Total Stock Market ETF",
                        jurisdiction: .unitedStates,
                        nativeCurrency: .usd,
                        category: .usStockOrETF,
                        quantity: 3600,
                        averageCostBasisNative: 210.0,
                        currentPriceNative: 275.0, // $990,000
                        lastPriceUpdate: Date()
                    ),
                    Holding(
                        symbolOrIdentifier: "QQQ",
                        name: "Invesco QQQ Trust ETF",
                        jurisdiction: .unitedStates,
                        nativeCurrency: .usd,
                        category: .usStockOrETF,
                        quantity: 900,
                        averageCostBasisNative: 380.0,
                        currentPriceNative: 481.11, // $433,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 5. Sovereign Gold Bonds (SGB 2028 - RBI) - Liquid (T+2 on exchange)
            Account(
                id: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
                name: "RBI Sovereign Gold Bonds",
                institution: "Reserve Bank of India",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .inSGB,
                liquidityTier: .standardT3,
                isLiquidForFIRE: true,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "SGB2028-V",
                        name: "Sovereign Gold Bond 2.5% 2028 Series",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .inSGB,
                        quantity: 500, // 500 grams
                        averageCostBasisNative: 5100,
                        currentPriceNative: 7250, // ₹36,25,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 6. Indian Public Provident Fund (PPF - SBI) - Strictly Locked (Tier 3)
            Account(
                id: UUID(uuidString: "66666666-6666-6666-6666-666666666666")!,
                name: "SBI Public Provident Fund (PPF)",
                institution: "State Bank of India",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .inPPF,
                liquidityTier: .locked,
                isLiquidForFIRE: false,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "PPF-001",
                        name: "PPF 15-Year EEE Sovereign Reserve",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .inPPF,
                        quantity: 1,
                        averageCostBasisNative: 15_000_000,
                        currentPriceNative: 15_000_000, // ₹1,50,00,000
                        lastPriceUpdate: Date()
                    )
                ]
            ),

            // 7. National Pension System (NPS Tier 1) - Strictly Locked (Tier 3)
            Account(
                id: UUID(uuidString: "77777777-7777-7777-7777-777777777777")!,
                name: "NSDL NPS Tier 1 Pension",
                institution: "PFRDA / NSDL",
                jurisdiction: .india,
                nativeCurrency: .inr,
                primaryCategory: .inNPS,
                liquidityTier: .locked,
                isLiquidForFIRE: false,
                holdings: [
                    Holding(
                        symbolOrIdentifier: "NPS-TIER1",
                        name: "NPS Tier 1 Scheme E+C+G",
                        jurisdiction: .india,
                        nativeCurrency: .inr,
                        category: .inNPS,
                        quantity: 1,
                        averageCostBasisNative: 12_000_000,
                        currentPriceNative: 12_000_000, // ₹1,20,00,000
                        lastPriceUpdate: Date()
                    )
                ]
            )
        ]
    }

    public static var withdrawals: [WithdrawalRecord] {
        [
            WithdrawalRecord(
                id: UUID(uuidString: "aaaaaaaa-1111-1111-1111-111111111111")!,
                date: Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 1)) ?? Date(),
                amountNative: 250_000,
                currency: .inr,
                amountInBaseCurrency: 250_000,
                sourceAccountId: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                sourceAccountName: "SBI Liquid Fund Direct Growth",
                sourceJurisdiction: .india,
                expenseType: .essentialBaseline,
                category: "Living Expenses",
                notes: "Tax-optimal cash redemption. Zero equities sold."
            ),
            WithdrawalRecord(
                id: UUID(uuidString: "bbbbbbbb-2222-2222-2222-222222222222")!,
                date: Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 15)) ?? Date(),
                amountNative: 1_800,
                currency: .usd,
                amountInBaseCurrency: 150_300, // $1,800 * 83.50
                sourceAccountId: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
                sourceAccountName: "Charles Schwab Individual Brokerage",
                sourceJurisdiction: .unitedStates,
                expenseType: .discretionary,
                category: "Travel & Hobbies",
                notes: "Quarterly dividend sweep."
            ),
            WithdrawalRecord(
                id: UUID(uuidString: "cccccccc-3333-3333-3333-333333333333")!,
                date: Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 1)) ?? Date(),
                amountNative: 250_000,
                currency: .inr,
                amountInBaseCurrency: 250_000,
                sourceAccountId: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                sourceAccountName: "SBI Liquid Fund Direct Growth",
                sourceJurisdiction: .india,
                expenseType: .essentialBaseline,
                category: "Living Expenses",
                notes: "Monthly baseline living costs."
            )
        ]
    }
}
