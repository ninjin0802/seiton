public enum Genre: Hashable, Codable, Sendable {
    case topic(String), group(String)
    case screenshot, code, document, image, video, audio, archive, installer, other

    public var folderName: String {
        switch self {
        case .topic(let n), .group(let n): n
        case .screenshot: "スクショ"
        case .code: "コード"
        case .document: "書類"
        case .image: "画像"
        case .video: "動画"
        case .audio: "音声"
        case .archive: "圧縮ファイル"
        case .installer: "インストーラ"
        case .other: "その他"
        }
    }

    public static let typeGenres: [Genre] = [.code, .document, .image, .video, .audio, .archive, .installer, .other]
}
