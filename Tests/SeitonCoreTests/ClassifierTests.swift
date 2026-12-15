import Foundation
import Testing
import UniformTypeIdentifiers
@testable import SeitonCore

actor Asked {
    var names: [String] = []
    func add(_ n: String) { names.append(n) }
}

struct FakeExtractor: TextExtracting {
    var texts: [String: String] = [:]
    let asked = Asked()
    func text(of url: URL, type: UTType) async -> String? {
        await asked.add(url.lastPathComponent)
        return texts[url.lastPathComponent]
    }
}

private func facts(_ name: String, screen: Bool = false, local: Bool = true) -> FileFacts {
    let url = URL(fileURLWithPath: "/tmp/\(name)")
    return FileFacts(url: url, type: UTType(filenameExtension: url.pathExtension),
                     isScreenCapture: screen, isLocallyAvailable: local)
}

@Suite struct ClassifierTests {
    private func make(_ texts: [String: String] = [:], dictionary: TopicDictionary = .defaults) -> (Classifier, FakeExtractor) {
        let e = FakeExtractor(texts: texts)
        return (Classifier(dictionary: dictionary, extractor: e), e)
    }

    @Test func nameBeatsEverything() async {
        let (c, _) = make()
        #expect(await c.classify(facts("報告書.png", screen: true)) == .topic("報告書"))
        #expect(await c.classify(facts("報告書_draft.py")) == .topic("報告書"))
    }

    @Test func englishNameNotAppliedToCode() async {
        let (c, _) = make()
        #expect(await c.classify(facts("invoice_model.py")) == .code)
        #expect(await c.classify(facts("invoice_2026.pdf")) == .topic("請求書"))
    }

    @Test func screenshotSecond() async {
        let (c, _) = make(["image (3).png": "請求書"])
        #expect(await c.classify(facts("image (3).png", screen: true)) == .screenshot)
    }

    @Test func contentDictionary() async {
        let (c, _) = make(["output_final_v2.pdf": "ご請求 請求書", "image (3).png": "RECEIPT #1"])
        #expect(await c.classify(facts("output_final_v2.pdf")) == .topic("請求書"))
        #expect(await c.classify(facts("image (3).png")) == .topic("領収書"))
    }

    @Test func neverReadsCodeOfficeOrCloudOnly() async {
        let t = ["fixture.json": "請求書", "data.xlsx": "請求書", "cloud.pdf": "請求書"]
        let (c, e) = make(t)
        #expect(await c.classify(facts("fixture.json")) == .code)
        #expect(await c.classify(facts("data.xlsx")) == .document)
        #expect(await c.classify(facts("cloud.pdf", local: false)) == .document)
        #expect(await e.asked.names.isEmpty)
    }

    @Test func nilTextFallsThroughToType() async {
        let (c, _) = make()
        #expect(await c.classify(facts("x1.png")) == .image)
        #expect(await c.classify(facts("x1.pdf")) == .document)
    }

    @Test func typeTable() async {
        let (c, _) = make()
        let table: [(String, Genre)] = [
            ("a.mov", .video), ("a.mp3", .audio), ("a.zip", .archive), ("a.tar.gz", .archive),
            ("a.dmg", .installer), ("a.pkg", .installer), ("Tool.app", .installer),
            ("a.md", .document), ("a.xyz", .other),
        ]
        for (n, g) in table { #expect(await c.classify(facts(n)) == g, "\(n)") }
    }

    @Test func htmlIsDocumentClassifiedByTitleAndText() async {
        let (c, e) = make(["page.html": "定例会議の議事録"])
        #expect(await c.classify(facts("report.html")) == .topic("報告書"))
        #expect(await c.classify(facts("page.html")) == .topic("議事録"))
        #expect(await c.classify(facts("index.htm")) == .document)
        #expect(await e.asked.names.contains("page.html"))
    }

    @Test func customTopic() async {
        var d = TopicDictionary.defaults
        d.topics.append(Topic(name: "Seiton企画", words: ["seiton"]))
        let (c, _) = make(dictionary: d)
        #expect(await c.classify(facts("seiton_notes.txt")) == .topic("Seiton企画"))
    }
}
