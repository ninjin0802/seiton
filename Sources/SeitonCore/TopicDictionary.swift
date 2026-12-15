import Foundation

public struct Topic: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var words: [String]
    public init(name: String, words: [String]) {
        self.id = UUID()
        self.name = name
        self.words = words
    }
}

public struct TopicDictionary: Codable, Equatable, Sendable {
    public var topics: [Topic]

    public init(topics: [Topic]) { self.topics = topics }

    public static let defaults = TopicDictionary(topics: [
        Topic(name: "報告書", words: ["報告書", "レポート", "report"]),
        Topic(name: "議事録", words: ["議事録", "ミーティングメモ", "minutes"]),
        Topic(name: "企画書", words: ["企画書", "提案書", "proposal"]),
        Topic(name: "仕様書", words: ["仕様書", "要件定義", "spec", "specification"]),
        Topic(name: "契約書", words: ["契約書", "覚書", "contract", "agreement"]),
        Topic(name: "見積書", words: ["見積書", "見積", "quotation", "estimate"]),
        Topic(name: "請求書", words: ["請求書", "御請求", "invoice"]),
        Topic(name: "領収書", words: ["領収書", "レシート", "receipt"]),
        Topic(name: "マニュアル", words: ["マニュアル", "手順書", "取扱説明書", "manual"]),
    ])

    /// Name of the first topic (in order) having a word in `text`.
    /// Non-ASCII words match as substrings; ASCII words case-insensitively as whole words.
    public func match(_ text: String, allowEnglish: Bool = true) -> String? {
        let t = NameNormalizer.normalize(text)
        return topics.first { topic in
            topic.words.contains { Self.contains(t, NameNormalizer.normalize($0), allowEnglish) }
        }?.name
    }

    private static func contains(_ text: String, _ word: String, _ allowEnglish: Bool) -> Bool {
        if word.isEmpty { return false }
        guard word.allSatisfy(\.isASCII) else { return text.contains(word) }
        guard allowEnglish else { return false }
        func alnum(_ c: Character) -> Bool { c.isASCII && (c.isLetter || c.isNumber) }
        var from = text.startIndex
        while let r = text.range(of: word, options: .caseInsensitive, range: from..<text.endIndex) {
            let before = r.lowerBound > text.startIndex ? text[text.index(before: r.lowerBound)] : nil
            let after = r.upperBound < text.endIndex ? text[r.upperBound] : nil
            if !(before.map(alnum) ?? false) && !(after.map(alnum) ?? false) { return true }
            from = text.index(after: r.lowerBound)
        }
        return false
    }

    public func sanitized() -> TopicDictionary {
        var out: [Topic] = []
        for t in topics {
            let name = t.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty { continue }
            let words = t.words.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            if let i = out.firstIndex(where: { $0.name == name }) {
                out[i].words += words
            } else {
                var n = t; n.name = name; n.words = words
                out.append(n)
            }
        }
        return TopicDictionary(topics: out.compactMap { t in
            var seen = Set<String>()
            var n = t
            n.words = t.words.filter { seen.insert(NameNormalizer.normalize($0).lowercased()).inserted }
            return n.words.isEmpty ? nil : n
        })
    }
}
