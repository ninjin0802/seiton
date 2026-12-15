import Foundation

public struct PlannedMove: Identifiable, Sendable, Hashable {
    public let id = UUID()
    public let source: URL
    public var genre: Genre
    public var isIncluded = true
    public init(source: URL, genre: Genre) {
        self.source = source
        self.genre = genre
    }
}

public struct MoveRecord: Codable, Sendable, Hashable {
    public let from: URL
    public let to: URL
}

public struct MoveLog: Codable, Sendable, Equatable {
    public var records: [MoveRecord]
    public var createdFolders: [URL]
    public let date: Date
}

public struct MoveFailure: Sendable, Hashable {
    public let url: URL
    public let reason: String
}

public struct MoveOutcome: Sendable {
    public let log: MoveLog
    public let failures: [MoveFailure]
}

public struct UndoOutcome: Sendable {
    public let restored: Int
    public let skipped: [MoveFailure]
}

/// First free name in `directory`: "name.ext", "name 2.ext", ... Never returns an existing path.
public func uniqueDestination(for name: String, in directory: URL) -> URL {
    let fm = FileManager.default
    let first = directory.appendingPathComponent(name)
    guard fm.fileExists(atPath: first.path) else { return first }
    var stem = name, ext = ""
    if let compound = [".tar.gz", ".tar.bz2", ".tar.xz"].first(where: { name.lowercased().hasSuffix($0) }) {
        ext = String(name.suffix(compound.count))
        stem = String(name.dropLast(compound.count))
    } else {
        let u = URL(fileURLWithPath: name)
        if !u.pathExtension.isEmpty {
            ext = "." + u.pathExtension
            stem = String(name.dropLast(ext.count))
        }
    }
    var n = 2
    while true {
        let candidate = directory.appendingPathComponent("\(stem) \(n)\(ext)")
        if !fm.fileExists(atPath: candidate.path) { return candidate }
        n += 1
    }
}

public struct Mover: @unchecked Sendable {
    private let fm: FileManager

    public init(fileManager: FileManager = .default) { fm = fileManager }

    public func execute(_ moves: [PlannedMove], into desktop: URL, progress: @Sendable (Int, Int) -> Void) -> MoveOutcome {
        let included = moves.filter(\.isIncluded)
        var records: [MoveRecord] = [], created: [URL] = [], failures: [MoveFailure] = []
        var folders: [String: URL] = [:]
        for (i, move) in included.enumerated() {
            defer { progress(i + 1, included.count) }
            do {
                let name = move.genre.folderName
                let folder: URL
                if let known = folders[name] {
                    folder = known
                } else {
                    let existing = desktop.appendingPathComponent(name)
                    var isDir: ObjCBool = false
                    if fm.fileExists(atPath: existing.path, isDirectory: &isDir), isDir.boolValue {
                        folder = existing
                    } else {
                        folder = uniqueDestination(for: name, in: desktop)
                        try fm.createDirectory(at: folder, withIntermediateDirectories: false)
                        created.append(folder)
                    }
                    folders[name] = folder
                }
                let dest = uniqueDestination(for: move.source.lastPathComponent, in: folder)
                try fm.moveItem(at: move.source, to: dest)
                records.append(MoveRecord(from: move.source, to: dest))
            } catch {
                failures.append(MoveFailure(url: move.source, reason: error.localizedDescription))
            }
        }
        return MoveOutcome(log: MoveLog(records: records, createdFolders: created, date: Date()), failures: failures)
    }

    public func undo(_ log: MoveLog, progress: @Sendable (Int, Int) -> Void) -> UndoOutcome {
        var restored = 0
        var skipped: [MoveFailure] = []
        let total = log.records.count
        for (i, r) in log.records.reversed().enumerated() {
            defer { progress(i + 1, total) }
            guard fm.fileExists(atPath: r.to.path) else {
                skipped.append(MoveFailure(url: r.to, reason: "移動後に見つかりません"))
                continue
            }
            do {
                try fm.moveItem(at: r.to, to: uniqueDestination(for: r.from.lastPathComponent, in: r.from.deletingLastPathComponent()))
                restored += 1
            } catch {
                skipped.append(MoveFailure(url: r.to, reason: error.localizedDescription))
            }
        }
        for folder in log.createdFolders { removeIfEmpty(folder) }
        return UndoOutcome(restored: restored, skipped: skipped)
    }

    private func removeIfEmpty(_ folder: URL) {
        guard let items = try? fm.contentsOfDirectory(atPath: folder.path),
              items.allSatisfy({ $0 == ".DS_Store" }) else { return }
        if items.isEmpty == false { try? fm.removeItem(at: folder.appendingPathComponent(".DS_Store")) }
        rmdir(folder.path) // fails on a non-empty directory, so it can never delete content
    }
}
