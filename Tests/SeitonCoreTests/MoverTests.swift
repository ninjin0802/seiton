import Foundation
import Testing
@testable import SeitonCore

@Suite struct MoverTests {
    private func makeDesktop() throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("seiton-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    @discardableResult
    private func touch(_ name: String, in dir: URL, _ content: String = "x") throws -> URL {
        let u = dir.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: u, atomically: true, encoding: .utf8)
        return u
    }

    private func exists(_ u: URL) -> Bool { FileManager.default.fileExists(atPath: u.path) }

    @Test func uniqueDestinationHandlesCompoundExtension() throws {
        let d = try makeDesktop()
        try touch("archive.tar.gz", in: d)
        try touch("請求書.pdf", in: d)
        try touch("請求書 2.pdf", in: d)
        #expect(uniqueDestination(for: "archive.tar.gz", in: d).lastPathComponent == "archive 2.tar.gz")
        #expect(uniqueDestination(for: "請求書.pdf", in: d).lastPathComponent == "請求書 3.pdf")
        #expect(uniqueDestination(for: "free.png", in: d).lastPathComponent == "free.png")
    }

    @Test func executeMovesIncludedOnly() throws {
        let d = try makeDesktop()
        let a = try touch("a.png", in: d), b = try touch("b.txt", in: d), c = try touch("c.zip", in: d)
        var skip = PlannedMove(source: b, genre: .document); skip.isIncluded = false
        let out = Mover().execute([PlannedMove(source: a, genre: .image), skip, PlannedMove(source: c, genre: .other)], into: d) { _, _ in }
        #expect(exists(b))
        #expect(exists(d.appendingPathComponent("その他/c.zip")))
        #expect(exists(d.appendingPathComponent("画像/a.png")))
        #expect(out.log.records.count == 2)
        #expect(out.log.createdFolders.count == 2)
    }

    @Test func executeNeverOverwrites() throws {
        let d = try makeDesktop()
        let old = try touch("画像/a.png", in: d, "old")
        let a = try touch("a.png", in: d, "new")
        let out = Mover().execute([PlannedMove(source: a, genre: .image)], into: d) { _, _ in }
        #expect(try String(contentsOf: old, encoding: .utf8) == "old")
        #expect(try String(contentsOf: d.appendingPathComponent("画像/a 2.png"), encoding: .utf8) == "new")
        #expect(out.log.createdFolders.isEmpty)
    }

    @Test func folderNameTakenByFile() throws {
        let d = try makeDesktop()
        let blocker = try touch("その他", in: d, "keep")
        let a = try touch("a.zip", in: d)
        let out = Mover().execute([PlannedMove(source: a, genre: .other)], into: d) { _, _ in }
        #expect(try String(contentsOf: blocker, encoding: .utf8) == "keep")
        #expect(exists(d.appendingPathComponent("その他 2/a.zip")))
        #expect(out.log.createdFolders.count == 1)
    }

    @Test func topicAndGroupFolders() throws {
        let d = try makeDesktop()
        let a = try touch("a.pdf", in: d), b = try touch("b.pdf", in: d)
        _ = Mover().execute([PlannedMove(source: a, genre: .topic("報告書")), PlannedMove(source: b, genre: .group("Seiton企画"))], into: d) { _, _ in }
        #expect(exists(d.appendingPathComponent("報告書/a.pdf")))
        #expect(exists(d.appendingPathComponent("Seiton企画/b.pdf")))
    }

    @Test func executeContinuesPastFailure() throws {
        let d = try makeDesktop()
        let a = try touch("a.png", in: d), b = try touch("b.png", in: d)
        let moves = [PlannedMove(source: a, genre: .image), PlannedMove(source: b, genre: .image)]
        try FileManager.default.removeItem(at: a)
        let out = Mover().execute(moves, into: d) { _, _ in }
        #expect(out.failures.count == 1)
        #expect(out.failures.first?.url == a)
        #expect(exists(d.appendingPathComponent("画像/b.png")))
    }

    @Test func undoRestoresAndRemovesCreatedFolders() throws {
        let d = try makeDesktop()
        try touch("画像/old.png", in: d)
        let a = try touch("a.png", in: d), c = try touch("c.zip", in: d)
        let m = Mover()
        let out = m.execute([PlannedMove(source: a, genre: .image), PlannedMove(source: c, genre: .other)], into: d) { _, _ in }
        let u = m.undo(out.log) { _, _ in }
        #expect(u.restored == 2 && u.skipped.isEmpty)
        #expect(exists(a) && exists(c))
        #expect(!exists(d.appendingPathComponent("その他")))
        #expect(exists(d.appendingPathComponent("画像/old.png")))
    }

    @Test func undoKeepsNonEmptyCreatedFolder() throws {
        let d = try makeDesktop()
        let a = try touch("a.png", in: d)
        let m = Mover()
        let out = m.execute([PlannedMove(source: a, genre: .image)], into: d) { _, _ in }
        let extra = try touch("画像/mine.txt", in: d)
        _ = m.undo(out.log) { _, _ in }
        #expect(exists(extra))
    }

    @Test func undoNumbersWhenOriginalTaken() throws {
        let d = try makeDesktop()
        let a = try touch("a.png", in: d, "orig")
        let m = Mover()
        let out = m.execute([PlannedMove(source: a, genre: .image)], into: d) { _, _ in }
        try touch("a.png", in: d, "newer")
        _ = m.undo(out.log) { _, _ in }
        #expect(try String(contentsOf: a, encoding: .utf8) == "newer")
        #expect(try String(contentsOf: d.appendingPathComponent("a 2.png"), encoding: .utf8) == "orig")
    }

    @Test func undoSkipsMissingFile() throws {
        let d = try makeDesktop()
        let a = try touch("a.png", in: d), b = try touch("b.png", in: d)
        let m = Mover()
        let out = m.execute([PlannedMove(source: a, genre: .image), PlannedMove(source: b, genre: .image)], into: d) { _, _ in }
        try FileManager.default.removeItem(at: out.log.records[0].to)
        let u = m.undo(out.log) { _, _ in }
        #expect(u.skipped.count == 1)
        #expect(u.restored == 1)
    }

    @Test func logStoreRoundTrip() throws {
        let d = try makeDesktop()
        let store = MoveLogStore(directory: d.appendingPathComponent("sub"))
        let log = MoveLog(records: [MoveRecord(from: URL(fileURLWithPath: "/a/b.png"), to: URL(fileURLWithPath: "/a/画像/b.png"))],
                          createdFolders: [URL(fileURLWithPath: "/a/画像")], date: Date(timeIntervalSince1970: 1_700_000_000))
        try store.save(log)
        #expect(store.load() == log)
        store.clear()
        #expect(store.load() == nil)
    }
}
