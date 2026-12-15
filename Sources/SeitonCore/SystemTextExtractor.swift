import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers
import Vision

/// On-device text extraction: PDFKit for PDFs, Vision OCR for images, raw read for text.
public struct SystemTextExtractor: TextExtracting {
    public init() {}

    public func text(of url: URL, type: UTType) async -> String? {
        let result: String?
        if type.conforms(to: .pdf) {
            result = pdfText(url)
        } else if type.conforms(to: .image) {
            // Vision OCR blocks on work that needs a cooperative thread; running it on every cooperative
            // thread at once deadlocks the scan, so it runs on a regular dispatch thread instead.
            result = await withCheckedContinuation { done in
                DispatchQueue.global(qos: .userInitiated).async { done.resume(returning: ocrText(url)) }
            }
        } else if type.conforms(to: .html) {
            result = plainText(url).map(Self.stripMarkup)
        } else if type.conforms(to: .text) {
            result = plainText(url)
        } else {
            result = nil
        }
        guard let result, !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return result
    }

    private func pdfText(_ url: URL) -> String? {
        guard let doc = PDFDocument(url: url) else { return nil }
        return (0..<min(3, doc.pageCount)).compactMap { doc.page(at: $0)?.string }.joined(separator: "\n")
    }

    /// Keeps the page's visible text (title and body) so class names or script words can't match the dictionary.
    static func stripMarkup(_ html: String) -> String {
        html.replacingOccurrences(of: "<(script|style)[^>]*>[\\s\\S]*?</\\1>", with: " ",
                                  options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "<[^>]*>", with: " ", options: .regularExpression)
    }

    private func plainText(_ url: URL) -> String? {
        guard let h = try? FileHandle(forReadingFrom: url), let data = try? h.read(upToCount: 64 * 1024) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    private func ocrText(_ url: URL) -> String? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(src, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: 2000,
              ] as CFDictionary) else { return nil }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ja-JP", "en-US"]
        guard (try? VNImageRequestHandler(cgImage: image).perform([request])) != nil else { return nil }
        return request.results?.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
