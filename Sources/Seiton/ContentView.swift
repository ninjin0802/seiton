import SeitonCore
import SwiftUI

struct ContentView: View {
    @Bindable var model: AppModel
    private let filterState = State<Genre?>(initialValue: nil)  // @State macro plugin is missing from CLT
    private var filter: Genre? { filterState.wrappedValue }

    var body: some View {
        NavigationSplitView {
            sidebar.navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 260)
        } detail: {
            detail.animation(.smooth, value: phaseKind)
        }
        .navigationTitle("Seiton")
        .onChange(of: phaseKind) { filterState.wrappedValue = nil }
        .onChange(of: model.genresInReview) { _, present in
            if let f = filter, !present.contains(f) { filterState.wrappedValue = nil }
        }
    }

    // Animate screen changes only; progress ticks must not re-run the transition (it disturbs the spinner).
    private var phaseKind: Int {
        switch model.phase {
        case .idle: 0
        case .scanning: 1
        case .review: 2
        case .moving: 3
        case .finished: 4
        case .undone: 5
        }
    }

    private enum Item: Hashable { case desktop, all, genre(Genre) }

    private var selection: Binding<Item?> {
        Binding {
            guard model.phase == .review else { return .desktop }
            return filter.map(Item.genre) ?? .all
        } set: { item in
            if case .genre(let g) = item { filterState.wrappedValue = g } else { filterState.wrappedValue = nil }
        }
    }

    private var sidebar: some View {
        List(selection: selection) {
            if model.phase == .review {
                Section("デスクトップ") {
                    row("desktop", .accentColor, "すべて", model.includedCount).tag(Item.all)
                    ForEach(model.genresInReview, id: \.self) { g in
                        row(g.iconName, g.color, g.folderName, model.count(of: g)).tag(Item.genre(g))
                    }
                }
            } else {
                row("desktop", .accentColor, "デスクトップ", nil).tag(Item.desktop)
            }
        }
    }

    private func row(_ icon: String, _ color: Color, _ title: String, _ count: Int?) -> some View {
        HStack {
            Label { Text(title) } icon: { SidebarIcon(name: icon, color: color) }
            Spacer()
            if let count { Text("\(count)").foregroundStyle(.secondary).monospacedDigit() }
        }
    }

    @ViewBuilder private var detail: some View {
        switch model.phase {
        case .idle: idle
        case .scanning(let done, let total, let current):
            ScanningView(title: "読み取り中", done: done, total: total, current: current)
        case .review: ReviewView(model: model, filter: filter)
        case .moving(let done, let total): ScanningView(title: "移動中", done: done, total: total)
        case .finished(let moved, let folders, _):
            FinishedView(model: model, message: "\(moved) 件を \(folders) つのフォルダに整頓しました", showUndo: true)
        case .undone(let restored, let skipped):
            FinishedView(model: model, message: "\(restored) 件を元に戻しました"
                + (skipped > 0 ? "\n\(skipped) 件は戻せませんでした" : ""))
        }
    }

    private var idle: some View {
        VStack(spacing: 16) {
            Icon("desktop", size: 56).foregroundStyle(.tint)
            Text("デスクトップ: \(model.fileCount) ファイル").font(.title2.weight(.semibold)).monospacedDigit()
            HStack {
                if model.canUndo {
                    Button { Task { await model.undoLast() } } label: {
                        Label { Text("元に戻す") } icon: { Icon("arrow-counter-clockwise") }
                    }
                }
                Button { Task { await model.startScan() } } label: {
                    Label { Text("整頓する") } icon: { Icon("magic-wand") }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(model.fileCount == 0)
            }
            .controlSize(.large)
            if let warning = model.undoLogError {
                Label { Text(warning) } icon: { Icon("warning-circle", size: 13) }
                    .font(.callout).foregroundStyle(.orange)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { model.refreshCount() }
    }
}

/// Genre-colored icon that turns white on an emphasized (accent) selection, like SF Symbols do.
private struct SidebarIcon: View {
    let name: String
    let color: Color
    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        Icon(name).foregroundStyle(prominence == .increased ? .white : color)
    }
}
