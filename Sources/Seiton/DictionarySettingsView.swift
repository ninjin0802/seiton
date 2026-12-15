import SeitonCore
import SwiftUI

/// Settings window: edit the theme dictionary (theme = folder name, words send a file there).
/// Edits go to a local draft and are committed at discrete points (word added/removed, name submitted
/// or unfocused, delete, reorder, window close) — committing per keystroke would let `sanitized()`
/// drop a new theme before it has a name and a word.
struct DictionarySettingsView: View {
    let model: AppModel
    // @State-free: the macro plugins are missing from Command Line Tools.
    private let draftState: State<[Topic]>
    private let newWordState = State<[UUID: String]>(initialValue: [:])
    private let confirmResetState = State(initialValue: false)
    @FocusState private var focusedName: UUID?

    init(model: AppModel) {
        self.model = model
        draftState = State(initialValue: model.dictionary.topics)
    }

    private var draft: [Topic] {
        get { draftState.wrappedValue }
        nonmutating set { draftState.wrappedValue = newValue }
    }

    /// Mover rejects empty names and names starting with "." (hidden folders); catch them here instead.
    static func isValidName(_ name: String) -> Bool {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !n.isEmpty && !n.hasPrefix(".")
    }

    /// Savable as-is. Incomplete themes live only in the draft.
    static func isComplete(_ t: Topic) -> Bool {
        isValidName(t.name) && t.words.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("ファイル名や中身にこれらの単語があると、テーマ名のフォルダへ整頓します。上のテーマほど優先されます。")
                .font(.callout).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 10)
            ScrollViewReader { proxy in
                List {
                    ForEach(draft) { topic in row(topic) }
                        .onMove { from, to in
                            draft.move(fromOffsets: from, toOffset: to)
                            commit()
                        }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
                .onChange(of: draft.count) { old, new in
                    guard new > old, let last = draft.last, last.name.isEmpty else { return }
                    // Next runloop: the new row must be laid out before List can scroll to it.
                    DispatchQueue.main.async {
                        proxy.scrollTo(last.id, anchor: .bottom)
                        focusedName = last.id
                    }
                }
            }
            Divider()
            HStack {
                Button { confirmResetState.wrappedValue = true } label: {
                    Label { Text("初期値に戻す") } icon: { Icon("arrow-counter-clockwise") }
                }
                Spacer()
                Button(action: addTheme) {
                    Label { Text("テーマを追加") } icon: { Icon("plus") }
                }
                .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
            .padding(12)
        }
        .frame(width: 560, height: 480)
        .confirmationDialog("辞書を初期値に戻しますか？", isPresented: confirmResetState.projectedValue) {
            Button("初期値に戻す", role: .destructive) {
                model.resetDictionary()
                draft = model.dictionary.topics
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("追加・変更したテーマと単語はすべて失われます。")
        }
        .onAppear { draft = model.dictionary.topics }
        .onDisappear(perform: commit)
    }

    private func row(_ topic: Topic) -> some View {
        let genre = Genre.topic(topic.name)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Icon(genre.iconName, size: 18)
                    .foregroundStyle(genre.color)
                    .frame(width: 30, height: 30)
                    .background(genre.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 7))
                TextField("テーマ名", text: nameBinding(topic.id), onEditingChanged: { if !$0 { commit() } })
                .textFieldStyle(.plain)
                .font(.headline)
                .focused($focusedName, equals: topic.id)
                .onSubmit(commit)
                Button { delete(topic.id) } label: { Icon("trash", size: 14) }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .help("テーマを削除")
                    .accessibilityLabel(topic.name.isEmpty ? "新しいテーマを削除" : "\(topic.name) を削除")
            }
            FlowLayout(spacing: 6) {
                ForEach(topic.words, id: \.self) { word in tag(word, topic: topic, color: genre.color) }
                TextField("単語を追加", text: newWordBinding(topic.id))
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .frame(width: 90)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .overlay(Capsule().strokeBorder(.tertiary, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
                    .onSubmit { addWord(to: topic.id) }
            }
            .padding(.leading, 40)
            if topic.name.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix(".") {
                hint("「.」で始まる名前は使えません", icon: "warning-circle", color: .orange)
            }
            if !Self.isValidName(topic.name), let saved = model.dictionary.topics.first(where: { $0.id == topic.id }) {
                hint("保存済みの名前「\(saved.name)」のままです", icon: nil, color: .secondary)
            } else if !Self.isComplete(topic) {
                hint(topic.name.trimmingCharacters(in: .whitespaces).isEmpty
                     ? "名前を入力すると保存されます" : "単語を追加すると保存されます",
                     icon: nil, color: .secondary)
            }
        }
        .padding(.vertical, 6)
    }

