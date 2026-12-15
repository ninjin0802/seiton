import AppKit
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import SeitonCore

@Suite struct SystemTextExtractorTests {
    let ex = SystemTextExtractor()

    func tmp(_ name: String) throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent(name)
    }

    @Test func readsPlainText() async throws {
        let u = try tmp("a.txt")
        try "請求書 テスト".write(to: u, atomically: true, encoding: .utf8)
        let t = await ex.text(of: u, type: .plainText)
        #expect(t?.contains("請求書") == true)
    }

    @Test func readsHTMLTextWithoutMarkup() async throws {
        let u = try tmp("a.html")
        try """
        <html><head><title>A社 見積書</title><style>.invoice { color: red }</style>
        <script>const report = 1</script></head><body><p class="contract">本文です</p></body></html>
        """.write(to: u, atomically: true, encoding: .utf8)
        let t = await ex.text(of: u, type: .html) ?? ""
        #expect(t.contains("見積書") && t.contains("本文です"))
        #expect(!t.contains("invoice") && !t.contains("report") && !t.contains("contract") && !t.contains("<"))
    }

    @Test func readsPDF() async throws {
        let u = try tmp("a.pdf")
        var box = CGRect(x: 0, y: 0, width: 400, height: 200)
        let ctx = CGContext(u as CFURL, mediaBox: &box, nil)!
        ctx.beginPDFPage(nil)
        let g = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = g
        NSAttributedString(string: "Invoice 2026", attributes: [.font: NSFont.systemFont(ofSize: 24)]).draw(at: CGPoint(x: 20, y: 100))
        NSGraphicsContext.restoreGraphicsState()
        ctx.endPDFPage()
        ctx.closePDF()
        let t = await ex.text(of: u, type: .pdf)
        #expect(t?.contains("Invoice") == true)
    }

    @Test func readsImageText() async throws {
        let u = try tmp("r.png")
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 400, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1200, height: 400).fill()
        NSAttributedString(string: "RECEIPT", attributes: [.font: NSFont.boldSystemFont(ofSize: 96), .foregroundColor: NSColor.black]).draw(at: CGPoint(x: 100, y: 150))
        NSGraphicsContext.restoreGraphicsState()
        try rep.representation(using: .png, properties: [:])!.write(to: u)
        let t = await ex.text(of: u, type: .png)
        #expect(t?.uppercased().contains("RECEIPT") == true)
    }

    // Regression: one synchronous OCR per cooperative thread deadlocked inside Vision/TextRecognition.
    @Test(.timeLimit(.minutes(1))) func concurrentOCRDoesNotDeadlock() async throws {
        let src = try tmp("r.png")
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 400, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1200, height: 400).fill()
        NSAttributedString(string: "RECEIPT", attributes: [.font: NSFont.boldSystemFont(ofSize: 96), .foregroundColor: NSColor.black]).draw(at: CGPoint(x: 100, y: 150))
        NSGraphicsContext.restoreGraphicsState()
        try rep.representation(using: .png, properties: [:])!.write(to: src)
        let ex = ex
        let n = ProcessInfo.processInfo.activeProcessorCount + 2
        let found = await withTaskGroup(of: Bool.self) { g in
            for _ in 0..<n { g.addTask { await ex.text(of: src, type: .png)?.uppercased().contains("RECEIPT") == true } }
            return await g.reduce(0) { $0 + ($1 ? 1 : 0) }
        }
        #expect(found == n)
    }

    @Test func corruptPDFReturnsNil() async throws {
        let u = try tmp("bad.pdf")
        try Data((0..<256).map { _ in UInt8.random(in: 0...255) }).write(to: u)
        #expect(await ex.text(of: u, type: .pdf) == nil)
    }

    @Test func emptyTextReturnsNil() async throws {
        let u = try tmp("e.txt")
        try Data().write(to: u)
        #expect(await ex.text(of: u, type: .plainText) == nil)
    }
}
