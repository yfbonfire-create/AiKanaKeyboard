import Foundation
@main struct LatinSentenceTests {
    static func main() throws {
        func trace(_ text: String) { FileHandle.standardError.write(Data((text + "\n").utf8)) }
        let real = CommandLine.arguments.count == 4
        func convert(_ reading: String) -> String {
            if real {
                let process = Process(), output = Pipe()
                process.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
                // Process.arguments may use filesystem Unicode normalization on
                // Darwin. Transport exact UTF-8 bytes as ASCII, as withCString
                // does in the production adapter.
                let hex = reading.precomposedStringWithCanonicalMapping.utf8.map { String(format: "%02x", $0) }.joined()
                process.arguments = [CommandLine.arguments[2], CommandLine.arguments[3], "convert-utf8-hex", hex]
                process.standardOutput = output
                process.standardError = FileHandle.nullDevice
                do { try process.run() } catch { fatalError("Native conversion could not start: \(error)") }
                let bytes = output.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                let lines = String(data: bytes, encoding: .utf8)?.split(separator: "\n") ?? []
                guard process.terminationStatus == 0,
                      let top = lines.first(where: { $0.hasPrefix("AIKANA_TOP=") }) else {
                    trace("NATIVE_CONVERSION_UNAVAILABLE chars=\(reading.count) status=\(process.terminationStatus): \(reading)")
                    // The adapter retains the reading when Mozc cannot convert a
                    // span. Long-span fallback is part of the production contract.
                    precondition(reading.count > 100, "Native conversion failed for a short span")
                    return reading
                }
                precondition(lines.contains(where: { String($0) == "AIKANA_INPUT_HEX=" + hex }), "Native test transport changed reading bytes")
                return String(top.dropFirst(11))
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
            trace("LATIN_SENTENCE_RESULT \(reading): \(result)")
            precondition(result.contains(expected) || result.contains(expected.replacingOccurrences(of: "聞く", with: "聴く")), "\(reading): \(result)")
        }
        if real {
            let decomposed = "ぶるーとぅーすでおんがくをきく".decomposedStringWithCanonicalMapping
            let values = AiKanaLatinSentence.candidates(for: decomposed, native: convert(decomposed), convert: convert)
            trace("DECOMPOSED_READING_RESULT \(values)")
            precondition(values.contains("Bluetoothで音楽を聞く") || values.contains("Bluetoothで音楽を聴く"))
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
        trace("LONG_SENTENCE_BEGIN")
        let result = AiKanaLatinSentence.candidates(for: long + "あんどろいどのわいふぁいせっていをかえる。", convert: convert)
        precondition(result.contains(convert(long) + "AndroidのWi-Fi" + convert("せっていをかえる。")))
        precondition(AiKanaLatinSentence.candidates(for: "😀わいふぁいのせってい。", convert: { $0 }).first == "😀Wi-Fiのせってい。")
        print(real ? "REAL_MOZC_JAPANESE_LATIN_LONG_SENTENCE_PASS" : "LATIN_SENTENCE_BOUNDARIES_NORMALIZATION_AND_NO_TRUNCATION_PASS")
    }
}
