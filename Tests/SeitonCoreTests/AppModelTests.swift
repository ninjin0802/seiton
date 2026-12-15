import Foundation
import Testing
import UniformTypeIdentifiers
@testable import SeitonCore

@MainActor
private struct Env {
    let desktop: URL, support: URL
    let model: AppModel
    init(_ names: [String]) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        desktop = root.appendingPathComponent("Desktop")
        support = root.appendingPathComponent("Support")
        try FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: true)
        for n in names { try Data("x".utf8).write(to: desktop.appendingPathComponent(n)) }
        model = AppModel(desktop: desktop, extractor: FakeExtractor(),
                         dictionaryStore: DictionaryStore(directory: support),
                         logStore: MoveLogStore(directory: support),
                         factsReader: { FileFacts(url: $0, type: UTType(filenameExtension: $0.pathExtension),
                                                  isScreenCapture: false, isLocallyAvailable: true) })
    }
    func exists(_ p: String) -> Bool { FileManager.default.fileExists(atPath: desktop.appendingPathComponent(p).path) }
}

@MainActor @Suite struct AppModelTests {
    static let four = ["報告書_12月.docx", "Seiton企画_v2.pdf", "Seiton企画_final.md", "a.png"]

    @Test func scanProducesReview() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        #expect(e.model.phase == .review)
        #expect(e.model.moves.map(\.genre).sorted { $0.folderName < $1.folderName }.count == 4)
        #expect(e.model.genresInReview == [.topic("報告書"), .group("Seiton企画"), .image])
        #expect(e.model.count(of: .group("Seiton企画")) == 2)
    }

    @Test func scanUsesSavedDictionary() async throws {
        let e = try Env(["agenda_1.txt"])
        var d = e.model.dictionary
        d.topics.append(Topic(name: "議題", words: ["agenda"]))
        e.model.updateDictionary(d)
        await e.model.startScan()
        #expect(e.model.moves.first?.genre == .topic("議題"))
    }

    @Test func emptyDesktopReturnsToIdle() async throws {
        let e = try Env([])
        await e.model.startScan()
        #expect(e.model.phase == .idle)
    }

    @Test func confirmMoveFinishesAndEnablesUndo() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        let i = e.model.moves.firstIndex { $0.genre == .image }!
        e.model.moves[i].isIncluded = false
        await e.model.confirmMove()
        #expect(e.model.phase == .finished(moved: 3, folders: 2, failures: 0))
        #expect(e.model.canUndo)
        #expect(e.exists("a.png"))
    }

    @Test func undoReturnsEverything() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        await e.model.confirmMove()
        await e.model.undoLast()
        #expect(e.model.phase == .undone(restored: 4, skipped: 0))
        #expect(!e.model.canUndo)
        for n in Self.four { #expect(e.exists(n)) }
    }

    @Test func cancelReviewMovesNothing() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        e.model.cancelReview()
        #expect(e.model.phase == .idle)
        #expect(e.model.moves.isEmpty)
        for n in Self.four { #expect(e.exists(n)) }
    }
}
