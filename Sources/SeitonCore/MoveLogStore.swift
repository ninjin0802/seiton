import Foundation

public struct MoveLogStore: Sendable {
    private let directory: URL

    public init(directory: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Seiton")) {
        self.directory = directory
    }

    private var file: URL { directory.appendingPathComponent("last-run.json") }

    public func save(_ log: MoveLog) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        try enc.encode(log).write(to: file, options: .atomic)
    }

    /// nil when no log exists; throws when one exists but can't be read.
    public func load() throws -> MoveLog? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try dec.decode(MoveLog.self, from: Data(contentsOf: file))
    }

    public func clear() {
        try? FileManager.default.removeItem(at: file)
    }
}
