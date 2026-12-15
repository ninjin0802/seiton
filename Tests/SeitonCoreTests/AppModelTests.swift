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
        func genre(_ n: String) -> Genre? { e.model.moves.first { $0.source.lastPathComponent == n }?.genre }
        #expect(genre("報告書_12月.docx") == .topic("報告書"))
        #expect(genre("Seiton企画_v2.pdf") == .group("Seiton企画"))
        #expect(genre("Seiton企画_final.md") == .group("Seiton企画"))
        #expect(genre("a.png") == .image)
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

    @Test func reviewKeepsTopicRemovedFromDictionary() async throws {
        let e = try Env(["報告書_12月.docx"])
        await e.model.startScan()
        var d = e.model.dictionary
        d.topics.removeAll { $0.name == "報告書" }
        e.model.updateDictionary(d)
        #expect(e.model.genresInReview.contains(.topic("報告書")))
        #expect(e.model.availableGenres.contains(.topic("報告書")))
        #expect(e.model.count(of: .topic("報告書")) == 1)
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

    @Test func doubleConfirmMovesOnce() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        async let a: Void = e.model.confirmMove()
        async let b: Void = e.model.confirmMove()
        _ = await (a, b)
        #expect(e.model.phase == .finished(moved: 4, folders: 3, failures: 0))
        let log = try MoveLogStore(directory: e.support).load()
        #expect(log?.records.count == 4)
        #expect(e.model.canUndo)
    }

    @Test func confirmWithNothingIncludedKeepsPreviousUndo() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        await e.model.confirmMove()
        try Data("x".utf8).write(to: e.desktop.appendingPathComponent("b.png"))
        await e.model.startScan()
        for i in e.model.moves.indices { e.model.moves[i].isIncluded = false }
        await e.model.confirmMove()
        #expect(e.model.phase == .review)
        #expect(try MoveLogStore(directory: e.support).load()?.records.count == 4)
    }

    @Test func undoIgnoredWhileMoving() async throws {
        let e = try Env(Self.four)
        await e.model.startScan()
        await e.model.confirmMove()
        await e.model.startScan() // nothing left on desktop except folders -> idle
        try Data("x".utf8).write(to: e.desktop.appendingPathComponent("b.png"))
        await e.model.startScan()
        let model = e.model
        let move = Task { await model.confirmMove() }
        func isMoving() -> Bool { if case .moving = model.phase { true } else { false } }
        for _ in 0..<100_000 where !isMoving() { await Task.yield() }
        #expect(isMoving())
        await model.undoLast()
        await move.value
        #expect(try MoveLogStore(directory: e.support).load()?.records.count == 1)
    }

    @Test func partialUndoKeepsUnrestoredRecords() async throws {
        let e = try Env(["a.png", "b.zip"])
        await e.model.startScan()
        await e.model.confirmMove()
        try FileManager.default.removeItem(at: e.desktop.appendingPathComponent("画像/a.png"))
        await e.model.undoLast()
        #expect(e.model.phase == .undone(restored: 1, skipped: 1))
        #expect(e.model.canUndo)
        let log = try MoveLogStore(directory: e.support).load()
        #expect(log?.records.map(\.from.lastPathComponent) == ["a.png"])
    }

    @Test func allFailedConfirmKeepsPreviousUndo() async throws {
        let e = try Env(["a.png"])
        await e.model.startScan()
        await e.model.confirmMove()
        try Data("x".utf8).write(to: e.desktop.appendingPathComponent("b.png"))
        await e.model.startScan()
        try FileManager.default.removeItem(at: e.desktop.appendingPathComponent("b.png"))
        await e.model.confirmMove()
        #expect(e.model.phase == .finished(moved: 0, folders: 0, failures: 1))
        #expect(e.model.canUndo)
        #expect(try MoveLogStore(directory: e.support).load()?.records.map(\.from.lastPathComponent) == ["a.png"])
    }

    @Test func emptyLogDoesNotEnableUndo() throws {
        let support = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try MoveLogStore(directory: support).save(MoveLog(records: [], createdFolders: [], date: Date()))
        let m = AppModel(desktop: support, extractor: FakeExtractor(), dictionaryStore: DictionaryStore(directory: support),
                         logStore: MoveLogStore(directory: support))
        #expect(!m.canUndo)
    }
}
