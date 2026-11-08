import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@main
struct GoogleLatinTests {
    static func main() throws {
        for input in ["あんどろいど", "アンドロイド", "ｱﾝﾄﾞﾛｲﾄﾞ"] {
            precondition(AiKanaLatinCandidates.candidates(for: input).contains("Android"))
            precondition(AiKanaGoogleCandidates.isEligible(input))
            precondition(AiKanaGoogleCandidates.queryReading(for: input) == "あんどろいど")
            let request = try AiKanaGoogleCandidates.request(for: input)
            let url = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
            precondition(url.scheme == "https" && url.host == "www.google.com")
            precondition(url.path == "/transliterate")
            precondition(Set(url.queryItems!.map(\.name)) == Set(["langpair", "text"]))
            precondition(url.queryItems!.first { $0.name == "text" }!.value == "あんどろいど")
            precondition(request.httpMethod == "GET" && request.httpBody == nil)
            precondition(request.httpShouldHandleCookies == false)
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

        for invalid in ["", "、", "abc", "かな\n", "か,な", "か，な", String(repeating: "あ", count: 129)] {
            precondition(!AiKanaGoogleCandidates.isEligible(invalid))
            do { _ = try AiKanaGoogleCandidates.request(for: invalid); preconditionFailure("Invalid request accepted") }
            catch {}
        }
        let single = Data(#"[["あんどろいど",["Android","アンドロイド","Android"]]]"#.utf8)
        precondition(tryDecode(single, "アンドロイド") == ["Android", "アンドロイド"])
        let multiple = Data(#"[["あんどろいど",["Android","アンドロイド"]],["です",["です","デス"]]]"#.utf8)
        let full = try AiKanaGoogleCandidates.decode(multiple, reading: "あんどろいどです")
        precondition(full == ["Androidです", "アンドロイドです", "Androidデス"])
        precondition(!full.contains("Android") && !full.contains("です"))
        let emptyOptions = Data(#"[["かな",[]]]"#.utf8)
        precondition(tryDecode(emptyOptions, "かな") == ["かな"])
        for malformed in ["[]", "{}", "null", #"[["べつのよみ",["違う"]]]"#, #"[["かな",42]]"#] {
            do {
                _ = try AiKanaGoogleCandidates.decode(Data(malformed.utf8), reading: "かな")
                preconditionFailure("Mismatched/malformed response accepted")
            } catch {}
        }
        let local = ["仮名", "かな", "カナ"]
        let remote = ["仮名", "佳名", "佳名", "かな"]
        let combined = AiKanaGoogleCandidates.merge(local: local, network: remote)
        precondition(combined == ["仮名", "佳名", "かな", "カナ"])
        precondition(AiKanaGoogleCandidates.additions(["仮名", "かな"], excluding: local).isEmpty)
        precondition(AiKanaGoogleCandidates.additions((0..<200).map(String.init), excluding: []).count == 60)
        print("GOOGLE_CANDIDATE_RULES_PASS: manual request shape, no cookies, segment preservation, limits and deduplication")
    }

    static func tryDecode(_ data: Data, _ reading: String) -> [String] {
        try! AiKanaGoogleCandidates.decode(data, reading: reading)
    }
}
