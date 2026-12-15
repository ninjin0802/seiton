import Foundation
import Testing
@testable import SeitonCore

@Suite struct TopicDictionaryTests {
    private let d = TopicDictionary.defaults

    @Test func absoluteRuleAnywhereInName() {
        for n in ["2026年12月_A社向け_報告書_最終版 (2)", "【確定】報告書", "報告書", "xx報告書yy"] {
            #expect(d.match(n) == "報告書", "\(n)")
        }
    }

    @Test func matchesNFDAndFullWidth() {
        #expect(d.match(NameNormalizer.normalize("レポート".decomposedStringWithCanonicalMapping)) == "報告書")
        #expect(d.match("レポート".decomposedStringWithCanonicalMapping) == "報告書")
        #expect(d.match(NameNormalizer.normalize("ＲＥＰＯＲＴ_12月")) == "報告書")
        #expect(d.match("ＲＥＰＯＲＴ_12月") == "報告書")
    }

    @Test func englishIsWholeWordCaseInsensitive() {
        #expect(d.match("Report_v2") == "報告書")
        #expect(d.match("monthly-REPORT") == "報告書")
        #expect(d.match("reporter") == nil)
        #expect(d.match("specimen") == nil)
        #expect(d.match("final.spec") == "仕様書")
        #expect(d.match("日本語report") == "報告書")
    }

    @Test func englishSkippedWhenNotAllowed() {
        #expect(d.match("invoice_model", allowEnglish: false) == nil)
        #expect(d.match("請求書_model", allowEnglish: false) == "請求書")
    }

    @Test func firstTopicWins() {
        #expect(d.match("報告書と請求書") == "報告書")
    }

    @Test func defaultsContent() {
        #expect(d.topics.map(\.name) == ["報告書", "議事録", "企画書", "仕様書", "契約書", "見積書", "請求書", "領収書", "マニュアル"])
        #expect(d.topics.first { $0.name == "見積書" }?.words == ["見積書", "見積", "quotation", "estimate"])
    }

    @Test func sanitizeDropsEmptyAndDuplicates() {
        let s = TopicDictionary(topics: [
            Topic(name: " ", words: ["a"]),
            Topic(name: "X", words: [" ", "foo", "FOO", "bar"]),
            Topic(name: "Y", words: []),
        ]).sanitized()
        #expect(s.topics.map(\.name) == ["X"])
        #expect(s.topics[0].words == ["foo", "bar"])
    }

    @Test func sanitizeMergesSameName() {
        let s = TopicDictionary(topics: [
            Topic(name: "X", words: ["a"]), Topic(name: "X ", words: ["A", "b"]),
        ]).sanitized()
        #expect(s.topics.count == 1)
        #expect(s.topics[0].words == ["a", "b"])
    }

    private func tmp() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    @Test func storeRoundTripAndReset() throws {
        let store = DictionaryStore(directory: tmp())
        let custom = TopicDictionary(topics: [Topic(name: "Seiton企画", words: ["Seiton"])])
        try store.save(custom)
        #expect(store.load() == custom.sanitized())
        try store.reset()
        #expect(store.load() == .defaults)
    }

    @Test func corruptFileFallsBackToDefaults() throws {
        let dir = tmp()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try "{not json".write(to: dir.appendingPathComponent("dictionary.json"), atomically: true, encoding: .utf8)
        #expect(DictionaryStore(directory: dir).load() == .defaults)
    }

    @Test func loadSanitizesHandEditedFile() throws {
        let dir = tmp()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let json = """
        {"topics":[
          {"id":"00000000-0000-0000-0000-000000000001","name":"X","words":["foo"," ","FOO","bar"]},
          {"id":"00000000-0000-0000-0000-000000000002","name":" ","words":["a"]}
        ]}
        """
        try json.write(to: dir.appendingPathComponent("dictionary.json"), atomically: true, encoding: .utf8)
        let d = DictionaryStore(directory: dir).load()
        #expect(d.topics.map(\.name) == ["X"])
        #expect(d.topics[0].words == ["foo", "bar"])
    }

    @Test func normalizeKeepsKatakanaFullWidth() {
        #expect(NameNormalizer.normalize("Seitonプロジェクト") == "Seitonプロジェクト")
        #expect(NameNormalizer.normalize("ＲＥＰＯＲＴ") == "REPORT")
        #expect(NameNormalizer.normalize("a\u{3000}b") == "a b")
    }
}
