import Foundation

public struct DictionaryStore: Sendable {
    private let file: URL

    public init(directory: URL = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Seiton")) {
        file = directory.appendingPathComponent("dictionary.json")
    }

    /// Defaults when the file is missing or corrupt.
    public func load() -> TopicDictionary {
        guard let data = try? Data(contentsOf: file),
              let d = try? JSONDecoder().decode(TopicDictionary.self, from: data) else { return .defaults }
        return d.sanitized()
    }

    public func save(_ d: TopicDictionary) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(d.sanitized()).write(to: file, options: .atomic)
    }

    public func reset() throws {
        if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
    }
}
