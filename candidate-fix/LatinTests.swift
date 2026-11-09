@main
struct LatinTests {
    static func main() {
        for input in ["あんどろいど", "アンドロイド", "ｱﾝﾄﾞﾛｲﾄﾞ"] {
            precondition(AiKanaLatinCandidates.candidates(for: input).contains("Android"))
        }
        let examples = ["あいふぉん": "iPhone", "うぃんどうず": "Windows",
                        "ゆーちゅーぶ": "YouTube", "わいふぁい": "Wi-Fi",
                        "ぶるーとぅーす": "Bluetooth", "えーぴーあい": "API",
                        "ぶらうざ": "browser", "きーぼーど": "keyboard"]
        for (reading, expected) in examples {
            precondition(AiKanaLatinCandidates.candidates(for: reading).contains(expected))
        }
        precondition(AiKanaLatinCandidates.candidates(for: "あんどろいど。").contains("Android。"))
        precondition(AiKanaLatinCandidates.candidates(for: "あんどろいどのせってい").isEmpty)
        let merged = AiKanaLatinCandidates.augment(reading: "あんどろいど",
                                                   local: ["アンドロイド", "Android", "あんどろいど"])
        precondition(merged.first == "アンドロイド" && merged[1] == "Android")
        precondition(Set(merged).count == merged.count)
        precondition(AiKanaLatinCandidates.entryCount >= 150)
        print("LATIN_SPELLINGS_PASS: \(AiKanaLatinCandidates.entryCount) readings; Android, iPhone, Windows, YouTube and more")
    }
}
