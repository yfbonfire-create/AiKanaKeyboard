import SwiftUI

@main
struct AiKanaApp: App {
      var body: some Scene {
                WindowGroup {
                              ContentView()
                }
      }
}

struct ContentView: View {
      var body: some View {
                VStack(spacing: 20) {
                              Image(systemName: "keyboard")
                                  .font(.system(size: 64))
                                  .foregroundColor(.blue)

                              Text("AI日本語キーボード")
                                  .font(.title)
                                  .bold()

                              Text("設定アプリからキーボードを追加してください")
                                  .multilineTextAlignment(.center)
                }
                .padding()
      }
}
