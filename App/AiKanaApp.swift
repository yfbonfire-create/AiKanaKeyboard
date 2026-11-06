import SwiftUI

private enum PhraseStore {
    static let suiteName = "group.jp.aikana.keyboard.shared"
    static let key = "AiKana.savedPhrases.v1"
    static var defaults: UserDefaults? {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName) != nil else {
            return nil
        }
        return UserDefaults(suiteName: suiteName)
    }

    static let defaultsList = [
        "お世話になっております。",
        "よろしくお願いいたします。",
        "後ほどご連絡いたします。"
    ]

    static func load() -> [String] {
        defaults?.stringArray(forKey: key) ?? defaultsList
    }

    static func save(_ phrases: [String]) {
        defaults?.set(phrases, forKey: key)
    }
}

@main
struct AiKanaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var phrases: [String] = PhraseStore.load()
    @State private var showingAddPhrase = false
    @State private var newPhrase = ""
    @State private var showingGroupWarning = PhraseStore.defaults == nil

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("定型文")
                            .font(.title2.bold())
                        Text("並べ替え・削除・追加ができます")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("\(phrases.count)件")
                        .font(.subheadline.monospacedDigit())
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                .padding(.vertical, 12)

                if phrases.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "text.badge.plus")
                            .font(.system(size: 36))
                            .foregroundColor(.secondary)
                        Text("定型文がありません")
                            .font(.headline)
                        Text("右上の＋から定型文を追加できます")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(phrases.indices, id: \.self) { index in
                            HStack(spacing: 12) {
                                Text(String(format: "%02d", index + 1))
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(.secondary)
                                    .frame(width: 26, alignment: .trailing)
                                Text(phrases[index])
                                    .font(.body)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                            }
                            .padding(.vertical, 5)
                        }
                        .onMove(perform: movePhrases)
                        .onDelete(perform: deletePhrases)
                    }
                    .listStyle(.plain)
                }

                if showingGroupWarning {
                    Text("共有領域を利用できません。App Groupsの署名設定を確認してください。")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(8)
                }
            }
            .navigationTitle("AiKanaKeyboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        newPhrase = ""
                        showingAddPhrase = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("定型文を追加")
                }
            }
            .alert("定型文を追加", isPresented: $showingAddPhrase) {
                TextField("登録する文章", text: $newPhrase)
                Button("追加") { addPhrase() }
                Button("キャンセル", role: .cancel) { }
            } message: {
                Text("追加した定型文はキーボードの定型文一覧にも表示されます。")
            }
            .onAppear(perform: reloadPhrases)
        }
    }

    private func movePhrases(from source: IndexSet, to destination: Int) {
        phrases.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    private func deletePhrases(at offsets: IndexSet) {
        phrases.remove(atOffsets: offsets)
        persist()
    }

    private func addPhrase() {
        let value = newPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        phrases.append(value)
        persist()
    }

    private func reloadPhrases() {
        phrases = PhraseStore.load()
        showingGroupWarning = PhraseStore.defaults == nil
    }

    private func persist() {
        PhraseStore.save(phrases)
        showingGroupWarning = PhraseStore.defaults == nil
    }
}
