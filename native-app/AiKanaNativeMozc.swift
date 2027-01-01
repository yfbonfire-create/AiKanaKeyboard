import Foundation

/// Only this adapter touches the C++ engine. UI state and cached results belong
/// to the main thread; the engine and initialization belong to the serial queue.
final class AiKanaNativeMozc {
    static let shared = AiKanaNativeMozc()
    private enum State { case loading, ready, unavailable }
    private var state: State = .loading
    private let queue = DispatchQueue(label: "jp.aikana.mozc", qos: .userInitiated)
    private let tokenLock = NSLock()
    private var token: UInt64 = 0
    private var handle: UnsafeMutableRawPointer?
    private var attemptedInitialization = false
    private var cache: [String: [String]] = [:]
    private var requestedReading: String?
    private(set) var errorMessage = ""

    var isUnavailable: Bool { state == .unavailable }
    var displayStatus: String {
        switch state {
        case .loading: return "Mozc読込中"
        case .ready: return "Mozc本体"
        case .unavailable: return "辞書方式（Mozc読込失敗）"
        }
    }

    func cachedCandidates(for reading: String) -> [String]? {
        precondition(Thread.isMainThread)
        return cache[reading]
    }

    func request(_ reading: String, completion: @escaping (String, [String]) -> Void) {
        precondition(Thread.isMainThread)
        guard !reading.isEmpty, !isUnavailable, cache[reading] == nil,
              requestedReading != reading else { return }
        requestedReading = reading
        tokenLock.lock()
        token &+= 1
        let requestToken = token
        tokenLock.unlock()
        queue.asyncAfter(deadline: .now() + 0.035) { [weak self] in
            guard let self, self.isCurrent(requestToken) else { return }
            let initializationError = self.initializeOnQueue()
            guard self.isCurrent(requestToken) else { return }
            var values: [String] = []
            if let handle = self.handle, reading.utf8.count <= 2048 {
                var buffer = [CChar](repeating: 0, count: 262144)
                let bytes = buffer.withUnsafeMutableBufferPointer { storage in
                    reading.precomposedStringWithCanonicalMapping.withCString { input in
                        aikana_mozc_candidates(handle, input, storage.baseAddress, storage.count)
                    }
                }
                if bytes > 0 {
                    values = buffer.withUnsafeBufferPointer { storage in
                        String(cString: storage.baseAddress!).split(separator: "\n").map(String.init)
                    }
                }
            }
            if let handle = self.handle, self.isCurrent(requestToken) {
                let mixed = AiKanaLatinSentence.candidates(for: reading, native: values.first) { span in
                    guard self.isCurrent(requestToken), span.utf8.count <= 2048 else { return span }
                    var buffer = [CChar](repeating: 0, count: 65536)
                    let bytes = buffer.withUnsafeMutableBufferPointer { storage in
                        span.precomposedStringWithCanonicalMapping.withCString { aikana_mozc_candidates(handle, $0, storage.baseAddress, storage.count) }
                    }
                    guard bytes > 0 else { return span }
                    return buffer.withUnsafeBufferPointer {
                        String(cString: $0.baseAddress!).split(separator: "\n").first.map(String.init) ?? span
                    }
                }
                var seen = Set<String>()
                values = (Array(values.prefix(1)) + mixed + values).filter { seen.insert($0).inserted }
            }
            let succeeded = self.handle != nil
            let result = values
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isCurrent(requestToken) else { return }
                self.state = succeeded ? .ready : .unavailable
                self.errorMessage = initializationError
                self.requestedReading = nil
                if self.cache.count >= 24 { self.cache.removeAll(keepingCapacity: true) }
                self.cache[reading] = result
                completion(reading, result)
            }
        }
    }

    private func isCurrent(_ expected: UInt64) -> Bool {
        tokenLock.lock()
        defer { tokenLock.unlock() }
        return token == expected
    }

    private func initializeOnQueue() -> String {
        if attemptedInitialization { return handle == nil ? "Mozcの初期化に失敗しました" : "" }
        attemptedInitialization = true
        guard let dictionary = Bundle.main.url(forResource: "mozc", withExtension: "data") else {
            return "mozc.dataがキーボード内にありません"
        }
        do {
            let base = try FileManager.default.url(for: .cachesDirectory, in: .userDomainMask,
                                                   appropriateFor: nil, create: true)
            let profile = base.appendingPathComponent("MozcProfile", isDirectory: true)
            try FileManager.default.createDirectory(at: profile, withIntermediateDirectories: true)
            handle = dictionary.path.withCString { dataPath in
                profile.path.withCString { profilePath in
                    aikana_mozc_create(dataPath, profilePath)
                }
            }
            return handle == nil ? String(cString: aikana_mozc_last_error()) : ""
        } catch {
            return error.localizedDescription
        }
    }
}
