import Foundation

public enum NameGrouper {
    private static let seps = #"_\-. 【】\[\]()"#
    // Latin tokens must stand alone between separators; Japanese tokens may match as substrings.
    private static let tokens = "(?<![^\(seps)])(?:v\\d+|final|copy|draft)(?![^\(seps)])|最終版?|確定|コピー|修正版?"
    private static let rules: [NSRegularExpression] = [
        #"\d{4}[-_.]?\d{1,2}[-_.]?\d{1,2}"#,
        #"\d{4}年\d{1,2}月(\d{1,2}日)?"#,
        tokens,
        #"\(\d+\)"#,
        #"[ _\-]\d+$"#,
    ].map { try! NSRegularExpression(pattern: $0, options: .caseInsensitive) }
    private static let trimSet = CharacterSet(charactersIn: "_-. 　【】[]()")
    private static let generic: Set<String> = ["image", "img", "untitled", "output", "file", "download", "document",
        "screenshot", "main", "index", "test", "temp", "new", "無題", "名称未設定", "スクリーンショット", "画像", "資料"]

    public static func stem(of fileName: String) -> String? {
        var s = NameNormalizer.normalize(fileName)
        let lower = s.lowercased()
        if let ext = [".tar.gz", ".tar.bz2", ".tar.xz"].first(where: { lower.hasSuffix($0) }) {
            s = String(s.dropLast(ext.count))
        } else {
            s = (s as NSString).deletingPathExtension
        }
        var prev: String
        repeat {
            prev = s
            for r in rules {
                s = r.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
            }
            s = s.trimmingCharacters(in: trimSet)
        } while s != prev
        return s.count < 2 || generic.contains(s.lowercased()) ? nil : s
    }

    public static func apply(_ items: [(url: URL, genre: Genre)]) -> [Genre] {
        let stems = items.map { Genre.typeGenres.contains($0.genre) ? stem(of: $0.url.lastPathComponent) : nil }
        var counts: [String: Int] = [:]
        var names: [String: String] = [:]
        for s in stems.compactMap({ $0 }) {
            counts[s.lowercased(), default: 0] += 1
            if names[s.lowercased()] == nil { names[s.lowercased()] = s }
        }
        return zip(items, stems).map { item, s in
            guard let k = s?.lowercased(), counts[k]! >= 2 else { return item.genre }
            return .group(names[k]!)
        }
    }
}
