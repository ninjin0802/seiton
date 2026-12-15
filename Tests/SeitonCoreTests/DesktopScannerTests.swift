import Foundation
import Testing
@testable import SeitonCore

@Suite struct DesktopScannerTests {
    private func makeDir(files: [String] = [], dirs: [String] = []) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let fm = FileManager.default
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        for d in dirs { try fm.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
        for f in files { try Data().write(to: root.appendingPathComponent(f)) }
        return root
    }

    private func names(_ dir: URL) throws -> [String] {
        try DesktopScanner().candidates(in: dir).map(\.lastPathComponent)
    }

    @Test func listsOnlyLooseFiles() throws {
        let d = try makeDir(files: ["a.png", "b.pdf", "sub/c.txt"], dirs: ["sub"])
        #expect(try names(d) == ["a.png", "b.pdf"])
    }

    @Test func skipsHiddenAndPartialDownloads() throws {
        let d = try makeDir(files: [".DS_Store", ".hidden", "x.crdownload", "z.part", "ok.txt"], dirs: ["y.download"])
        #expect(try names(d) == ["ok.txt"])
    }

    @Test func treatsPackagesAsFiles() throws {
        let d = try makeDir(dirs: ["Deck.key", "Tool.app/Contents"])
        #expect(try names(d) == ["Deck.key", "Tool.app"])
    }

    @Test func folderNames() {
        #expect(Genre.typeGenres.map(\.folderName) == ["コード", "書類", "画像", "動画", "音声", "圧縮ファイル", "インストーラ", "その他"])
        #expect(Genre.topic("報告書").folderName == "報告書")
        #expect(Genre.screenshot.folderName == "スクショ")
    }

    @Test func skipsSymlinks() throws {
        let d = try makeDir(files: ["ok.txt"]), target = try makeDir(files: ["t.txt"], dirs: ["folder"])
        let fm = FileManager.default
        try fm.createSymbolicLink(at: d.appendingPathComponent("linkdir"), withDestinationURL: target.appendingPathComponent("folder"))
        try fm.createSymbolicLink(at: d.appendingPathComponent("linkfile.txt"), withDestinationURL: target.appendingPathComponent("t.txt"))
        #expect(try names(d) == ["ok.txt"])
    }
}
