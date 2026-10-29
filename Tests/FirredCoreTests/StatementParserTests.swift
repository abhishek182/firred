import XCTest
@testable import FirredCore

final class StatementParserTests: XCTestCase {

    // MARK: - Zerodha CSV Parser Tests
    func testZerodhaCSVParser() throws {
        let sampleCSV = """
        Instrument,ISIN,Quantity Available,Quantity Discrepant,Average Price,Previous Closing Price,P&L,Net Change
        INF846K01EW2,INF846K01EW2,1250.500,0,52.40,78.20,32262.90,49.23
        RELIANCE,INE002A01018,100,0,2400.00,2850.00,45000.00,18.75
        GOLDBEES,INF732E01037,500,0,45.00,56.00,5500.00,24.44
        """

        let parser = ZerodhaCSVParser()
        XCTAssertTrue(parser.canParse(csvText: sampleCSV))

        let result = try parser.parse(csvText: sampleCSV, accountName: "Zerodha Demat")
        XCTAssertEqual(result.format, .zerodhaCSV)
        XCTAssertEqual(result.accounts.count, 1)

        let account = result.accounts[0]
        XCTAssertEqual(account.institution, "Zerodha")
        XCTAssertEqual(account.holdings.count, 3)

        // Parag Parikh MF
        let ppf = account.holdings[0]
        XCTAssertEqual(ppf.symbolOrIdentifier, "INF846K01EW2")
        XCTAssertEqual(ppf.quantity, Decimal(string: "1250.500"))
        XCTAssertEqual(ppf.averageCostBasisNative, Decimal(string: "52.40"))
        XCTAssertEqual(ppf.currentPriceNative, Decimal(string: "78.20"))
        XCTAssertEqual(ppf.category, .inMutualFundDirect)
        XCTAssertEqual(ppf.jurisdiction, .india)

        // Reliance Equity
        let reliance = account.holdings[1]
        XCTAssertEqual(reliance.symbolOrIdentifier, "RELIANCE")
        XCTAssertEqual(reliance.quantity, 100)
        XCTAssertEqual(reliance.category, .inDirectEquity)

        // Gold ETF
        let gold = account.holdings[2]
        XCTAssertEqual(gold.symbolOrIdentifier, "GOLDBEES")
        XCTAssertEqual(gold.category, .preciousMetals)
    }

    // MARK: - INDmoney CSV Parser Tests
    func testINDmoneyCSVParser() throws {
        let sampleCSV = """
        Company Name,Symbol,Shares,Average Price,Current Value
        Apple Inc,AAPL,50,150.00,9000.00
        Parag Parikh Flexi Cap Fund Direct,INF846K01EW2,2000,45.00,150000.00
        """

        let parser = INDmoneyCSVParser()
        XCTAssertTrue(parser.canParse(csvText: sampleCSV))

        let result = try parser.parse(csvText: sampleCSV)
        XCTAssertEqual(result.format, .indMoneyCSV)
        // Should group into US account and India account
        XCTAssertEqual(result.accounts.count, 2)

        let usAccount = result.accounts.first(where: { $0.jurisdiction == .unitedStates })
        XCTAssertNotNil(usAccount)
        XCTAssertEqual(usAccount?.holdings.count, 1)
        XCTAssertEqual(usAccount?.holdings[0].symbolOrIdentifier, "AAPL")
        XCTAssertEqual(usAccount?.holdings[0].quantity, 50)

        let inAccount = result.accounts.first(where: { $0.jurisdiction == .india })
        XCTAssertNotNil(inAccount)
        XCTAssertEqual(inAccount?.holdings.count, 1)
        XCTAssertEqual(inAccount?.holdings[0].jurisdiction, .india)
    }

    // MARK: - Charles Schwab CSV Parser Tests
    func testCharlesSchwabCSVParser() throws {
        let sampleCSV = """
        "Positions for account Individual ... as of 10/15/2026"
        "Symbol","Description","Quantity","Price","Cost Basis","Market Value"
        "VTI","VANGUARD TOTAL STOCK MKT ETF","800","$245.50","$160000.00","$196400.00"
        "VXUS","VANGUARD TOTAL INTL STOCK ETF","1200","$62.00","$65000.00","$74400.00"
        "SWVXX","SCHWAB VALUE ADVANTAGE MONEY FD","25000","$1.00","$25000.00","$25000.00"
        "Account Total","--","--","--","--","$295800.00"
        """

        let parser = CharlesSchwabCSVParser()
        XCTAssertTrue(parser.canParse(csvText: sampleCSV))

        let result = try parser.parse(csvText: sampleCSV)
        XCTAssertEqual(result.format, .charlesSchwabCSV)
        XCTAssertEqual(result.accounts.count, 1)

        let account = result.accounts[0]
        XCTAssertEqual(account.institution, "Charles Schwab")
        XCTAssertEqual(account.holdings.count, 3)

        // VTI
        let vti = account.holdings[0]
        XCTAssertEqual(vti.symbolOrIdentifier, "VTI")
        XCTAssertEqual(vti.quantity, 800)
        XCTAssertEqual(vti.currentPriceNative, Decimal(string: "245.50"))
        XCTAssertEqual(vti.category, .usStockOrETF)
        XCTAssertEqual(vti.liquidityTier, .standardT3)

        // SWVXX (Money market / cash buffer)
        let swvxx = account.holdings[2]
        XCTAssertEqual(swvxx.symbolOrIdentifier, "SWVXX")
        XCTAssertEqual(swvxx.quantity, 25000)
        XCTAssertEqual(swvxx.category, .cashSavings)
        XCTAssertEqual(swvxx.liquidityTier, .instant)
    }

