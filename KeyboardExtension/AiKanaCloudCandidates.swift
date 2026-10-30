import Foundation

/// Cloud candidate transport. No requests are sent until an endpoint and
/// explicit user consent are configured in a future settings release.
final class AiKanaCloudCandidates {
    struct Response: Decodable {
        let candidates: [String]
    }

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// The caller must enforce user opt-in, network availability, and
    /// secure-text-field exclusions. The endpoint must be HTTPS.
    func fetch(reading: String,
               endpoint: URL?,
               consent: Bool,
               testToken: String?,
               completion: @escaping (Result<[String], Error>) -> Void) {
        guard consent, let testToken, !testToken.isEmpty, let endpoint,
              endpoint.scheme?.lowercased() == "https",
              !reading.isEmpty, reading.count <= 100 else {
            completion(.success([]))
            return
        }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(testToken, forHTTPHeaderField: "X-AiKana-Test-Token")
        request.timeoutInterval = 2
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["reading": reading])
        session.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data,
                  data.count <= 64_000,
                  let decoded = try? JSONDecoder().decode(Response.self, from: data) else {
                completion(.success([]))
                return
            }
            completion(.success(Array(decoded.candidates.filter {
                !$0.isEmpty && $0.count <= 80
            }.prefix(8))))
        }.resume()
    }
}