    private func tag(_ word: String, topic: Topic, color: Color) -> some View {
        HStack(spacing: 4) {
            Text(word).font(.callout)
            // The last word can't be removed: a wordless theme is dropped from disk (delete the theme instead).
            if topic.words.count > 1 {
                Button { removeWord(word, from: topic.id) } label: { Icon("trash", size: 10) }
                    .buttonStyle(.plain)
                    .help("単語を削除")
                    .accessibilityLabel("\(word) を削除")
            }
        }
        .foregroundStyle(color)
        .padding(.leading, 8).padding(.trailing, topic.words.count > 1 ? 6 : 8).padding(.vertical, 3)
        .background(color.opacity(0.15), in: Capsule())
    }

    private func hint(_ text: String, icon: String?, color: Color) -> some View {
        HStack(spacing: 4) {
            if let icon { Icon(icon, size: 12) }
            Text(text)
        }
        .font(.caption).foregroundStyle(color)
        .padding(.leading, 40)
    }

    // MARK: - Draft editing

    private func index(_ id: UUID) -> Int? { draft.firstIndex { $0.id == id } }

    private func nameBinding(_ id: UUID) -> Binding<String> {
        Binding {
            index(id).map { draft[$0].name } ?? ""
        } set: { value in
            if let i = index(id) { draftState.wrappedValue[i].name = value }
        }
    }

    private func newWordBinding(_ id: UUID) -> Binding<String> {
        Binding { newWordState.wrappedValue[id] ?? "" } set: { newWordState.wrappedValue[id] = $0 }
    }

    private func addTheme() {
        draft.append(Topic(name: "", words: []))
    }

    private func addWord(to id: UUID) {
        let word = (newWordState.wrappedValue[id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let i = index(id), !word.isEmpty else { return }
        if !draft[i].words.contains(word) { draftState.wrappedValue[i].words.append(word) }
        newWordState.wrappedValue[id] = ""
        commit()
    }

    private func removeWord(_ word: String, from id: UUID) {
        guard let i = index(id) else { return }
        draftState.wrappedValue[i].words.removeAll { $0 == word }
        commit()
    }

    private func delete(_ id: UUID) {
        draft.removeAll { $0.id == id }
        commit()
    }

    /// Saves the draft, then refreshes from the (sanitized) model, keeping incomplete themes in place.
    /// A saved theme whose name is being edited into something invalid keeps its last valid name on disk.
    private func commit() {
        let saved = model.dictionary.topics
        let payload = draft.compactMap { t -> Topic? in
            guard !Self.isValidName(t.name) else { return t }
            guard let old = saved.first(where: { $0.id == t.id }) else { return nil }
            var kept = t
            kept.name = old.name
            return kept
        }
        model.updateDictionary(TopicDictionary(topics: payload))
        draft = Self.merge(draft: draft, saved: model.dictionary.topics)
    }

    /// Draft order with saved versions swapped in; incomplete drafts kept; complete ones sanitize merged away dropped.
    static func merge(draft: [Topic], saved: [Topic]) -> [Topic] {
        var out = draft.compactMap { t in
            Self.isComplete(t) ? saved.first { $0.id == t.id } : t
        }
        out += saved.filter { s in !out.contains { $0.id == s.id } }
        return out
    }
}

/// Wraps children onto new lines when they run out of width (word tags).
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews)
        return CGSize(width: rows.map(\.maxX).max() ?? 0, height: rows.last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews) {
            for (i, x) in zip(row.indices, row.xs) {
                let size = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + row.y + (row.height - size.height) / 2),
                                  proposal: .unspecified)
            }
        }
    }

    private struct Row { var indices: [Int] = [], xs: [CGFloat] = [], y: CGFloat = 0, height: CGFloat = 0, maxX: CGFloat = 0 }

    private func arrange(width: CGFloat, _ subviews: Subviews) -> [Row] {
        var rows = [Row()]
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            var x = rows[rows.count - 1].maxX + (rows[rows.count - 1].indices.isEmpty ? 0 : spacing)
            if x + size.width > width && !rows[rows.count - 1].indices.isEmpty {
                let last = rows[rows.count - 1]
                rows.append(Row(y: last.y + last.height + spacing))
                x = 0
            }
            rows[rows.count - 1].indices.append(i)
            rows[rows.count - 1].xs.append(x)
            rows[rows.count - 1].maxX = x + size.width
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}