    // MARK: - Merrill Lynch CSV Parser Tests
    func testMerrillLynchCSVParser() throws {
        let sampleCSV = """
        "Holdings for Account 12345678"
        "Symbol","Description","Quantity","Current Price","Cost Basis","Total Value"
        "VOO","VANGUARD S&P 500 ETF","350","$450.00","$120000.00","$157500.00"
        "BND","VANGUARD TOTAL BOND MARKET","500","$72.50","$38000.00","$36250.00"
        "TOTAL","--","--","--","--","$193750.00"
        """

        let parser = MerrillLynchCSVParser()
        XCTAssertTrue(parser.canParse(csvText: sampleCSV))

        let result = try parser.parse(csvText: sampleCSV)
        XCTAssertEqual(result.format, .merrillLynchCSV)
        XCTAssertEqual(result.accounts.count, 1)

        let account = result.accounts[0]
        XCTAssertEqual(account.institution, "Merrill Lynch")
        XCTAssertEqual(account.holdings.count, 2)

        let voo = account.holdings[0]
        XCTAssertEqual(voo.symbolOrIdentifier, "VOO")
        XCTAssertEqual(voo.quantity, 350)
        XCTAssertEqual(voo.currentPriceNative, 450)
    }

    // MARK: - CAMS CAS Text Parser Tests
    func testCAMSCASParserWithText() throws {
        let sampleCASText = """
        Consolidated Account Statement
        Folio No: 12345678/90
        Parag Parikh Flexi Cap Fund - Direct Plan - Growth
        Advisor: ARN-DIRECT (Direct Plan)
        ISIN: INF846K01EW2
        Closing Unit Balance: 5420.315
        NAV on 31-Mar-2024: INR 72.1540
        Valuation on 31-Mar-2024: INR 391100.00
        Cost Value: INR 250000.00

        Folio No: 98765432/11
        ICICI Prudential Liquid Fund - Direct Plan - Growth
        Advisor: ARN-DIRECT
        ISIN: INF109K01292
        Closing Unit Balance: 1500.000
        NAV on 31-Mar-2024: INR 340.2500
        Valuation on 31-Mar-2024: INR 510375.00
        Cost Value: INR 500000.00
        """

        let parser = CAMSCASPDFParser()
        let result = try parser.parseText(sampleCASText)

        XCTAssertEqual(result.format, .camsCASPDF)
        XCTAssertEqual(result.accounts.count, 1)

        let account = result.accounts[0]
        XCTAssertEqual(account.holdings.count, 2)

        // Fund 1
        let fund1 = account.holdings[0]
        XCTAssertEqual(fund1.isin, "INF846K01EW2")
        XCTAssertEqual(fund1.quantity, Decimal(string: "5420.315"))
        XCTAssertEqual(fund1.currentPriceNative, Decimal(string: "72.1540"))
        XCTAssertEqual(fund1.liquidityTier, .standardT3)

        // Fund 2 (Liquid -> Tier 0)
        let fund2 = account.holdings[1]
        XCTAssertEqual(fund2.isin, "INF109K01292")
        XCTAssertEqual(fund2.quantity, 1500)
        XCTAssertEqual(fund2.liquidityTier, .instant)
    }

    // MARK: - Statement Parser Router Tests
    func testStatementParserRouter() throws {
        let router = StatementParserRouter()

        let zerodhaCSV = """
        Instrument,ISIN,Quantity Available,Average Price,Previous Closing Price
        INF846K01EW2,INF846K01EW2,100,50.0,75.0
        """
        let zerodhaResult = try router.parseCSVContent(zerodhaCSV, fileName: "zerodha.csv")
        XCTAssertEqual(zerodhaResult.format, .zerodhaCSV)

        let schwabCSV = """
        "Positions for account"
        "Symbol","Description","Quantity","Price","Cost Basis"
        "VTI","Vanguard Total Stock","100","240.0","20000.0"
        """
        let schwabResult = try router.parseCSVContent(schwabCSV, fileName: "schwab.csv")
        XCTAssertEqual(schwabResult.format, .charlesSchwabCSV)
    }

    // MARK: - Fixed Income Entry Tests
    func testFixedIncomeEntryToAccount() throws {
        let ppfEntry = FixedIncomeEntry(
            type: .ppf,
            name: "SBI PPF Account",
            institution: "State Bank of India",
            balanceOrPrincipal: 1_500_000,
            interestRatePercent: 7.10
        )

        let account = ppfEntry.toAccount()
        XCTAssertEqual(account.name, "SBI PPF Account")
        XCTAssertEqual(account.institution, "State Bank of India")
        XCTAssertEqual(account.primaryCategory, .inPPF)
        XCTAssertEqual(account.liquidityTier, .locked) // Tier 3
        XCTAssertFalse(account.isLiquidForFIRE)
        XCTAssertEqual(account.totalBalanceNative, 1_500_000)

        let fdEntry = FixedIncomeEntry(
            type: .fixedDeposit,
            name: "HDFC 3-Year Cumulative FD",
            institution: "HDFC Bank",
            balanceOrPrincipal: 500_000,
            interestRatePercent: 7.25
        )
        let fdAccount = fdEntry.toAccount()
        XCTAssertEqual(fdAccount.liquidityTier, .penaltyOrConditional) // Tier 2
    }
}
