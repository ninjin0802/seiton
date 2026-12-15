import SeitonCore
import SwiftUI

extension Genre {
    private static let topicIcons = [
        "報告書": "file-text", "議事録": "notepad", "企画書": "presentation-chart", "仕様書": "clipboard-text",
        "契約書": "handshake", "見積書": "calculator", "請求書": "receipt", "領収書": "money", "マニュアル": "book-open",
    ]

    // Topic hues avoid gray and every system color the fixed genres use (only green/cyan are left),
    // so a topic chip never looks like スクショ, 圧縮ファイル, その他, etc.
    private static let topicPalette: [Color] = [
        .green,
        .cyan,
        Color(hue: 0.25, saturation: 0.75, brightness: 0.70),  // lime
        Color(hue: 0.13, saturation: 0.90, brightness: 0.75),  // gold
        Color(hue: 0.40, saturation: 0.70, brightness: 0.55),  // forest
        Color(hue: 0.60, saturation: 0.55, brightness: 0.65),  // steel
        Color(hue: 0.72, saturation: 0.55, brightness: 0.85),  // violet
        Color(hue: 0.86, saturation: 0.70, brightness: 0.80),  // magenta
        Color(hue: 0.98, saturation: 0.75, brightness: 0.75),  // crimson
    ]
    private static let defaultTopicColors: [String: Int] = [
        "請求書": 0, "仕様書": 1, "議事録": 2, "見積書": 3, "契約書": 4,
        "報告書": 5, "企画書": 6, "マニュアル": 7, "領収書": 8,
    ]

    /// FNV-1a (64-bit) over UTF-8: stable across launches, unlike `hashValue`.
    static func fnv1a(_ s: String) -> UInt64 {
        s.utf8.reduce(0xcbf2_9ce4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
    }

    var color: Color {
        switch self {
        case .topic(let n):
            Self.topicPalette[Self.defaultTopicColors[n] ?? Int(Self.fnv1a(n) % UInt64(Self.topicPalette.count))]
        case .group: .mint
        case .screenshot: .orange
        case .code: .purple
        case .document: .blue
        case .image: .teal
        case .video: .pink
        case .audio: .red
        case .archive: .brown
        case .installer: .indigo
        case .other: .gray
        }
    }

    var iconName: String {
        switch self {
        case .topic(let n): Self.topicIcons[n] ?? "folder-simple"
        case .group: "folders"
        case .screenshot: "camera"
        case .code: "code"
        case .document: "file"
        case .image: "image"
        case .video: "film-strip"
        case .audio: "music-notes"
        case .archive: "file-archive"
        case .installer: "package"
        case .other: "question"
        }
    }
}

/// Capsule chip: genre icon + name on a 15% genre-colored background.
struct GenreChip: View {
    let genre: Genre

    var body: some View {
        HStack(spacing: 4) {
            Icon(genre.iconName, size: 13)
            Text(genre.folderName).font(.callout.weight(.semibold))
        }
        .foregroundStyle(genre.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(genre.color.opacity(0.15), in: Capsule())
    }
}
