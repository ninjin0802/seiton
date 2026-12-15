import Foundation
import Observation

public enum Phase: Equatable, Sendable {
    case idle
    case scanning(done: Int, total: Int, current: String)
    case review
    case moving(done: Int, total: Int)
    case finished(moved: Int, folders: Int, failures: Int)
    case undone(restored: Int, skipped: Int)
}

@MainActor @Observable
public final class AppModel {
    public private(set) var phase: Phase = .idle
    public private(set) var fileCount = 0
    public var moves: [PlannedMove] = []
    public private(set) var canUndo = false
    public private(set) var lastFailures: [MoveFailure] = []
    public private(set) var dictionary: TopicDictionary
    public private(set) var undoLogError: String?

    private let desktop: URL
    private let extractor: any TextExtracting
    private let dictionaryStore: DictionaryStore
    private let logStore: MoveLogStore
    private let factsReader: @Sendable (URL) -> FileFacts

    public init(desktop: URL, extractor: any TextExtracting, dictionaryStore: DictionaryStore, logStore: MoveLogStore,
                factsReader: @escaping @Sendable (URL) -> FileFacts = FileFacts.read) {
        self.desktop = desktop
        self.extractor = extractor
        self.dictionaryStore = dictionaryStore
        self.logStore = logStore
        self.factsReader = factsReader
        dictionary = dictionaryStore.load()
        refreshUndoState()
        refreshCount()
    }

    private func refreshUndoState() {
        do {
            canUndo = try (logStore.load()?.records.isEmpty == false)
            undoLogError = nil
        } catch {
            canUndo = false
            undoLogError = "元に戻す記録を読み込めませんでした"
        }
    }

    public func refreshCount() {
        fileCount = (try? DesktopScanner().candidates(in: desktop).count) ?? 0
    }

    public var includedCount: Int { moves.filter(\.isIncluded).count }

    public func count(of genre: Genre) -> Int { moves.filter { $0.isIncluded && $0.genre == genre }.count }

    /// Dictionary topics, then topics still in `moves` that the dictionary no longer has (edited mid-review).
    private var topicGenres: [Genre] {
        var out = dictionary.topics.map { Genre.topic($0.name) }
        for m in moves { if case .topic = m.genre, !out.contains(m.genre) { out.append(m.genre) } }
        return out
    }

    public var genresInReview: [Genre] {
        let present = Set(moves.map(\.genre))
        let topics = topicGenres.filter(present.contains)
        let groups = present.compactMap { g -> String? in if case .group(let n) = g { n } else { nil } }
            .sorted().map { Genre.group($0) }
        return (topics + groups + [.screenshot] + Genre.typeGenres).filter(present.contains)
    }

    public var availableGenres: [Genre] {
        let groups = Set(moves.compactMap { m -> String? in if case .group(let n) = m.genre { n } else { nil } })
        return topicGenres + groups.sorted().map { Genre.group($0) }
            + [.screenshot] + Genre.typeGenres
    }

    public func updateDictionary(_ d: TopicDictionary) {
        try? dictionaryStore.save(d)
        dictionary = dictionaryStore.load()
    }

    public func resetDictionary() {
        try? dictionaryStore.reset()
        dictionary = dictionaryStore.load()
    }

    private var isBusy: Bool {
        switch phase { case .scanning, .moving: true; default: false }
    }

    public func startScan() async {
        guard !isBusy else { return }
        dictionary = dictionaryStore.load()
        let urls = (try? DesktopScanner().candidates(in: desktop)) ?? []
        fileCount = urls.count
        guard !urls.isEmpty else { phase = .idle; return }
        phase = .scanning(done: 0, total: urls.count, current: "")
        let classifier = Classifier(dictionary: dictionary, extractor: extractor)
        let reader = factsReader
        var genres = [Genre](repeating: .other, count: urls.count)
        await withTaskGroup(of: (Int, Genre).self) { group in
            var next = 0, done = 0
            func add() {
                let i = next; next += 1
                group.addTask { (i, await classifier.classify(reader(urls[i]))) }
            }
            for _ in 0..<min(ProcessInfo.processInfo.activeProcessorCount, urls.count) { add() }
            while let (i, g) = await group.next() {
                genres[i] = g
                done += 1
                phase = .scanning(done: done, total: urls.count, current: urls[i].lastPathComponent)
                if next < urls.count { add() }
            }
        }
        let grouped = NameGrouper.apply(zip(urls, genres).map { (url: $0, genre: $1) })
        moves = zip(urls, grouped).map { PlannedMove(source: $0, genre: $1) }
        phase = .review
    }

    public func cancelReview() {
        moves = []
        phase = .idle
        refreshCount()
    }

    public func confirmMove() async {
        guard phase == .review, includedCount > 0 else { return }
        let plan = moves, desktop = desktop, store = logStore
        let previous = try? logStore.load()
        phase = .moving(done: 0, total: includedCount)
        let outcome = await Task.detached {
            Mover().execute(plan, into: desktop, store: store) { done, total in
                Task { @MainActor in self.progressMoving(done, total) }
            }
        }.value
        // Nothing moved: Mover's empty log must not replace the previous run's undo.
        if outcome.log.records.isEmpty {
            if let previous { try? logStore.save(previous) } else { logStore.clear() }
        }
        let folders = Set(outcome.log.records.map { $0.to.deletingLastPathComponent() }).count
        lastFailures = outcome.failures
        moves = []
        phase = .finished(moved: outcome.log.records.count, folders: folders, failures: outcome.failures.count)
        refreshUndoState()
        refreshCount()
    }

    public func undoLast() async {
        guard !isBusy else { return }
        guard let log = try? logStore.load() else { refreshUndoState(); return }
        phase = .moving(done: 0, total: log.records.count)
        let outcome = await Task.detached {
            Mover().undo(log) { _, _ in }
        }.value
        // Keep records that weren't restored so those files can still be found / undone later.
        let skipped = Set(outcome.skipped.map(\.url))
        let left = log.records.filter { skipped.contains($0.to) }
        if left.isEmpty {
            logStore.clear()
        } else {
            let folders = log.createdFolders.filter { FileManager.default.fileExists(atPath: $0.path) }
            try? logStore.save(MoveLog(records: left, createdFolders: folders, date: log.date))
        }
        lastFailures = outcome.skipped
        phase = .undone(restored: outcome.restored, skipped: outcome.skipped.count)
        refreshUndoState()
        refreshCount()
    }

    private func progressMoving(_ done: Int, _ total: Int) {
        if case .moving = phase { phase = .moving(done: done, total: total) }
    }
}
