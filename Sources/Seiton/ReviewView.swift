import AppKit
import SeitonCore
import SwiftUI

struct ReviewView: View {
    @Bindable var model: AppModel
    let filter: Genre?

    private var rows: [PlannedMove] {
        guard let filter else { return model.moves }
        return model.moves.filter { $0.genre == filter }
    }

    // Rows are a filtered copy, so write back through the id.
    private func binding<T>(_ move: PlannedMove, _ key: WritableKeyPath<PlannedMove, T>) -> Binding<T> {
        Binding {
            model.moves.first { $0.id == move.id }?[keyPath: key] ?? move[keyPath: key]
        } set: { value in
            if let i = model.moves.firstIndex(where: { $0.id == move.id }) { model.moves[i][keyPath: key] = value }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Table(rows) {
                TableColumn("") { m in
                    Toggle("移動する", isOn: binding(m, \.isIncluded)).labelsHidden()
                }
                .width(24)
                TableColumn("ファイル") { m in
                    HStack(spacing: 8) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: m.source.path))
                            .resizable().frame(width: 20, height: 20)
                        Text(m.source.lastPathComponent).lineLimit(1).truncationMode(.middle)
                    }
                    .opacity(m.isIncluded ? 1 : 0.45)
                }
                TableColumn("移動先") { m in
                    Menu {
                        Picker("移動先", selection: binding(m, \.genre)) {
                            ForEach(model.availableGenres, id: \.self) { g in
                                Label { Text(g.folderName) } icon: { Icon(g.iconName) }.tag(g)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        GenreChip(genre: m.genre)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .accessibilityLabel("移動先: \(m.genre.folderName)")
                    .opacity(m.isIncluded ? 1 : 0.45)
                }
                .width(min: 140, ideal: 170)
            }
            Divider()
            HStack {
                Spacer()
                Button("キャンセル") { model.cancelReview() }
                    .keyboardShortcut(.cancelAction)
                Button("\(model.includedCount) 件を移動") { Task { await model.confirmMove() } }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.includedCount == 0)
            }
            .controlSize(.large)
            .padding(12)
        }
    }
}
