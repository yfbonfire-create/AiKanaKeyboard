import Foundation

/// Curated spelling alternatives, not translations or generated sentences.
/// This dictionary is local and never sends input anywhere.
enum AiKanaLatinCandidates {
    private static let entries: [String: [String]] = [
        "あんどろいど": ["Android", "android"],
        "あいふぉん": ["iPhone"], "あいふぉーん": ["iPhone"],
        "あいぱっど": ["iPad"], "あいぽっど": ["iPod"],
        "あいおーえす": ["iOS"], "まっく": ["Mac", "mac"],
        "まっくぶっく": ["MacBook"], "まっくおーえす": ["macOS"],
        "うぃんどうず": ["Windows"], "ういんどうず": ["Windows"],
        "りなっくす": ["Linux"], "うぶんつ": ["Ubuntu"], "うぶんとぅ": ["Ubuntu"],
        "ぐーぐる": ["Google"], "くろーむ": ["Chrome"],
        "ぐーぐるくろーむ": ["Google Chrome"], "さふぁり": ["Safari"],
        "ふぁいやーふぉっくす": ["Firefox"], "ふぁいあふぉっくす": ["Firefox"],
        "えっじ": ["Edge", "edge"], "ぶれいぶ": ["Brave", "brave"],
        "ぶれーぶ": ["Brave"], "ゆーちゅーぶ": ["YouTube"],
        "らいん": ["LINE", "line"], "ついったー": ["Twitter"],
        "いんすたぐらむ": ["Instagram"], "ふぇいすぶっく": ["Facebook"],
        "てぃっくとっく": ["TikTok"], "でぃすこーど": ["Discord"],
        "すらっく": ["Slack"], "てれぐらむ": ["Telegram"],
        "わっつあっぷ": ["WhatsApp"], "ずーむ": ["Zoom", "zoom"],
        "すかいぷ": ["Skype"], "ちーむず": ["Teams"],
        "じーめーる": ["Gmail"], "あうとるっく": ["Outlook"],
        "あっぷる": ["Apple", "apple"], "まいくろそふと": ["Microsoft"],
        "あまぞん": ["Amazon"], "ねっとふりっくす": ["Netflix"],
        "すぽてぃふぁい": ["Spotify"], "ぷれっくす": ["Plex", "PLEX"],
        "ぷれっくすあんぷ": ["Plexamp"], "らじこ": ["radiko"],
        "てぃーばー": ["TVer"], "ゆーねくすと": ["U-NEXT"],
        "あべま": ["ABEMA"], "でぃずにーぷらす": ["Disney+"],
        "あっぷるみゅーじっく": ["Apple Music"], "あまぞんみゅーじっく": ["Amazon Music"],
        "ぽっどきゃすと": ["Podcast", "podcast"], "ぷらいむびでお": ["Prime Video"],
        "かーぷれい": ["CarPlay"], "あんどろいどおーと": ["Android Auto"],
        "ぎっとはぶ": ["GitHub"], "ぎっと": ["Git", "git"],
        "くらうどふれあ": ["Cloudflare"], "ているすけーる": ["Tailscale"],
        "ぼいすぼっくす": ["VOICEVOX"], "さいどろーどりー": ["Sideloadly"],
        "おるとすとあ": ["AltStore"], "あるとすとあ": ["AltStore"],
        "おるとさーばー": ["AltServer"], "もずく": ["Mozc"],
        "おーぷんえーあい": ["OpenAI"], "ちゃっとじーぴーてぃー": ["ChatGPT"],
        "じぇみに": ["Gemini"], "こぱいろっと": ["Copilot"],
        "ぱいそん": ["Python", "python"], "すうぃふと": ["Swift", "swift"],
        "すいふと": ["Swift", "swift"], "ことりん": ["Kotlin"],
        "じゃば": ["Java"], "じゃばすくりぷと": ["JavaScript"],
        "たいぷすくりぷと": ["TypeScript"], "どっかー": ["Docker"],
        "えっくすこーど": ["Xcode"], "びじゅあるすたじお": ["Visual Studio"],
        "えくせる": ["Excel"], "わーど": ["Word", "word"],
        "ぱわーぽいんと": ["PowerPoint"], "のーしょん": ["Notion"],
        "ふぉとしょっぷ": ["Photoshop"], "いらすとれーたー": ["Illustrator"],
        "わいふぁい": ["Wi-Fi", "WiFi"], "わいふぁいー": ["Wi-Fi"],
        "ぶるーとぅーす": ["Bluetooth"], "ぶるーとぅす": ["Bluetooth"],
        "ゆーえすびー": ["USB"], "えいちでぃーえむあい": ["HDMI"],
        "じーぴーえす": ["GPS"], "じーぴーゆー": ["GPU"],
        "しーぴーゆー": ["CPU"], "えーあい": ["AI"],
        "えーぴーあい": ["API"], "ゆーあーるえる": ["URL"],
        "ぴーでぃーえふ": ["PDF"], "ぴーしー": ["PC"],
        "えすえすでぃー": ["SSD"], "えいちでぃーでぃー": ["HDD"],
        "えすでぃー": ["SD"], "えすえぬえす": ["SNS"],
        "えーでぃーびー": ["ADB"], "えーぴーけー": ["APK"],
        "あいぴーえー": ["IPA"], "えるあーるしー": ["LRC"],
        "じぇいそん": ["JSON"], "えいちてぃーえむえる": ["HTML"],
        "しーえすえす": ["CSS"], "えすきゅーえる": ["SQL"],
        "じっぷ": ["ZIP", "zip"], "じぇいぺぐ": ["JPEG"],
        "ぴんぐ": ["PNG", "ping"], "じふ": ["GIF"], "ぎふ": ["GIF"],
        "えむぴーすりー": ["MP3"], "えむぴーふぉー": ["MP4"],
        "おーけー": ["OK", "okay"], "いえす": ["yes", "YES"],
        "のー": ["no", "NO"], "はろー": ["hello", "Hello"],
        "さんきゅー": ["thank you", "Thank you"], "さんくす": ["thanks", "Thanks"],
        "ぐっど": ["good", "Good"], "ぐっどもーにんぐ": ["Good morning"],
        "ぐっどないと": ["Good night"], "はっぴー": ["happy", "Happy"],
        "ばーすでー": ["birthday"], "はっぴーばーすでー": ["Happy Birthday"],
        "うぇるかむ": ["welcome", "Welcome"], "そーりー": ["sorry", "Sorry"],
        "ぷりーず": ["please", "Please"], "すたーと": ["start", "Start"],
        "すとっぷ": ["stop", "Stop"], "ぷれい": ["play", "Play"],
        "ぽーず": ["pause"], "りぴーと": ["repeat"], "しゃっふる": ["shuffle"],
        "ねくすと": ["next", "Next"], "ばっく": ["back", "Back"],
        "ほーむ": ["home", "Home"], "めにゅー": ["menu", "Menu"],
        "ぼたん": ["button"], "きーぼーど": ["keyboard", "Keyboard"],
        "まうす": ["mouse"], "たぶれっと": ["tablet"],
        "すまーとふぉん": ["smartphone"], "ぶらうざ": ["browser"],
        "ぶらうざー": ["browser"], "あぷり": ["app"],
        "あぷりけーしょん": ["application"], "あかうんと": ["account"],
        "ぱすわーど": ["password"], "ろぐいん": ["login", "log in"],
        "ろぐあうと": ["logout", "log out"], "だうんろーど": ["download"],
        "あっぷろーど": ["upload"], "いんすとーる": ["install"],
        "あっぷでーと": ["update"], "ばっくあっぷ": ["backup"],
        "ふぁいる": ["file"], "ふぉるだ": ["folder"], "ふぉるだー": ["folder"],
        "こぴー": ["copy"], "ぺーすと": ["paste"], "せーぶ": ["save"],
        "きゃんせる": ["cancel", "Cancel"], "りせっと": ["reset"],
        "りすたーと": ["restart"], "りろーど": ["reload"],
        "えらー": ["error"], "てすと": ["test", "Test"],
        "でばっぐ": ["debug"], "ぷろじぇくと": ["project"],
        "こーど": ["code"], "そーす": ["source"], "ばーじょん": ["version"],
        "でーた": ["data"], "でーたべーす": ["database"],
        "ねっとわーく": ["network"], "さーばー": ["server"],
        "くらうど": ["cloud"], "おんらいん": ["online"], "おふらいん": ["offline"],
        "ぶっくまーく": ["bookmark"], "ぷろふぃーる": ["profile"],
        "りんく": ["link"], "めーる": ["mail"], "いーめーる": ["email", "e-mail"],
        "にゅーす": ["news"], "ぶろぐ": ["blog"], "ちゃっと": ["chat"],
        "こめんと": ["comment"], "ふぉろー": ["follow"],
        "みゅーじっく": ["music", "Music"], "びでお": ["video"],
        "ふぉと": ["photo"], "あるばむ": ["album"], "あーてぃすと": ["artist"],
        "ぷれいりすと": ["playlist"], "たいとる": ["title"],
        "りりっく": ["lyric"], "りりっくす": ["lyrics"], "あーとわーく": ["artwork"],
        "でざいん": ["design"], "すたいる": ["style"], "てーま": ["theme"],
        "だーく": ["dark"], "らいと": ["light", "right"],
        "ぷらす": ["plus", "Plus"], "ぷろ": ["Pro", "pro"],
        "みに": ["mini", "Mini"], "まっくす": ["Max", "max"],
        "うるとら": ["Ultra", "ultra"], "すぽーつ": ["sports"],
        "こーひー": ["coffee"], "ちーむ": ["team"], "おふぃす": ["office", "Office"],
        "すけじゅーる": ["schedule"], "みーてぃんぐ": ["meeting"],
        "あいであ": ["idea"], "びじねす": ["business"],
        "えー": ["A", "a"], "びー": ["B", "b"], "しー": ["C", "c"],
        "でぃー": ["D", "d"], "いー": ["E", "e"], "えふ": ["F", "f"],
        "じー": ["G", "g"], "えいち": ["H", "h"], "あい": ["I", "i"],
        "じぇー": ["J", "j"], "けー": ["K", "k"], "える": ["L", "l"],
        "えむ": ["M", "m"], "えぬ": ["N", "n"], "おー": ["O", "o"],
        "ぴー": ["P", "p"], "きゅー": ["Q", "q"], "あーる": ["R", "r"],
        "えす": ["S", "s"], "てぃー": ["T", "t"], "ゆー": ["U", "u"],
        "ぶい": ["V", "v"], "だぶりゅー": ["W", "w"],
        "えっくす": ["X", "x"], "わい": ["Y", "y"], "ぜっと": ["Z", "z"]
    ]

