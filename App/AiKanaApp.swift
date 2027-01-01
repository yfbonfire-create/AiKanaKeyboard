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
    @State private var showingDictionarySources = false
    @State private var newPhrase = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("定型文")
                                .font(.title2.bold())
                            Text("横2列で表示・順番変更・削除")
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
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ], spacing: 8) {
                            ForEach(phrases.indices, id: \.self) { index in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(phrases[index])
                                        .font(.subheadline)
                                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .topLeading)
                                        .lineLimit(3)
                                    HStack(spacing: 12) {
                                        Text(String(index + 1))
                                            .font(.caption.monospacedDigit())
                                            .foregroundColor(.secondary)
                                        Spacer(minLength: 0)
                                        Button {
                                            movePhrase(at: index, by: -1)
                                        } label: {
                                            Image(systemName: "arrow.up")
                                        }
                                        .disabled(index == 0)
                                        Button {
                                            movePhrase(at: index, by: 1)
                                        } label: {
                                            Image(systemName: "arrow.down")
                                        }
                                        .disabled(index == phrases.count - 1)
                                        Button(role: .destructive) {
                                            phrases.remove(at: index)
                                            persist()
                                        } label: {
                                            Image(systemName: "trash")
                                        }
                                    }
                                    .font(.caption)
                                    .buttonStyle(.borderless)
                                }
                                .padding(10)
                                .background(Color(uiColor: .secondarySystemGroupedBackground))
                                .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 12)
                    }
                }
            }
            .navigationTitle("AiKanaKeyboard 2.8")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("辞書の出典") { showingDictionarySources = true }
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
            .sheet(isPresented: $showingDictionarySources) {
                NavigationView {
                    List {
                        Section("類語") {
                            Link("日本語WordNet 2.1（NICT・Bond Lab）",
                                 destination: URL(string: "https://bond-lab.github.io/wnja/jpn/downloads.html")!)
                            Link("WordNetのライセンス",
                                 destination: URL(string: "https://bond-lab.github.io/wnja/license.txt")!)
                        }
                        Section("言い換え") {
                            Link("Simple PPDB: Japanese（梶原智之・小町守）",
                                 destination: URL(string: "https://github.com/tmu-nlp/simple-jppdb#readme")!)
                            Text("Creative Commons Attribution-ShareAlike。原資料から表記とスコアを索引化。")
                        }
                        Section("人名・地名") {
                            Text("人名拡張：SudachiDict 20261015。Works Applications Co., Ltd.。Apache License 2.0。人名の読み・表記を抽出した索引を使用。")
                            Link("SudachiDict・ライセンス・出典",
                                 destination: URL(string: "https://github.com/WorksApplications/SudachiDict")!)
                            Text("JMnedict © Electronic Dictionary Research and Development Group。読みと表記を抽出・正規化した派生辞書は CC BY-SA 4.0。")
                            Link("JMnedictの資料",
                                 destination: URL(string: "https://www.edrdg.org/pub/Nihongo/enamdict_doc.html")!)
                            Link("EDRDGライセンス",
                                 destination: URL(string: "https://www.edrdg.org/edrdg/licence.html")!)
                            Link("国土地理院「地名集日本」",
                                 destination: URL(string: "https://www.gsi.go.jp/kihonjohochousa/gazetteer.html")!)
                            Text("国土地理院「地名集日本」を加工して作成。かなと表記を抽出し、正誤表を反映。")
                        }
                    }
                    .navigationTitle("辞書の出典")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("閉じる") { showingDictionarySources = false }
                        }
                    }
                }
            }
            .onAppear(perform: reloadPhrases)
        }
    }

    private func movePhrase(at index: Int, by offset: Int) {
        let target = index + offset
        guard phrases.indices.contains(index), phrases.indices.contains(target) else { return }
        phrases.swapAt(index, target)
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

