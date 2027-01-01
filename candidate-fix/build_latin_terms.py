#!/usr/bin/env python3
"""Curated Japanese readings of customary Latin-script brands and abbreviations.
The input facts are maintained in AiKana; no web lookup happens while typing.
"""
from pathlib import Path
import re
root=Path(__file__).resolve().parent
source=(root/'AiKanaLatinCandidates.swift').read_text()
allowed=set('''Android|iPhone|iPad|iPod|iOS|Mac|MacBook|MacBook Air|MacBook Pro|macOS|Apple|Apple Watch|AirPods|AirTag|Windows|Windows 11|Linux|Ubuntu|Google|Google Chrome|Chrome|Safari|Firefox|Edge|Brave|Opera|Microsoft|Amazon|YouTube|LINE|Twitter|Instagram|Facebook|TikTok|Discord|Slack|Telegram|WhatsApp|Zoom|Skype|Teams|Gmail|Outlook|Netflix|Spotify|Plex|PLEX|Plexamp|radiko|TVer|U-NEXT|ABEMA|Disney+|Apple Music|Amazon Music|Prime Video|CarPlay|Android Auto|GitHub|GitLab|Git|Cloudflare|Tailscale|VOICEVOX|Sideloadly|AltStore|AltServer|Mozc|OpenAI|ChatGPT|Gemini|Copilot|Python|Swift|Kotlin|Java|JavaScript|TypeScript|Docker|Xcode|Visual Studio|Excel|Word|PowerPoint|Notion|Photoshop|Illustrator|Wi-Fi|WiFi|Bluetooth|USB|USB-C|HDMI|GPS|GPU|CPU|AI|API|URL|PDF|PC|SSD|HDD|SD|SNS|ADB|APK|IPA|LRC|JSON|HTML|CSS|SQL|ZIP|JPEG|PNG|GIF|MP3|MP4|Office|OneDrive|Google Drive|Dropbox|iCloud|Hulu|DMM|FANZA|PayPay|QUICPay|Apple Pay|Google Pay|Visa|VISA|Mastercard|JCB|PayPal|Suica|PASMO|ICOCA|WAON|nanaco|Edy|Ponta|NFC|QR|SIM|eSIM|LTE|LAN|VPN|IP|IPv6|DNS|NAS|DLNA|SMB|FTP|SSH|RDP|VNC|Jellyfin|WebP|HEIC|FLAC|WAV|AAC|HLS|M3U8|CSV|XML|SVG|YouTube Music|YouTube Premium|Google Play|App Store|Google Maps|Google Photos|Google Meet|Google Pixel|Pixel|Galaxy|Xperia|AQUOS|OPPO|Xiaomi|Redmi|POCO|HUAWEI|HONOR|ASUS|Acer|DELL|HP|Intel|AMD|NVIDIA|GeForce|Ryzen|RTX|RAM|ROM|microSD|DisplayPort|Type-C|ThinkPad|Surface|Lenovo|VAIO|Dynabook|NEC|FUJITSU|Canon|EPSON|SONY|Panasonic|BOSE|JBL|Anker|ELECOM|BUFFALO|TP-Link|NETGEAR|ASRock|MSI|GIGABYTE|Logicool|Razer|SteelSeries|Claude|Perplexity|Grok|GPT|Zenz|TestFlight|Threads|Signal|Evernote|OneNote|OBS|OBS Studio|VLC|FFmpeg|7-Zip|RAR|Bing|Yahoo!|Nintendo Switch|PlayStation|PS5|Xbox|Steam|Steam Deck|Minecraft|Roblox|Fortnite|VALORANT|Unity|Unreal Engine|AWS|Azure|GCP|IoT|React|Vue|Node.js|Rust|Go|C++|C#|.NET|VS Code|Android Studio|Kubernetes|HTTP|HTTPS|SSL|TLS|YouTube Kids|Nintendo|SEGA|CAPCOM|KONAMI|NHK|TBS|JR|ANA|JAL|ETC|IC|Wi-Fi 6|Wi-Fi 7'''.split('|'))
rows={}
common={}
def add_common(r,w):
    values=common.setdefault(r,[])
    if w not in values:values.append(w)
def add(r,w):
    values=rows.setdefault(r,[])
    if w not in values:values.append(w)
