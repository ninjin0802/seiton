import SeitonCore
import SwiftUI

extension Genre {
    private static let palette: [Color] = [.orange, .blue, .green, .indigo, .teal, .brown, .mint, .pink, .purple, .red, .gray]
    private static let topicIcons = [
        "報告書": "file-text", "議事録": "notepad", "企画書": "presentation-chart", "仕様書": "clipboard-text",
        "契約書": "handshake", "見積書": "calculator", "請求書": "receipt", "領収書": "money", "マニュアル": "book-open",
    ]

    var color: Color {
        switch self {
        // Stable across launches (Swift's hashValue is seeded per process).
        case .topic(let n): Self.palette[n.unicodeScalars.reduce(0) { $0 &+ Int($1.value) } % Self.palette.count]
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
