//
//  TextFileReader.swift
//  SentimentAnalyzer
//
//  Reads a plain-text file the user picked, for "Import .txt" on Today.
//

import Foundation

enum TextFileReader {
    static let maxBytes = 1_000_000

    enum Failure: LocalizedError {
        case noAccess
        case tooLarge
        case unreadable

        var errorDescription: String? {
            switch self {
            case .noAccess: "The file could not be opened."
            case .tooLarge: "The file is larger than 1 MB."
            case .unreadable: "The file is not readable text."
            }
        }
    }

    /// Reads `url`, which may lie outside the sandbox, as text.
    static func read(_ url: URL) throws -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else {
            throw Failure.noAccess
        }
        guard size <= maxBytes else { throw Failure.tooLarge }

        var encoding = String.Encoding.utf8
        if let text = try? String(contentsOf: url, usedEncoding: &encoding) {
            return text
        }
        for fallback in [String.Encoding.windowsCP1251, .isoLatin1] {
            if let text = try? String(contentsOf: url, encoding: fallback) {
                return text
            }
        }
        throw Failure.unreadable
    }
}
