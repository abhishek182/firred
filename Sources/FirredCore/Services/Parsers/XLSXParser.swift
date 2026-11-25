import Foundation
import Compression

/// Dependency-free parser for Excel OpenXML (.xlsx) workbooks.
/// Extracts worksheet cell values by unzipping the archive and parsing XML streams.
public struct XLSXParser: Sendable {
    public init() {}

    /// Parses the first worksheet from an XLSX file at the specified URL.
    /// - Parameter url: Local file URL of the .xlsx file.
    /// - Returns: A 2D array of strings representing rows and column cells.
    public static func parseFirstSheet(at url: URL) throws -> [[String]] {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw StatementParseError.unreadableFile("File not found at \(url.lastPathComponent)")
        }

        let fileData: Data
        do {
            fileData = try Data(contentsOf: url)
        } catch {
            throw StatementParseError.unreadableFile("Could not read \(url.lastPathComponent): \(error.localizedDescription)")
        }

        var entries = extractZipEntries(data: fileData)
        if entries.isEmpty {
            // Attempt Process fallback for complex archives
            entries = extractZipEntriesViaProcess(url: url)
        }

        guard !entries.isEmpty else {
            throw StatementParseError.unsupportedFormat("Invalid or empty XLSX archive in \(url.lastPathComponent)")
        }

        // 1. Parse shared strings if present
        var sharedStrings: [String] = []
        if let ssData = entries["xl/sharedStrings.xml"] ?? entries["xl/sharedstrings.xml"] {
            let ssParser = XMLParser(data: ssData)
            let ssDelegate = SharedStringsXMLDelegate()
            ssParser.delegate = ssDelegate
            ssParser.parse()
            sharedStrings = ssDelegate.strings
        }

        // 2. Identify first sheet XML
        let sheetKey = entries.keys.first(where: {
            $0 == "xl/worksheets/sheet1.xml" || $0.lowercased().contains("worksheets/sheet1.xml")
        }) ?? entries.keys.filter({ $0.contains("worksheets/sheet") && $0.hasSuffix(".xml") }).sorted().first

        guard let targetSheetKey = sheetKey, let sheetData = entries[targetSheetKey] else {
            throw StatementParseError.emptyContent
        }

        // 3. Parse sheet rows
        let sheetParser = XMLParser(data: sheetData)
        let sheetDelegate = SheetXMLDelegate(sharedStrings: sharedStrings)
        sheetParser.delegate = sheetDelegate
        sheetParser.parse()

        let rows = sheetDelegate.rows.filter { row in
            row.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
        }

        guard !rows.isEmpty else {
            throw StatementParseError.emptyContent
        }

