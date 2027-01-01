import Foundation
import CryptoKit

/// State and callbacks are main-thread only. The native handle belongs to worker.
final class AiKanaZenz {
    static let preferenceKey = "AiKanaZenzEnabled"
    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: preferenceKey) == nil || UserDefaults.standard.bool(forKey: preferenceKey) }
        set { UserDefaults.standard.set(newValue, forKey: preferenceKey) }
    }
    private let worker = DispatchQueue(label: "jp.aikana.zenz", qos: .userInitiated)
    private let lock = NSLock()
    private var revision: UInt64 = 0
    private var requested = ""
    private var cachedKey = ""
    private var cached: [String] = []
    private var handle: UnsafeMutableRawPointer?
    private var attempted = false
    private var memoryLimited = false
    private(set) var status = "待機中"
    private static let checksum = "00c64b3d318045a708d0cad5434faccab10f5481a49e6362864551fd0995fa58"

    func rank(reading: String, context: String, candidates: [String], changed: @escaping () -> Void) -> [String] {
        precondition(Thread.isMainThread)
        let hasContext = !context.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard Self.enabled, !memoryLimited, hasContext || reading.count >= 12,
              reading.count >= 2, reading.count <= 256,
              reading.unicodeScalars.contains(where: { (0x3041...0x30FF).contains($0.value) }),
              reading.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) && !(0xE000...0xF8FF).contains($0.value) }) else { return candidates }
        let kana = reading.applyingTransform(.hiraganaToKatakana, reverse: false) ?? reading
        var seen = Set<String>()
        let pool = Array(candidates.filter {
            $0 != reading && $0 != kana && $0.utf8.count <= 1536 && !$0.contains("\n") && seen.insert($0).inserted
        }.prefix(reading.count > 48 ? 3 : 8))
        guard pool.count >= 2 else { return candidates }
        let left = String(context.suffix(128))
        let key = reading + "\n" + left + "\n" + pool.joined(separator: "\n")
        if key == cachedKey {
            return AiKanaCandidateRanking.contextual(base: candidates, ranked: cached)
        }
        guard requested != key else { return candidates }
        cancel()
        requested = key
        let token = currentToken()
        status = "候補を補強中"
        worker.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self, self.isCurrent(token) else { return }
            var ranked: [String] = []
            var message = "通常変換を使用中"
            #if AIKANA_ZENZ_ENABLED
            if !self.attempted {
                self.attempted = true
                if let url = Bundle.main.url(forResource: "zenz-v3.2-xsmall-q5", withExtension: "gguf"),
                   let data = try? Data(contentsOf: url, options: .mappedIfSafe),
                   SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == Self.checksum {
                    self.handle = url.path.withCString { aikana_zenz_create($0) }
                }
            }
            guard self.isCurrent(token) else { return }
            if let handle = self.handle {
                var output = [CChar](repeating: 0, count: 16384)
                let bytes = reading.withCString { r in left.withCString { c in
                    pool.joined(separator: "\n").withCString { values in
                        output.withUnsafeMutableBufferPointer { buffer in
                            aikana_zenz_rank(handle, r, c, values, buffer.baseAddress, buffer.count, reading.count > 48 ? 1800 : 1000)
                        }
                    }
                }}
                if bytes > 0 {
                    ranked = output.withUnsafeBufferPointer { String(cString: $0.baseAddress!).split(separator: "\n").map(String.init) }
                    message = "端末内で動作中"
                } else { message = "時間内に完了せず通常変換" }
            } else { message = "モデル読込失敗：通常変換" }
            #endif
            let result = ranked, finalStatus = message
            DispatchQueue.main.async { [weak self] in
                guard let self, Self.enabled, self.isCurrent(token) else { return }
                self.requested = ""
                self.cachedKey = key
                self.cached = result
                self.status = finalStatus
                changed()
            }
        }
        return candidates
    }
    func cancel() {
        lock.lock(); revision &+= 1; lock.unlock()
        requested = ""; cachedKey = ""; cached = []
    }
    func suspend() {
        cancel(); status = "待機中"
        worker.async { [weak self] in
            guard let self else { return }
            #if AIKANA_ZENZ_ENABLED
            if let handle = self.handle { aikana_zenz_destroy(handle) }
            #endif
            self.handle = nil; self.attempted = false
        }
    }
    func pauseForMemoryPressure() {
        suspend(); memoryLimited = true; status = "メモリ不足のため通常変換"
    }
    deinit {
        #if AIKANA_ZENZ_ENABLED
        if let handle { aikana_zenz_destroy(handle) }
        #endif
    }
    private func currentToken() -> UInt64 {
        lock.lock(); defer { lock.unlock() }; return revision
    }
    private func isCurrent(_ expected: UInt64) -> Bool { currentToken() == expected }
}
