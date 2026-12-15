import Foundation
import UniformTypeIdentifiers

public protocol TextExtracting: Sendable {
    func text(of url: URL, type: UTType) async -> String?
}

public struct Classifier: Sendable {
    let dictionary: TopicDictionary
    let extractor: any TextExtracting

    public init(dictionary: TopicDictionary, extractor: any TextExtracting) {
        self.dictionary = dictionary
        self.extractor = extractor
    }

    public func classify(_ facts: FileFacts) async -> Genre {
        let name = NameNormalizer.normalize(facts.url.deletingPathExtension().lastPathComponent)
        let code = Self.isCode(facts)
        if let t = dictionary.match(name, allowEnglish: !code) { return .topic(t) }
        if facts.isScreenCapture { return .screenshot }
        if facts.isLocallyAvailable, !code, let type = facts.type,
           type.conforms(to: .pdf) || type.conforms(to: .image) || type.conforms(to: .plainText) || type.conforms(to: .html),
           !type.conforms(to: .json), !type.conforms(to: .commaSeparatedText),
           let text = await extractor.text(of: facts.url, type: type),
           let t = dictionary.match(NameNormalizer.normalize(text)) {
            return .topic(t)
        }
        return Self.typeGenre(facts)
    }

    private static func ext(_ f: FileFacts) -> String { f.url.pathExtension.lowercased() }

    public static func isCode(_ f: FileFacts) -> Bool {
        f.type?.conforms(to: .sourceCode) == true
            || ["py", "ts", "tsx", "js", "jsx", "rs", "swift", "go", "rb", "java", "kt", "c", "h", "cpp", "m",
                "sh", "json", "yaml", "yml", "toml", "css", "sql"].contains(ext(f))
    }

    public static func typeGenre(_ f: FileFacts) -> Genre {
        let t = f.type, e = ext(f)
        func conforms(_ types: UTType...) -> Bool { types.contains { t?.conforms(to: $0) == true } }
        if isCode(f) { return .code }
        if conforms(.pdf, .text, .rtf, .presentation, .spreadsheet)
            || ["doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "key", "numbers", "md", "csv"].contains(e) { return .document }
        if conforms(.image) { return .image }
        if conforms(.movie) { return .video }
        if conforms(.audio) { return .audio }
        // before archive: dmg/pkg conform to .archive
        if ["dmg", "pkg", "app"].contains(e) { return .installer }
        if conforms(.archive) || ["zip", "gz", "tgz", "7z", "rar", "xz", "bz2"].contains(e) { return .archive }
        return .other
    }
}