        return rows
    }

    // MARK: - Column Index Resolution

    /// Converts an Excel cell reference (e.g. "C12" or "AA4") into a zero-based column index.
    public static func columnIndex(from reference: String) -> Int {
        var col = 0
        for ch in reference.uppercased() {
            if ch >= "A" && ch <= "Z" {
                guard let ascii = ch.asciiValue, let aAscii = Character("A").asciiValue else { break }
                col = col * 26 + Int(ascii - aAscii + 1)
            } else {
                break
            }
        }
        return max(0, col - 1)
    }

    // MARK: - Zip Extraction

    /// Extracts entries from a ZIP byte buffer using Apple Silicon Compression framework.
    private static func extractZipEntries(data: Data) -> [String: Data] {
        var result: [String: Data] = [:]
        let count = data.count
        guard count > 22 else { return result }

        // Find End of Central Directory (EOCD signature: 0x06054b50)
        var eocdOffset = -1
        let searchFloor = max(0, count - 65557)
        for i in stride(from: count - 22, through: searchFloor, by: -1) {
            if data[i] == 0x50 && data[i + 1] == 0x4b && data[i + 2] == 0x05 && data[i + 3] == 0x06 {
                eocdOffset = i
                break
            }
        }
        guard eocdOffset >= 0 else { return result }

        let totalEntries = Int(data[eocdOffset + 10]) | (Int(data[eocdOffset + 11]) << 8)
        let cdOffset = Int(data[eocdOffset + 16])
            | (Int(data[eocdOffset + 17]) << 8)
            | (Int(data[eocdOffset + 18]) << 16)
            | (Int(data[eocdOffset + 19]) << 24)

        var cursor = cdOffset
        for _ in 0..<totalEntries {
            guard cursor + 46 <= count else { break }
            guard data[cursor] == 0x50 && data[cursor + 1] == 0x4b && data[cursor + 2] == 0x01 && data[cursor + 3] == 0x02 else {
                break
            }

            let method = Int(data[cursor + 10]) | (Int(data[cursor + 11]) << 8)
            let compSize = Int(data[cursor + 20])
                | (Int(data[cursor + 21]) << 8)
                | (Int(data[cursor + 22]) << 16)
                | (Int(data[cursor + 23]) << 24)
            let uncompSize = Int(data[cursor + 24])
                | (Int(data[cursor + 25]) << 8)
                | (Int(data[cursor + 26]) << 16)
                | (Int(data[cursor + 27]) << 24)
            let fnLen = Int(data[cursor + 28]) | (Int(data[cursor + 29]) << 8)
            let extraLen = Int(data[cursor + 30]) | (Int(data[cursor + 31]) << 8)
            let commentLen = Int(data[cursor + 32]) | (Int(data[cursor + 33]) << 8)
            let localHeaderOffset = Int(data[cursor + 42])
                | (Int(data[cursor + 43]) << 8)
                | (Int(data[cursor + 44]) << 16)
                | (Int(data[cursor + 45]) << 24)

            let fnBytes = data.subdata(in: (cursor + 46)..<(cursor + 46 + fnLen))
            let fileName = String(data: fnBytes, encoding: .utf8) ?? ""

            cursor += 46 + fnLen + extraLen + commentLen

            guard localHeaderOffset + 30 <= count else { continue }
            let localFnLen = Int(data[localHeaderOffset + 26]) | (Int(data[localHeaderOffset + 27]) << 8)
            let localExtraLen = Int(data[localHeaderOffset + 28]) | (Int(data[localHeaderOffset + 29]) << 8)
            let dataStart = localHeaderOffset + 30 + localFnLen + localExtraLen

            guard dataStart + compSize <= count else { continue }
            let compressedBytes = data.subdata(in: dataStart..<(dataStart + compSize))

            if method == 0 {
                result[fileName] = compressedBytes
            } else if method == 8 {
                var decompressed = Data(count: uncompSize)
                let actualSize = decompressed.withUnsafeMutableBytes { dst in
                    compressedBytes.withUnsafeBytes { src in
                        guard let dstPtr = dst.baseAddress?.assumingMemoryBound(to: UInt8.self),
                              let srcPtr = src.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return 0 }
                        return compression_decode_buffer(dstPtr, dst.count, srcPtr, src.count, nil, COMPRESSION_ZLIB)
                    }
                }
                if actualSize > 0 {
                    decompressed.count = actualSize
                    result[fileName] = decompressed
                }
            }
        }
        return result
    }

    private static func extractZipEntriesViaProcess(url: URL) -> [String: Data] {
        var result: [String: Data] = [:]
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-q", "-o", url.path, "-d", tempDir.path]

        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return [:] }

            let enumerator = FileManager.default.enumerator(at: tempDir, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                var isDir: ObjCBool = false
                if FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir), !isDir.boolValue {
                    let relPath = fileURL.path.replacingOccurrences(of: tempDir.path + "/", with: "")
                    if let data = try? Data(contentsOf: fileURL) {
                        result[relPath] = data
                    }
                }
            }
        } catch {
            return [:]
        }
        return result
    }
}

// MARK: - XML Delegates

final class SharedStringsXMLDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {
    var strings: [String] = []
    private var currentText = ""
    private var insideT = false

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "si" {
            currentText = ""
        } else if elementName == "t" {
            insideT = true
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideT {
            currentText += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        if elementName == "t" {
            insideT = false
        } else if elementName == "si" {
            strings.append(currentText)
        }
    }
}

final class SheetXMLDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {
    let sharedStrings: [String]
    var rows: [[String]] = []

    private var currentRow: [Int: String] = [:]
    private var currentCellCol: Int = 0
    private var currentCellType: String = "n"
    private var currentText: String = ""
    private var insideValue = false
    private var insideInline = false

    init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "row" {
            currentRow = [:]
        } else if elementName == "c" {
            let ref = attributeDict["r"] ?? ""
            currentCellCol = XLSXParser.columnIndex(from: ref)
            currentCellType = attributeDict["t"] ?? "n"
            currentText = ""
        } else if elementName == "v" {
            insideValue = true
        } else if elementName == "t" {
            insideInline = true
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideValue || insideInline {
            currentText += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        if elementName == "v" {
            insideValue = false
        } else if elementName == "t" {
            insideInline = false
        } else if elementName == "c" {
            let cellValue: String
            if currentCellType == "s" {
                if let idx = Int(currentText.trimmingCharacters(in: .whitespaces)),
                   idx >= 0, idx < sharedStrings.count {
                    cellValue = sharedStrings[idx]
                } else {
                    cellValue = currentText
                }
            } else if currentCellType == "b" {
                cellValue = (currentText.trimmingCharacters(in: .whitespaces) == "1") ? "TRUE" : "FALSE"
            } else {
                cellValue = currentText
            }
            currentRow[currentCellCol] = cellValue
        } else if elementName == "row" {
            guard let maxCol = currentRow.keys.max() else { return }
            let row = (0...maxCol).map { currentRow[$0] ?? "" }
            rows.append(row)
        }
    }
}
