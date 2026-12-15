import SeitonCore
import SwiftUI

/// Result screen after a move (`.finished`) or an undo (`.undone`).
struct FinishedView: View {
    let model: AppModel
    let message: String
    var showUndo = false

    var body: some View {
        VStack(spacing: 14) {
            Icon("check-circle", size: 48).foregroundStyle(.green)
            Text(message).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
            if !model.lastFailures.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(model.lastFailures, id: \.self) { f in
                            Text("\(f.url.lastPathComponent)（\((f.url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath)）— \(f.reason)")
                                .font(.callout).foregroundStyle(.secondary)
                                .lineLimit(1).truncationMode(.middle)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    Label { Text("\(model.lastFailures.count) 件を処理できませんでした") } icon: {
                        Icon("warning-circle").foregroundStyle(.orange)
                    }
                }
                .frame(maxWidth: 380)
            }
            HStack {
                if showUndo && model.canUndo {
                    Button { Task { await model.undoLast() } } label: {
                        Label { Text("元に戻す") } icon: { Icon("arrow-counter-clockwise") }
                    }
                }
                // cancelReview() is the model's way back to .idle (also refreshes the count).
                Button("完了") { model.cancelReview() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
