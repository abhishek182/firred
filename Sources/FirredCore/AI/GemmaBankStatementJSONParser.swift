import Foundation

/// Decodes structured bank statement cashflow JSON produced by on-device Gemma.
public struct GemmaBankStatementJSONParser: Sendable {
    private let jsonHelper = GemmaStatementJSONParser()

    public init() {}

    private struct FlexibleDecimal: Decodable {
        let value: Decimal

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let dec = try? container.decode(Decimal.self) {
                self.value = dec
                return
            }
            if let dbl = try? container.decode(Double.self) {
                self.value = Decimal(string: String(dbl)) ?? Decimal(dbl)
                return
            }
            if let str = try? container.decode(String.self) {
                let cleaned = Self.sanitizeNumericString(str)
                if let dec = Decimal(string: cleaned) {
                    self.value = dec
                    return
                }
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected numeric or numeric-string value"
            )
        }

        private static func sanitizeNumericString(_ raw: String) -> String {
            let allowed = Set("0123456789.-")
            let filtered = raw.filter { allowed.contains($0) }
            return filtered
        }
    }

    private struct JSONBankStatementPayload: Decodable {
        let institution: String?
        let openingBalance: FlexibleDecimal?
        let closingBalance: FlexibleDecimal?
        let transactions: [JSONTransactionPayload]?

        enum CodingKeys: String, CodingKey {
            case institution
            case openingBalance
            case opening_balance
            case closingBalance
            case closing_balance
            case transactions
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.institution = try container.decodeIfPresent(String.self, forKey: .institution)
            self.openingBalance = try container.decodeIfPresent(FlexibleDecimal.self, forKey: .openingBalance)
                ?? container.decodeIfPresent(FlexibleDecimal.self, forKey: .opening_balance)
            self.closingBalance = try container.decodeIfPresent(FlexibleDecimal.self, forKey: .closingBalance)
                ?? container.decodeIfPresent(FlexibleDecimal.self, forKey: .closing_balance)
            self.transactions = try container.decodeIfPresent([JSONTransactionPayload].self, forKey: .transactions)
        }
    }

    private struct JSONTransactionPayload: Decodable {
        let date: String?
        let narration: String?
        let merchant: String?
        let amount: FlexibleDecimal?
        let direction: String?
        let channel: String?
        let category: String?
        let isSelfTransfer: Bool?

        enum CodingKeys: String, CodingKey {
            case date
            case narration
            case merchant
            case amount
            case direction
            case channel
            case category
            case isSelfTransfer
            case is_self_transfer
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.date = try container.decodeIfPresent(String.self, forKey: .date)
            self.narration = try container.decodeIfPresent(String.self, forKey: .narration)
            self.merchant = try container.decodeIfPresent(String.self, forKey: .merchant)
            self.amount = try container.decodeIfPresent(FlexibleDecimal.self, forKey: .amount)
            self.direction = try container.decodeIfPresent(String.self, forKey: .direction)
            self.channel = try container.decodeIfPresent(String.self, forKey: .channel)
            self.category = try container.decodeIfPresent(String.self, forKey: .category)
            self.isSelfTransfer = try container.decodeIfPresent(Bool.self, forKey: .isSelfTransfer)
                ?? container.decodeIfPresent(Bool.self, forKey: .is_self_transfer)
        }
    }

    /// Parses Gemma's raw JSON response into a typed `BankStatementExtractionResult`.
    public func parse(response: String, defaultMonth: Date = Date()) -> BankStatementExtractionResult? {
        guard let jsonString = jsonHelper.extractJSONSubstring(from: response),
              let data = jsonString.data(using: .utf8) else {
            return nil
        }

        let decoder = JSONDecoder()
        guard let payload = try? decoder.decode(JSONBankStatementPayload.self, from: data) else {
            return nil
        }

        let opening = payload.openingBalance?.value
        let closing = payload.closingBalance?.value
        let parsedTransactions = (payload.transactions ?? []).compactMap { item -> ExtractedBankTransaction? in
            guard let amount = item.amount?.value, amount > 0 else { return nil }
            let narration = (item.narration ?? item.merchant ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !narration.isEmpty else { return nil }
            let direction: TransactionDirection = (item.direction ?? "").uppercased() == "CREDIT" ? .credit : .debit
            let channel = mapChannel(item.channel)
            var category = mapCategory(item.category, direction: direction, channel: channel)
            if item.isSelfTransfer == true {
                category = .selfTransfer
            }

            let date = parseDate(item.date) ?? defaultMonth
            let merchant = (item.merchant ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            return ExtractedBankTransaction(
                date: date,
                narration: narration,
                merchantOrCounterparty: merchant.isEmpty ? narration : merchant,
                amountNative: amount,
                direction: direction,
                channel: channel,
                spendCategory: category,
                isExcludedFromSpend: direction == .credit || category.isDefaultExcludedFromSpend
            )
        }

        return BankStatementExtractionResult(
            institution: payload.institution ?? "Savings Bank",
            openingBalanceNative: opening,
            closingBalanceNative: closing,
            statementMonth: parsedTransactions.first?.date ?? defaultMonth,
            transactions: parsedTransactions,
            usedOnDeviceAI: true
        )
    }

    private func mapChannel(_ raw: String?) -> PaymentChannel {
        guard let raw = raw?.uppercased() else { return .other }
        if raw.contains("UPI") { return .upi }
        if raw.contains("CC") || raw.contains("CARD_BILL") || raw.contains("CREDIT") { return .creditCardBill }
        if raw.contains("NEFT") || raw.contains("IMPS") || raw.contains("RTGS") { return .neftImpsRtgs }
        if raw.contains("ATM") || raw.contains("DEBIT") { return .atmDebitCard }
        if raw.contains("ACH") || raw.contains("WIRE") { return .achWire }
        if raw.contains("INT") || raw.contains("DIV") { return .interestDividend }
        return .other
    }

    private func mapCategory(_ raw: String?, direction: TransactionDirection, channel: PaymentChannel) -> SpendCategory {
        if direction == .credit { return .incomeInflow }
        guard let raw = raw?.uppercased() else {
            return channel == .creditCardBill ? .creditCardBill : (channel == .upi ? .upiEveryday : .otherSpend)
        }
        switch raw {
        case "CREDIT_CARD_BILL", "CC_BILL": return .creditCardBill
        case "UPI_EVERYDAY", "UPI": return .upiEveryday
        case "HOUSING_UTILITIES", "UTILITIES", "HOUSING": return .housingUtilities
        case "FOOD_DINING", "FOOD", "DINING": return .foodDining
        case "TRAVEL_LEISURE", "TRAVEL": return .travelLeisure
        case "HEALTH_MEDICAL", "MEDICAL", "HEALTH": return .healthMedical
        case "SHOPPING": return .shopping
        case "ONE_OFF_CAPITAL": return .oneOffCapital
        case "SELF_TRANSFER", "TRANSFER": return .selfTransfer
        case "INVESTMENT_TRANSFER", "INVESTMENT": return .investmentTransfer
        case "INCOME_INFLOW", "INCOME": return .incomeInflow
        default: return .otherSpend
        }
    }

    private func parseDate(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        let formats = ["yyyy-MM-dd", "dd/MM/yyyy", "dd-MM-yyyy", "dd-MMM-yyyy", "dd MMM yyyy", "MM/dd/yyyy", "dd/MM/yy", "dd-MM-yy"]
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        for format in formats {
            df.dateFormat = format
            if let d = df.date(from: raw) {
                return d
            }
        }
        return nil
    }
}