    static var entryCount: Int { entries.count }
    static let allSpellings: [String] = Array(Set(entries.values.flatMap { $0 })).sorted()

    static func prefixCandidates(for reading: String) -> [String] {
        let prefix = normalized(reading)
        guard prefix.count >= 2, prefix.count <= 32,
              prefix.unicodeScalars.allSatisfy({ (0x3041...0x3096).contains($0.value) || $0.value == 0x30FC }) else { return [] }
        let keys = entries.keys.filter { $0.count > prefix.count && $0.hasPrefix(prefix) }
            .sorted { $0.count == $1.count ? $0 < $1 : $0.count < $1.count }
        var seen = Set<String>()
        return Array(keys.flatMap { entries[$0] ?? [] }.filter { seen.insert($0).inserted }.prefix(16))
    }

    static func normalized(_ reading: String) -> String {
        let wide = reading.folding(options: .widthInsensitive, locale: Locale(identifier: "ja_JP"))
            .precomposedStringWithCanonicalMapping
        let scalars = wide.unicodeScalars.map { scalar -> Unicode.Scalar in
            if (0x30A1...0x30F6).contains(scalar.value) {
                return Unicode.Scalar(scalar.value - 0x60)!
            }
            return scalar
        }
        return String(String.UnicodeScalarView(scalars))
    }

    static func candidates(for reading: String) -> [String] {
        var base = reading
        var suffix = ""
        while let last = base.last, "。、！？!?".contains(last) {
            suffix.insert(base.removeLast(), at: suffix.startIndex)
        }
        guard !base.isEmpty else { return [] }
        return (entries[normalized(base)] ?? []).map { $0 + suffix }
    }

    static func augment(reading: String, local: [String]) -> [String] {
        let spellings = candidates(for: reading) + prefixCandidates(for: reading)
        guard !spellings.isEmpty else { return local }
        var seen = Set<String>()
        // Do not auto-select an English spelling: preserve the first Mozc choice.
        return (Array(local.prefix(1)) + spellings + Array(local.dropFirst()))
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}
