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

    private static let curatedTerms = """
    # キャッシュレス・金融
    くいっくぺい|QUICPay
    くぃっくぺい|QUICPay
    くいくぺい|QUICPay
    くいっくぺいぷらす|QUICPay＋
    ぺいぺい|PayPay
    ぺーぺー|PayPay
    ぺいぺいぎんこう|PayPay銀行
    ぺいぺいかーど|PayPayカード
    ぺいぺいぽいんと|PayPayポイント
    ぺいぺいふりま|PayPayフリマ
    ぺいぺいほけん|PayPayほけん
    ぺいぺいしょうけん|PayPay証券
    あっぷるぺい|Apple Pay
    ぐーぐるぺい|Google Pay
    さむすんぺい|Samsung Pay
    ぎゃらくしーうぉれっと|Galaxy Wallet
    さむすんうぉれっと|Samsung Wallet
    ぐーぐるうぉれっと|Google ウォレット
    あまぞんぺい|Amazon Pay
    ぺいぱる|PayPal
    ぺーぱる|PayPal
    らいんぺい|LINE Pay
    らいんぺー|LINE Pay
    でぃーばらい|d払い
    でぃーはらい|d払い
    でぃーぺい|d払い
    でぃーぽいんと|dポイント
    でぃーかーど|dカード
    えーゆーぺい|au PAY
    えーゆーぺー|au PAY
    えーゆーじぶんぎんこう|auじぶん銀行
    えーゆーかぶこむ|auカブコム
    らくてんぺい|楽天ペイ
    らくてんぺー|楽天ペイ
    らくてんいーでぃ|楽天Edy
    らくてんえでぃ|楽天Edy
    えでぃ|Edy
    いでぃ|Edy
    めるぺい|メルペイ
    ふぁみぺい|ファミペイ
    わおん|WAON
    ななこ|nanaco
    すいか|Suica
    ぱすも|PASMO
    いこか|ICOCA
    ぴたぱ|PiTaPa
    といか|TOICA
    きたか|Kitaca
    すごか|SUGOCA
    にもか|nimoca
    まなか|manaca
    あいでぃー|iD|ID
    ぶいぽいんと|Vポイント
    てぃーぽいんと|Tポイント
    ぽんた|Ponta
    じぇいこいんぺい|J-Coin Pay
    こいんぷらす|COIN+
    すまーとこーど|Smart Code
    うぃーちゃっとぺい|WeChat Pay
    ありぺい|Alipay
    ありぺいぷらす|Alipay+
    めるかり|メルカリ|Mercari
    びざ|Visa
    ゔぃざ|Visa
    ますたーかーど|Mastercard
    じぇーしーびー|JCB
    じぇいしーびー|JCB
    あめりかんえきすぷれす|American Express
    あめっくす|AMEX
    だいなーすくらぶ|Diners Club
    ゆにおんぺい|UnionPay
    えすびーあい|SBI
    えすびーあいしょうけん|SBI証券
    えすびーあいねっとぎんこう|SBIネット銀行
    えすえむびーしー|SMBC
    えむゆーえふじぇい|MUFG
    にーさ|NISA
    いでこ|iDeCo
    いーてぃーえふ|ETF
    えふえっくす|FX
    えーてぃーえむ|ATM
    あいばん|IBAN
    びっとこいん|Bitcoin|BTC
    いーさりあむ|Ethereum|ETH
    りっぷる|Ripple|XRP
    びっとふらいやー|bitFlyer
    こいんちぇっく|Coincheck
    ばいなんす|Binance
    すとらいぷ|Stripe
    すくえあ|Square
    # 通信・デバイス
    どこも|docomo
    えーゆー|au
    そふとばんく|SoftBank
    あはも|ahamo
    ぽゔぉ|povo
    ぽぼ|povo
    らいんも|LINEMO
    わいもばいる|Y!mobile
    ゆーきゅーもばいる|UQ mobile
    ゆーきゅー|UQ
    まいねお|mineo
    えきしも|eximo
    いるも|irumo
    どこもみに|ドコモ mini
    にゅーろ|NURO
    にゅーろひかり|NURO 光
    そねっと|So-net
    びっぐろーぶ|BIGLOBE
    にふてぃ|@nifty
    あいあいじぇいみお|IIJmio
    えぬてぃーてぃー|NTT
    えぬてぃーてぃーどこも|NTTドコモ
    けーでぃーでぃーあい|KDDI
    すたーりんく|Starlink
    いーしむ|eSIM
    しむ|SIM
    ふぁいぶじー|5G
    えるてぃーいー|LTE
    えぬえふしー|NFC
    ふぇりか|FeliCa
    きゅーあーる|QR
    きゅーあーるこーど|QRコード
    わいふぁいしっくす|Wi-Fi 6
    わいふぁいせぶん|Wi-Fi 7
    いーさねっと|Ethernet
    えぬえーえす|NAS
    びーぴーえぬ|VPN
    ゔぃーぴーえぬ|VPN
    でぃーえぬえす|DNS
    あいぴー|IP
    あいぴーぶいふぉー|IPv4
    あいぴーぶいしっくす|IPv6
    えすえすえいち|SSH
    しーでぃーえぬ|CDN
    えふてぃーぴー|FTP
    えすえむびー|SMB
    うぇぶだぶ|WebDAV
    わいやーがーど|WireGuard
    おーぷんぶいぴーえぬ|OpenVPN
    ぼんじゅーる|Bonjour
    ゆーえすびーしー|USB-C
    たいぷしー|Type-C
    さんだーぼると|Thunderbolt
    らいとにんぐ|Lightning
    まぐせーふ|MagSafe
    えあどろっぷ|AirDrop
    えあぷれい|AirPlay
    えあぽっず|AirPods
    あっぷるうぉっち|Apple Watch
    あっぷるてぃーびー|Apple TV
    ほーむぽっど|HomePod
    あいくらうど|iCloud
    あいちゅーんず|iTunes
    ふぇいすたいむ|FaceTime
    ふぇいすあいでぃー|Face ID
    たっちあいでぃー|Touch ID
    あいめっせーじ|iMessage
    てぃーぶいおーえす|tvOS
    うぉっちおーえす|watchOS
    あいぱっどおーえす|iPadOS
    びじょんおーえす|visionOS
    ぴくせる|Pixel
    ぎゃらくしー|Galaxy
    えくすぺりあ|Xperia
    あくおす|AQUOS
    あろーず|arrows
    しゃおみ|Xiaomi
    れっどみ|Redmi
    おっぽ|OPPO
    ふぁーうぇい|HUAWEI
    れのぼ|Lenovo
    もとろーら|Motorola
    ぐーぐるぴくせる|Google Pixel
    くろーむぶっく|Chromebook
    すなっぷどらごん|Snapdragon
    くあるこむ|Qualcomm
    えぬびでぃあ|NVIDIA
    じーふぉーす|GeForce
    あーるてぃーえっくす|RTX
    らいぜん|Ryzen
    えーえむでぃー|AMD
    いんてる|Intel
    らでおん|Radeon
    えいさー|Acer
    えいすーす|ASUS
    えむえすあい|MSI
    ぎがばいと|GIGABYTE|GB
    でる|Dell
    えいちぴー|HP
    ろじくーる|Logicool
    ろじてっく|Logitech
    あんかー|Anker
    べるきん|Belkin
    えれこむ|ELECOM
    ばっふぁろー|BUFFALO
    あいおーでーた|I-O DATA
    てぃーぴーりんく|TP-Link
    ねっとぎあ|NETGEAR
    えぬいーしー|NEC
    がれりあ|GALLERIA
    # Web・アプリ・AI
    じーぴーてぃー|GPT
    くらうどえーあい|Claude
    くろーど|Claude
    あんそろぴっく|Anthropic
    ぱーぷれきしてぃ|Perplexity
    ぐろっく|Grok
    でぃーぷしーく|DeepSeek
    らま|Llama
    らーま|Llama
    みすとらる|Mistral
    こひあ|Cohere
    すてーぶるでぃふゅーじょん|Stable Diffusion
    みっどじゃーにー|Midjourney
    こんふぃーゆーあい|ComfyUI
    ぼいすぼっくすえんじん|VOICEVOX ENGINE
    はぎんぐふぇいす|Hugging Face
    ふぁいあべーす|Firebase
    すぱべーす|Supabase
    えーだぶりゅーえす|AWS
    あじゅーる|Azure
    ぐーぐるくらうど|Google Cloud
    くらうどこんぴゅーてぃんぐ|cloud computing
    ぎっとらぼ|GitLab
    びっとばけっと|Bitbucket
    ぎっとはぶあくしょんず|GitHub Actions
    ぶいえすこーど|VS Code
    びじゅあるすたじおこーど|Visual Studio Code
    あんどろいどすたじお|Android Studio
    えくりぷす|Eclipse
    いんてりじぇい|IntelliJ
    ねおびむ|Neovim
    うぃむ|Vim
    ゔぃむ|Vim
    りあくと|React
    りあくとねいてぃぶ|React Native
    ねくすとじぇーえす|Next.js
    のーどじぇーえす|Node.js
    びゅーじぇーえす|Vue.js
    ふらったー|Flutter
    だーと|Dart
    くーばねてぃす|Kubernetes
    くばねてす|Kubernetes
    ぽすとぐれす|PostgreSQL
    まいえすきゅーえる|MySQL
    えすきゅーらいと|SQLite
    れでぃす|Redis
    もんごでぃーびー|MongoDB
    らすと|Rust|last
    るびー|Ruby
    ごー|Go
    ごーらんぐ|Golang
    しーぷらぷら|C++
    しーぷらすぷらす|C++
    しーしゃーぷ|C#
    ぴーえいちぴー|PHP
    どっとねっと|.NET
    すうぃふとゆーあい|SwiftUI
    じぇっとぱっくこんぽーず|Jetpack Compose
    ゆにてぃ|Unity
    あんりあるえんじん|Unreal Engine
    ぶれんだー|Blender
    じぇいくえりー|jQuery
    えぬぴーえむ|npm
    ぴっぷ|pip
    ぱんだす|pandas
    なんぱい|NumPy
    ぱいとーち|PyTorch
    てんさーふろー|TensorFlow
    らずべりーぱい|Raspberry Pi
    あるどぅいーの|Arduino
    でびあん|Debian
    ふぇどら|Fedora
    りなっくすみんと|Linux Mint
    うぃんどうずさぶしすてむふぉーりなっくす|Windows Subsystem for Linux
    だぶりゅーえすえる|WSL
    こまんどぷろんぷと|Command Prompt
    ぱわーしぇる|PowerShell
    うぃんげっと|winget
    ほーむぶりゅー|Homebrew
    くらうどどらいぶ|cloud drive
    どろっぷぼっくす|Dropbox
    わんどらいぶ|OneDrive
    ぐーぐるどらいぶ|Google Drive
    ぐーぐるまっぷ|Google マップ|Google Maps
    ぐーぐるふぉと|Google フォト|Google Photos
    ぐーぐるかれんだー|Google カレンダー|Google Calendar
    ぐーぐるすぷれっどしーと|Google スプレッドシート|Google Sheets
    ぐーぐるどきゅめんと|Google ドキュメント|Google Docs
    ぐーぐるみーと|Google Meet
    あっぷすとあ|App Store
    ぐーぐるぷれい|Google Play
    てすとふらいと|TestFlight
    えむでぃーえむ|MDM
    のーとん|Norton
    まかふぃー|McAfee
    うぃんどうずでぃふぇんだー|Windows Defender
    えいちてぃーてぃーぴー|HTTP
    えいちてぃーてぃーぴーえす|HTTPS
    うぇぶそけっと|WebSocket
    おーおーす|OAuth
    ぱすきー|passkey
    ふぁいど|FIDO
    ゆびきー|YubiKey
    # SNS・動画・音楽
    すれっず|Threads
    ぶるーすかい|Bluesky
    ますとどん|Mastodon
    みすきー|Misskey
    れでぃっと|Reddit
    ぴんたれすと|Pinterest
    りんくといん|LinkedIn
    すなっぷちゃっと|Snapchat
    うぃーちゃっと|WeChat
    かかおとーく|KakaoTalk
    うぇぶえっくす|Webex
    あまぞんぷらいむ|Amazon Prime
    あまぷら|Amazon Prime
    ふーるー|Hulu
    ふるー|Hulu
    だぞーん|DAZN
    えふおーでぃー|FOD
    でぃーえむえむ|DMM
    でぃーえむえむてぃーびー|DMM TV
    ゆーちゅーぶぷれみあむ|YouTube Premium
    ゆーちゅーぶみゅーじっく|YouTube Music
    ゆーちゅーぶしょーと|YouTube Shorts
    ついっち|Twitch
    らいぶ|live|LIVE
    えぬえいちけー|NHK
    えぬえいちけーぷらす|NHKプラス
    れっくおん|REC-ON
    えふえむ|FM
    えーえむ|AM
    おーでぃぶる|Audible
    きんどる|Kindle
    らくてんこぼ|楽天Kobo
    えるあーるしーりぶ|LRCLIB
    えるあーるしーらいぶ|LRCLIB
    じぇりーふぃん|Jellyfin
    えんびー|Emby
    こでぃ|Kodi
    ぶいえるしー|VLC
    えふえふえむぺぐ|FFmpeg
    えむぺぐ|MPEG
    えいちえるえす|HLS
    だっしゅ|DASH|dash
    ふらっく|FLAC
    えーえーしー|AAC
    おーぱす|Opus
    うぇーぶ|WAV|wave
    うぇぶぴー|WebP
    えいちいーあいしー|HEIC
    えいぶいあいえふ|AVIF
    えいぶいわん|AV1
    えいちにーろくよん|H.264
    えいちにーろくご|H.265
    えいちいーぶいしー|HEVC
    えいちでぃーあーる|HDR
    どるびーあともす|Dolby Atmos
    どるびーびじょん|Dolby Vision
    えすえふえっくす|SFX
    ぶいあーる|VR
    えーあーる|AR
    おーびーえす|OBS
    おーびーえすすたじお|OBS Studio
    ぷれみあぷろ|Premiere Pro
    あふたーえふぇくつ|After Effects
    だびんちりぞるぶ|DaVinci Resolve
    ふぁいなるかっとぷろ|Final Cut Pro
    きゃっぷかっと|CapCut
    きゃんば|Canva
    ふぃぐま|Figma
    あどび|Adobe
    らいとるーむ|Lightroom
    れこーどぼっくす|rekordbox
    そにー|Sony
    じぇいびーえる|JBL
    ぼーず|Bose
    ぜんはいざー|Sennheiser
    えーてぃーえっくす|AT-X
    # 店舗・移動・ゲーム
    いけあ|IKEA
    こすとこ|Costco
    すたーばっくす|Starbucks
    すたば|Starbucks
    まくどなるど|McDonald's
    けんたっきー|KFC
    ばーがーきんぐ|Burger King
    さぶうぇい|SUBWAY
    うーばー|Uber
    うーばーいーつ|Uber Eats
    すたーふらいやー|STARFLYER
    じぇいあーる|JR
    じぇいあーるいーすと|JR東日本
    じぇいえーえる|JAL
    じゃる|JAL
    えーえぬえー|ANA
    あな|ANA
    えーてぃーおー|ATO
    いーてぃーしー|ETC
    おーびーでぃー|OBD
    おーびーでぃーつー|OBD-II
    いんふぉかー|Infocar
    ひあ|HERE|here
    とよた|TOYOTA
    ほんだ|Honda
    にっさん|NISSAN
    すばる|SUBARU
    まつだ|MAZDA
    すずき|SUZUKI
    れくさす|LEXUS
    びーえむだぶりゅー|BMW
    めるせですべんつ|Mercedes-Benz
    ふぉるくすわーげん|Volkswagen
    あうでぃ|Audi
    てすら|Tesla
    びーわいでぃー|BYD
    てぃーあーるでぃー|TRD
    じーあーる|GR
    にんてんどーすいっち|Nintendo Switch
    にんてんどーすいっちつー|Nintendo Switch 2
    すいっち|Switch|switch
    ぷれいすてーしょん|PlayStation
    ぴーえすふぁいぶ|PS5
    えっくすぼっくす|Xbox
    すちーむ|Steam
    すちーむでっき|Steam Deck
    えぴっくげーむず|Epic Games
    まいんくらふと|Minecraft
    ふぉーとないと|Fortnite
    ろぶろっくす|Roblox
    ゔぁろらんと|VALORANT
    ばろらんと|VALORANT
    えーぺっくす|Apex Legends
    あーるぴーじー|RPG
    えふぴーえす|FPS
    でぃーえるしー|DLC
    # 仕事・一般英語
    でぃーえむ|DM
    えすえむえす|SMS
    あーるしーえす|RCS
    あーるえすえす|RSS
    しーえすぶい|CSV
    てぃーえすぶい|TSV
    えっくすえむえる|XML
    わいえーえむえる|YAML
    やむる|YAML
    まーくだうん|Markdown
    えすぶいじー|SVG
    てぃふ|TIFF
    びっとまっぷ|bitmap
    おーしーあーる|OCR
    おーえるいーでぃー|OLED
    えるいーでぃー|LED
    えるしーでぃー|LCD
    あいてぃー|IT
    あいおーてぃー|IoT
    しーえむえす|CMS
    しーあーるえむ|CRM
    えすいーおー|SEO
    えすえるえー|SLA
    えすえーえーえす|SaaS
    さーす|SaaS
    けーぴーあい|KPI
    えぬでぃーえー|NDA
    おーけーあーる|OKR
    とぅーどぅー|TODO|to-do
    りまいんだー|reminder
    ちぇっくりすと|checklist
    てんぷれーと|template
    めも|memo
    のーと|note
    たすく|task
    めっせーじ|message
    れぽーと|report
    れびゅー|review
    さまりー|summary
    どきゅめんと|document
    すぷれっどしーと|spreadsheet
    ぷれぜんてーしょん|presentation
    とらぶるしゅーてぃんぐ|troubleshooting
    せっとあっぷ|setup|set up
    こんふぃぐ|config
    こんふぃぎゅれーしょん|configuration
    せってぃんぐ|setting
    せってぃんぐす|settings
    ぷらいばしー|privacy
    せきゅりてぃ|security
    でふぉると|default
    おぷしょん|option
    もーど|mode
    すいっちんぐ|switching
    ふぃるたー|filter
    そーと|sort
    けいす|case
    けーす|case
    いんぽーと|import
    えくすぽーと|export
    あーかいぶ|archive
    れすとあ|restore
    しんく|sync
    しんくろ|sync
    でぃれくとり|directory
    えくすぷろーらー|Explorer|explorer
    ふぁいんだー|Finder|finder
    でぃすぷれい|display
    すくりーんしょっと|screenshot
    すくりーん|screen
    たっぷ|tap
    すわいぷ|swipe
    ふりっく|flick
    すくろーる|scroll
    おーばーれい|overlay
    うぃじぇっと|widget
    らんちゃー|launcher
    りもーと|remote
    りもーとですくとっぷ|Remote Desktop
    ですくとっぷ|desktop
    さむねいる|thumbnail
    すとりーみんぐ|streaming
    とらんすこーど|transcode
    びっとれーと|bitrate
    ふれーむれーと|frame rate
    すたんばい|standby
    すりーぷ|sleep
    たいむあうと|timeout
    れいてんし|latency
    でぃれい|delay
    ばっふぁ|buffer
    きゃっしゅ|cache|cash
    ろーかる|local
    てすとけーす|test case
    びるど|build
    りりーす|release
    べーた|beta
    あるふぁ|alpha
    すてーぶる|stable
    こみっと|commit
    ぶらんち|branch
    まーじ|merge
    ぷるりくえすと|pull request
    ぷるりく|pull request
    ぱっち|patch
    りぽじとり|repository
    れぽじとり|repository
    わーくふろー|workflow
    でぷろい|deploy
    でぷろいめんと|deployment
    らんたいむ|runtime
    らいぶらり|library
    らいぶらりー|library
    ふれーむわーく|framework
    ぱっけーじ|package
    もじゅーる|module
    あどおん|add-on
    ぷらぐいん|plugin|plug-in
    えくすてんしょん|extension
    えすでぃーけー|SDK
    しーえるあい|CLI
    じーゆーあい|GUI
    ゆーあい|UI
    ゆーえっくす|UX
    おーえす|OS
    あーるえーえむ|RAM
    ゔぃーらむ|VRAM
    ぶいらむ|VRAM
    めもり|memory
    すとれーじ|storage
    ぐらふぃっくす|graphics
    おーでぃお|audio
    ぼりゅーむ|volume
    みゅーと|mute
    いこらいざー|equalizer
    びじゅあらいざー|visualizer
    しゃっふるぷれい|shuffle play
    りぴーとぷれい|repeat play
    さいんいん|sign in
    さいんあうと|sign out
    ろぐ|log
    ろぐふぁいる|log file
    あどれす|address
    こんたくと|contact
    さぽーと|support
    へるぷ|help
    せんど|send
    れしーぶ|receive
    しぇあ|share
    きゃぷちゃー|capture
    とりみんぐ|trimming
    えでぃっと|edit
    えでぃたー|editor
    こんばーと|convert
    まにゅある|manual
    あっぷぐれーど|upgrade
    でふぉるとせってい|default settings
    """

    private static let dictionary: [String: [String]] = {
        var words = entries
        for line in curatedTerms.split(separator: "\n") where !line.hasPrefix("#") {
            let fields = line.split(separator: "|")
            guard let reading = fields.first, fields.count > 1 else { continue }
            words[String(reading), default: []].append(contentsOf: fields.dropFirst().map(String.init))
        }
        for (reading, spellings) in AiKanaLatinSentence.spellings {
            for spelling in spellings where !(words[reading] ?? []).contains(spelling) {
                words[reading, default: []].append(spelling)
            }
        }
        return words
    }()

    // Precompute up to 16 unique suggestions per prefix. Keep shorter
    // completions first, with deterministic ordering for equal-length readings.
    private static let prefixIndex: [String: [String]] = {
        let readings = dictionary.keys.sorted { a, b in
            a.count == b.count ? a < b : a.count < b.count
        }
        var index: [String: [String]] = [:]
        for reading in readings where reading.count > 2 {
            for length in 2..<reading.count {
                let key = String(reading.prefix(length))
                var values = index[key] ?? []
                for word in dictionary[reading] ?? [] where !values.contains(word) {
                    guard values.count < 16 else { break }
                    values.append(word)
                }
                index[key] = values
            }
        }
        return index
    }()

    static var entryCount: Int { dictionary.count }
    static let allSpellings: [String] = Array(Set(dictionary.values.flatMap { $0 })).sorted()

    static func prefixCandidates(for reading: String) -> [String] {
        let prefix = normalized(reading)
        guard (2...32).contains(prefix.count) else { return [] }
        return prefixIndex[prefix] ?? []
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
        return (dictionary[normalized(base)] ?? []).map { $0 + suffix }
    }

    static func augment(reading: String, local: [String], additional: [String] = []) -> [String] {
        let spellings = candidates(for: reading) + additional
        let predictions = prefixCandidates(for: reading)
        guard !spellings.isEmpty || !predictions.isEmpty else { return local }
        var seen = Set<String>()
        // Do not auto-select an English spelling: preserve the first Mozc choice.
        return (Array(local.prefix(8)) + spellings + Array(local.dropFirst(8)) + predictions)
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}

