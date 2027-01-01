import Foundation
@main struct LatinSentenceTests {
    static func main() throws {
        let real = CommandLine.arguments.count == 4
        func convert(_ reading: String) -> String {
            if real {
                let process = Process(), output = Pipe()
                process.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
                process.arguments = [CommandLine.arguments[2], CommandLine.arguments[3], "convert", reading]
                process.standardOutput = output
                process.standardError = FileHandle.nullDevice
                do { try process.run() } catch { fatalError("Native conversion could not start: \(error)") }
                let bytes = output.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                precondition(process.terminationStatus == 0)
                let lines = String(data: bytes, encoding: .utf8)!.split(separator: "\n")
                return String(lines.first { $0.hasPrefix("AIKANA_TOP=") }!.dropFirst(11))
            }
            let words = ["のせってい": "の設定", "せっていをかえる": "設定を変える", "の": "の",
                         "きょうは": "今日は", "で": "で", "のせっていをかくにんする": "の設定を確認する",
                         "でおんがくをきく": "で音楽を聞く", "にほぞんする": "に保存する"]
            return words[reading] ?? reading
        }
        let cases = [
            ("わいふぁいのせってい", "Wi-Fiの設定"),
            ("あんどろいどのわいふぁいせっていをかえる", "AndroidのWi-Fi設定を変える"),
            ("きょうはあんどろいどでわいふぁいのせっていをかくにんする", "今日はAndroidでWi-Fiの設定を確認する"),
            ("ぶるーとぅーすでおんがくをきく", "Bluetoothで音楽を聞く"),
            ("ゆーえすびーにほぞんする", "USBに保存する")
        ]
        for (reading, expected) in cases {
            let result = AiKanaLatinSentence.candidates(for: reading, native: real ? convert(reading) : nil, convert: convert)
            precondition(result.contains(expected) || result.contains(expected.replacingOccurrences(of: "聞く", with: "聴く")), "\(reading): \(result)")
        }
        for input in ["おんらいん", "たのしむ", "ぱすわーど", "くらうど"] {
            precondition(AiKanaLatinSentence.pieces(for: input).isEmpty, input)
        }
        for input in ["ワイファイのせってい", "ﾜｲﾌｧｲのせってい"] {
            precondition(AiKanaLatinSentence.candidates(for: input, convert: convert).contains("Wi-Fiの設定"))
        }
        precondition(AiKanaLatinSentence.candidates(for: "ぶらうざのあっぷでーと", convert: convert).contains("browserのupdate"))
        precondition(AiKanaLatinSentence.candidates(for: "えっじでかく", native: "エッジで書く", convert: { $0 }).contains("Edgeで書く"))
        precondition(AiKanaLatinSentence.candidates(for: "ぴーしーのせってい", native: "AppClonerでPCの設定", convert: { $0 }).contains("AppClonerでPCの設定"))
        let long = String(repeating: "きょうはせっていをかくにんして", count: 9)
        let result = AiKanaLatinSentence.candidates(for: long + "あんどろいどのわいふぁいせっていをかえる。", convert: convert)
        precondition(result.contains(convert(long) + "AndroidのWi-Fi" + convert("せっていをかえる。")))
        precondition(AiKanaLatinSentence.candidates(for: "😀わいふぁいのせってい。", convert: { $0 }).first == "😀Wi-Fiのせってい。")
        print(real ? "REAL_MOZC_JAPANESE_LATIN_LONG_SENTENCE_PASS" : "LATIN_SENTENCE_BOUNDARIES_NORMALIZATION_AND_NO_TRUNCATION_PASS")
    }
}
