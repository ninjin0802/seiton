import Testing
import Foundation
@testable import SeitonCore

@Suite struct NameGrouperTests {
    @Test(arguments: [
        ("Seiton企画_v2.pdf", "Seiton企画"),
        ("Seiton企画_final.md", "Seiton企画"),
        ("A社提案_2026-12-15 (2).pptx", "A社提案"),
        ("memo 3.txt", "memo"),
        ("【確定】見積_A社.xlsx", "見積_A社"),
        ("backup_v1.tar.gz", "backup"),
        ("finalize.txt", "finalize"),
        ("確定申告_2026.pdf", "確定申告"),
        ("企画_最終版.docx", "企画"),
    ])
    func stemExamples(name: String, expected: String) {
        #expect(NameGrouper.stem(of: name) == expected)
    }

    @Test(arguments: ["image (3).png", "IMG_2034.png", "x.pdf", "名称未設定 2.txt", "スクリーンショット 2.png"])
    func stemNil(name: String) {
        #expect(NameGrouper.stem(of: name) == nil)
    }

    private func items(_ xs: [(String, Genre)]) -> [(url: URL, genre: Genre)] {
        xs.map { (URL(fileURLWithPath: "/tmp/\($0.0)"), $0.1) }
    }

    @Test func groupsTwoOrMore() {
        let r = NameGrouper.apply(items([("Seiton企画_v2.pdf", .document), ("seiton企画_final.md", .document), ("a.png", .image)]))
        #expect(r == [.group("Seiton企画"), .group("Seiton企画"), .image])
    }

    @Test func singleFileNotGrouped() {
        #expect(NameGrouper.apply(items([("Seiton企画_v2.pdf", .document)])) == [.document])
    }

    @Test func topicsAndScreenshotsNotRegrouped() {
        let input: [(String, Genre)] = [("報告書_v1.docx", .topic("報告書")), ("報告書_v2.docx", .topic("報告書")),
                                        ("スクリーンショット 1.png", .screenshot), ("スクリーンショット 2.png", .screenshot)]
        #expect(NameGrouper.apply(items(input)) == input.map(\.1))
    }

    @Test func katakanaGroupNameKept() {
        let r = NameGrouper.apply(items([("Seitonプロジェクト_v2.pdf", .document), ("Seitonプロジェクト_final.md", .document)]))
        #expect(r == [.group("Seitonプロジェクト"), .group("Seitonプロジェクト")])
    }
}
