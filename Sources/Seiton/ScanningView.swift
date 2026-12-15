import SwiftUI

/// Busy screen for both scanning ("読み取り中") and moving ("移動中").
struct ScanningView: View {
    let title: String
    let done: Int
    let total: Int
    var current: String = ""

    var body: some View {
        VStack(spacing: 12) {
            RingSpinner(size: 36).foregroundStyle(.tint)
            Text("\(title) \(done) / \(total)").font(.headline).monospacedDigit()
            Text(current.isEmpty ? " " : current)
                .foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.middle)
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .frame(width: 260)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
