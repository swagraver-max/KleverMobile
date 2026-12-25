import Foundation
import Combine

final class SuggestService: ObservableObject {
    @Published var suggestions: [String] = []

    private var cache: [String: (value: [String], at: Date)] = [:]
    private let cacheTTL: TimeInterval = 45
    private var workItem: DispatchWorkItem?
    private var task: URLSessionDataTask?
    private var currentKey: String = ""

    func fetch(query: String, engine: SearchEngine) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        workItem?.cancel()
        task?.cancel()
        guard !trimmed.isEmpty else {
            currentKey = ""
            suggestions = []
            return
        }
        let key = engine.rawValue + "|" + trimmed.lowercased()
        currentKey = key
        if let hit = cache[key], Date().timeIntervalSince(hit.at) < cacheTTL {
            suggestions = hit.value
            return
        }
        let item = DispatchWorkItem { [weak self] in
            self?.request(query: trimmed, engine: engine, key: key)
        }
        workItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    func clear() {
        suggestions = []
        currentKey = ""
    }

    private func request(query: String, engine: SearchEngine, key: String) {
        guard let url = url(for: engine, query: query) else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 2.4
        request.setValue("application/json,text/javascript,*/*;q=0.8", forHTTPHeaderField: "Accept")
        if engine == .yandex {
            request.setValue("https://yandex.ru/", forHTTPHeaderField: "Referer")
        }
        let dataTask = URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            guard let data = data, let parsed = SuggestService.parse(data: data, engine: engine, query: query) else { return }
            DispatchQueue.main.async {
                guard let self = self, self.currentKey == key else { return }
                self.cache[key] = (parsed, Date())
                self.suggestions = parsed
            }
        }
        task = dataTask
        dataTask.resume()
    }

    private func url(for engine: SearchEngine, query: String) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=?+ ")
        guard let q = query.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        switch engine {
        case .google:
            return URL(string: "https://suggestqueries.google.com/complete/search?client=chrome&hl=ru&gl=ru&ie=utf-8&oe=utf-8&q=\(q)")
        case .yandex:
            return URL(string: "https://suggest.yandex.ru/suggest-ff.cgi?part=\(q)&uil=ru&v=4&sn=10")
        case .ddg, .brave, .ecosia:
            return URL(string: "https://duckduckgo.com/ac/?q=\(q)")
        case .bing:
            return URL(string: "https://api.bing.com/osjson.aspx?query=\(q)")
        }
    }

    private static func parse(data: Data, engine: SearchEngine, query: String) -> [String]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) else { return nil }
        var raw: [String] = []
        switch engine {
        case .google, .bing:
            if let arr = json as? [Any], arr.count > 1, let list = arr[1] as? [Any] {
                raw = list.compactMap { $0 as? String }
            }
        case .yandex:
            if let arr = json as? [Any] {
                for el in arr {
                    if let s = el as? String {
                        raw.append(s)
                    } else if let sub = el as? [Any], let s = sub.first as? String {
                        raw.append(s)
                    }
                }
            }
        case .ddg, .brave, .ecosia:
            if let arr = json as? [Any] {
                for el in arr {
                    if let s = el as? String {
                        raw.append(s)
                    } else if let dict = el as? [String: Any], let s = dict["phrase"] as? String {
                        raw.append(s)
                    }
                }
            }
        }
        let ql = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var seen = Set<String>()
        var out: [String] = []
        for item in raw {
            let cleaned = item
                .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if cleaned.isEmpty { continue }
            let lower = cleaned.lowercased()
            if lower == ql || seen.contains(lower) { continue }
            seen.insert(lower)
            out.append(cleaned)
            if out.count >= 8 { break }
        }
        return out
    }
}
