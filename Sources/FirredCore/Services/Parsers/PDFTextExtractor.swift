import Foundation
#if canImport(PDFKit)
import PDFKit
#endif

/// Shared helper for extracting text from local PDF files, including password-protected statements.
public struct PDFTextExtractor: Sendable {
    public init() {}

    /// Extracts plain text from all pages of a PDF, unlocking with `password` if encrypted.
    public func extractText(from fileURL: URL, password: String? = nil) throws -> String {
        #if canImport(PDFKit)
        guard let doc = PDFDocument(url: fileURL) else {
            throw StatementParseError.unreadableFile("Could not initialize PDF from \(fileURL.lastPathComponent)")
        }

        if doc.isEncrypted {
            guard let password = password, !password.isEmpty else {
                throw StatementParseError.passwordProtected("This PDF is password-protected. Please enter the statement password.")
            }
            let success = doc.unlock(withPassword: password)
            if !success {
                throw StatementParseError.invalidPassword("Incorrect PDF password. Please verify and try again.")
            }
        }

        var fullText = ""
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i), let pageContent = page.string {
                fullText.append(pageContent)
                fullText.append("\n")
            }
        }
        return fullText
        #else
        throw StatementParseError.unsupportedFormat("PDFKit is unavailable on this platform.")
        #endif
    }
}
