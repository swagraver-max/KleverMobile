import Foundation

enum ImportParsers {
    static func parsePasswordsCSV(_ text: String) -> [(site: String, login: String, password: String)] {
        var result: [(String, String, String)] = []
        let lines = text.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            let fields = parseCSVLine(line)
            if fields.count < 3 { continue }
            if index == 0 && fields[0].lowercased() == "name" && fields.count > 1 && fields[1].lowercased() == "url" {
                continue
            }
            var site = ""
            var login = ""
            var password = ""
            if fields.count >= 4 {
                site = fields[1].isEmpty ? fields[0] : fields[1]
                login = fields[2]
                password = fields[3]
            } else {
                site = fields[0]
                login = fields[1]
                password = fields[2]
            }
            let trimmedSite = site.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedLogin = login.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedSite.isEmpty || password.isEmpty { continue }
            result.append((trimmedSite, trimmedLogin, password))
        }
        return result
    }

    private static func parseCSVLine(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var inQuotes = false
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        current.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    current.append(ch)
                }
            } else if ch == "\"" {
                inQuotes = true
            } else if ch == "," {
                fields.append(current)
                current = ""
            } else {
                current.append(ch)
            }
            i += 1
        }
        fields.append(current)
        return fields
    }

    static func parseBookmarksHTML(_ html: String) -> [(url: String, title: String)] {
        var result: [(String, String)] = []
        let pattern = "<a\\s+[^>]*href\\s*=\\s*\"([^\"]+)\"[^>]*>(.*?)</a>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return []
        }
        let ns = html as NSString
        let matches = regex.matches(in: html, options: [], range: NSRange(location: 0, length: ns.length))
        var seen = Set<String>()
        for match in matches {
            guard match.numberOfRanges >= 3 else { continue }
            let url = ns.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
            var title = ns.substring(with: match.range(at: 2))
            title = title.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            title = title
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let lower = url.lowercased()
            guard lower.hasPrefix("http://") || lower.hasPrefix("https://") else { continue }
            if seen.insert(url).inserted {
                result.append((url, title.isEmpty ? url : title))
            }
        }
        return result
    }
}
