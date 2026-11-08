import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// This API converts a reading; it is NOT Google Search or predictive completion.
/// Call only from the explicit candidate-add action after consent and Full Access.
enum AiKanaGoogleCandidates {
    static let maxReadingLength = 128
    static let maxAdditions = 60
    static let consentKey = "AiKana.manualGoogleConsent.v1"

    enum Failure: Error, LocalizedError {
        case reading, response, http(Int), transport
        var errorDescription: String? {
            switch self {
            case .reading: return "ひらがなを含む128文字以内の未確定入力で使えます"
            case .response: return "Googleの変換結果を読み取れませんでした"
            case .http(let code): return "Googleから取得できませんでした（HTTP \(code)）"
            case .transport: return "通信できませんでした。入力とMozc候補はそのまま使えます"
            }
        }
    }

    static func isEligible(_ reading: String) -> Bool {
        !reading.isEmpty && reading.count <= maxReadingLength &&
        reading.unicodeScalars.contains { (0x3041...0x3096).contains($0.value) } &&
        !reading.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) } &&
        !reading.contains(",") // The CGI API treats ASCII commas as segmentation instructions.
    }

    static func request(for reading: String) throws -> URLRequest {
        guard isEligible(reading) else { throw Failure.reading }
        var url = URLComponents()
        url.scheme = "https"
        url.host = "www.google.com"
        url.path = "/transliterate"
        url.queryItems = [URLQueryItem(name: "langpair", value: "ja-Hira|ja"),
                          URLQueryItem(name: "text", value: reading)]
        guard let endpoint = url.url else { throw Failure.reading }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: 8)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private struct Segment: Decodable {
        let reading: String
        let candidates: [String]
        init(from decoder: Decoder) throws {
            var container = try decoder.unkeyedContainer()
            reading = try container.decode(String.self)
            candidates = try container.decode([String].self)
        }
    }

    /// The service returns candidates PER SEGMENT. Never replace the full marked
    /// reading with an isolated segment. Use a full phrase plus single-segment
    /// alternatives, keeping all other segments intact; do not expand a Cartesian
    /// product or manufacture unrelated synonyms.
    static func decode(_ data: Data, reading: String) throws -> [String] {
        guard data.count <= 262144, isEligible(reading),
              let segments = try? JSONDecoder().decode([Segment].self, from: data),
              !segments.isEmpty, segments.count <= 64,
              segments.map(\.reading).joined().precomposedStringWithCanonicalMapping ==
                reading.precomposedStringWithCanonicalMapping else { throw Failure.response }
        func safe(_ value: String) -> Bool {
            !value.isEmpty && value.count <= 512 &&
            !value.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) }
        }
        var lists: [[String]] = []
        for segment in segments {
            guard safe(segment.reading) else { throw Failure.response }
            var seen = Set<String>()
            let values = segment.candidates.filter { safe($0) && seen.insert($0).inserted }
            lists.append(values.isEmpty ? [segment.reading] : Array(values.prefix(maxAdditions)))
        }
        let best = lists.map { $0[0] }
        var result: [String] = []
        var seen = Set<String>()
        func append(_ parts: [String]) {
            let value = parts.joined()
            guard result.count < maxAdditions, safe(value), seen.insert(value).inserted else { return }
            result.append(value)
        }
        append(best)
        // Round-robin alternatives keep later segments from being starved.
        let depth = lists.map(\.count).max() ?? 1
        if depth > 1 {
            for rank in 1..<depth {
                for index in lists.indices where lists[index].indices.contains(rank) {
                    var parts = best
                    parts[index] = lists[index][rank]
                    append(parts)
                    if result.count >= maxAdditions { return result }
                }
            }
        }
        return result
    }

    static func additions(_ fetched: [String], excluding local: [String]) -> [String] {
        var seen = Set(local)
        return Array(fetched.filter { !$0.isEmpty && seen.insert($0).inserted }.prefix(maxAdditions))
    }

    /// Keep the local default at index zero: fetching never changes what the
    /// confirm key commits. New network choices are visible directly after it.
    static func merge(local: [String], network: [String]) -> [String] {
        let extra = additions(network, excluding: local)
        return Array(local.prefix(1)) + extra + Array(local.dropFirst())
    }
}

/// No persistent result cache, cookies, credentials, analytics, or background task.
/// Instantiating the client does not send a request. Redirects are not followed.
final class AiKanaGoogleClient {
    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
    private let session: URLSession
    private var task: URLSessionDataTask?

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.httpShouldSetCookies = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 10
        #if !os(Linux)
        config.waitsForConnectivity = false
        #endif
        session = URLSession(configuration: config, delegate: NoRedirects(), delegateQueue: nil)
    }

    func cancel() { task?.cancel(); task = nil }
    deinit { task?.cancel(); session.invalidateAndCancel() }

    func fetch(_ reading: String, completion: @escaping (Result<[String], Error>) -> Void) {
        cancel()
        let request: URLRequest
        do { request = try AiKanaGoogleCandidates.request(for: reading) }
        catch { completion(.failure(error)); return }
        task = session.dataTask(with: request) { data, response, error in
            let result: Result<[String], Error>
            if error != nil {
                result = .failure(AiKanaGoogleCandidates.Failure.transport)
            } else if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                result = .failure(AiKanaGoogleCandidates.Failure.http(http.statusCode))
            } else if let data, let http = response as? HTTPURLResponse,
                      http.url?.scheme == "https", http.url?.host == "www.google.com" {
                result = Result { try AiKanaGoogleCandidates.decode(data, reading: reading) }
            } else {
                result = .failure(AiKanaGoogleCandidates.Failure.response)
            }
            DispatchQueue.main.async { completion(result) }
        }
        task?.resume()
    }
}
