import SwiftUI
import UIKit

private enum PhraseStore {
    static let key = "AiKana.savedPhrases.v1"
    static let transferPrefix = "AIKANA_PHRASES_V1:"
    static let defaultsList = [
        "お世話になっております。",
        "よろしくお願いいたします。",
        "後ほどご連絡いたします。"
    ]

    static func load() -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? defaultsList
    }

    static func save(_ phrases: [String]) {
        UserDefaults.standard.set(phrases, forKey: key)
    }

    static func transferText(_ phrases: [String]) -> String? {
        guard let data = try? JSONEncoder().encode(phrases),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return transferPrefix + json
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
    @State private var showingSyncAlert = false
    @State private var newPhrase = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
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
                    Button {
                        if let text = PhraseStore.transferText(phrases) {
                            UIPasteboard.general.string = text
                            showingSyncAlert = true
                        }
                    } label: {
                        Label("キーボードへ反映", systemImage: "arrowshape.turn.up.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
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
            .alert("キーボードへの反映準備ができました", isPresented: $showingSyncAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("クリップボードを一時的に使用しました。AiKanaのキーボードを開き、「定型文」→「同期」をタップしてください。")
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
    }

    private func persist() {
        PhraseStore.save(phrases)
    }
}