head=source.split('private static let curatedTerms',1)[0]
for reading,words in re.findall(r'"([^"]+)":\s*\[([^\]]+)\]',head):
    for word in re.findall(r'"([^"]+)"',words):
        if re.search("[A-Za-z]",word):add_common(reading,word)
        if word in allowed:add(reading,word)
body=source.split('private static let curatedTerms = """',1)[1].split('"""',1)[0]
for line in body.splitlines():
    fields=line.strip().split('|')
    for word in fields[1:]:
        if re.search("[A-Za-z]",word):add_common(fields[0],word)
        if word in allowed:add(fields[0],word)
extra='''わいふぁい|Wi-Fi|WiFi
わいふぁいしっくす|Wi-Fi 6
わいふぁいせぶん|Wi-Fi 7
ぐーぐるぴくせる|Google Pixel
ぐーぐるどらいぶ|Google Drive
ぐーぐるふぉと|Google Photos
ぐーぐるまっぷ|Google Maps
ぐーぐるみーと|Google Meet
ゆーちゅーぶみゅーじっく|YouTube Music
ゆーちゅーぶぷれみあむ|YouTube Premium
あっぷるうぉっち|Apple Watch
えあぽっず|AirPods
えあたぐ|AirTag
えあたっぐ|AirTag
くろーど|Claude
ぱーぷれきしてぃ|Perplexity
ぱーぷれきしてぃー|Perplexity
ぐろっく|Grok
ぜんず|Zenz
てすとふらいと|TestFlight
ぎっとらぼ|GitLab
ぎっとらぶ|GitLab
えぬびでぃあ|NVIDIA
えぬゔぃでぃあ|NVIDIA
じーふぉーす|GeForce
らいぜん|Ryzen
すてぃーむでっく|Steam Deck
えっくすぼっくす|Xbox
ぷれいすてーしょん|PlayStation
にんてんどーすいっち|Nintendo Switch
あんどろいどすたじお|Android Studio
びじゅあるすたじおこーど|VS Code
のーどじぇいえす|Node.js
のーどじぇーえす|Node.js
どっとねっと|.NET
でぃすぷれいぽーと|DisplayPort
たいぷしー|Type-C
ゆーえすびーしー|USB-C
ゆーえすびーたいぷしー|USB Type-C
まいくろえすでぃー|microSD
いーしむ|eSIM
しむかーど|SIMカード
えすでぃーかーど|SDカード
あいしーかーど|ICカード
きゅーあーるこーど|QRコード
らんけーぶる|LANケーブル
ゆーえすびーめもり|USBメモリ
ゆーえすびーめもりー|USBメモリ
うぃんどうずいれぶん|Windows 11
うぃんどうずじゅういち|Windows 11
えいちでぃーえむあい|HDMI
えーちでぃーえむあい|HDMI
えぬえふしー|NFC
れっくおん|REC-ON
みよっと|miyotto
ぽけっとですく|PocketDesk
ぐーぐるぷれいすとあ|Google Playストア
あっぷすとあ|App Store
あっぷるぺい|Apple Pay
ぐーぐるぺい|Google Pay
えーだぶりゅーえす|AWS
じーしーぴー|GCP
らすと|Rust
りあくと|React
びゅー|Vue
くばねてす|Kubernetes
くーばねてす|Kubernetes
えいちてぃーてぃーぴー|HTTP
えいちてぃーてぃーぴーえす|HTTPS
えすえすえる|SSL
てぃーえるえす|TLS'''
for line in extra.splitlines():
    r,*words=line.split('|')
    for w in words:add(r,w);add_common(r,w)
text=''.join(r+'\t'+w+'\n' for r in sorted(rows) for w in rows[r])
(root/'LatinPhraseTerms.tsv').write_text(text)
optional=''.join(r+'\t'+w+'\n' for r in sorted(common) for w in common[r])
(root/'LatinPhraseCommonTerms.tsv').write_text(optional)
(root/'AiKanaLatinPhraseTerms.swift').write_text('enum AiKanaLatinPhraseTerms {\n    static let data = \"\"\"\n'+text+'\"\"\"\n    static let commonData = \"\"\"\n'+optional+'\"\"\"\n}\n')
print('LATIN_PHRASE_TERMS',len(rows),'readings',sum(map(len,rows.values())),'spellings')
