import Foundation

struct APIKeyResolution {
    let key: String
    let sourceDescription: String
}

enum APIKeyResolver {
    static func resolve() -> APIKeyResolution? {
        if let key = clean(ProcessInfo.processInfo.environment["API_FOOTBALL_KEY"]) {
            return APIKeyResolution(key: key, sourceDescription: "环境变量")
        }

        for url in secretFileCandidates() {
            guard let key = key(from: url) else { continue }
            return APIKeyResolution(key: key, sourceDescription: "本地 Config/Secrets.xcconfig")
        }

        return nil
    }

    static var statusText: String {
        resolve() == nil ? "未检测到" : "已配置"
    }

    private static func secretFileCandidates() -> [URL] {
        let fileManager = FileManager.default
        var roots: [URL] = []

        if let projectRoot = clean(ProcessInfo.processInfo.environment["HALFTIME_ALERT_PROJECT_ROOT"]) {
            roots.append(URL(fileURLWithPath: projectRoot, isDirectory: true))
        }

        roots.append(URL(fileURLWithPath: fileManager.currentDirectoryPath, isDirectory: true))

        let bundleRoot = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        roots.append(bundleRoot)
        roots.append(bundleRoot.appendingPathComponent("../..").standardizedFileURL)

        var seen = Set<String>()
        return roots
            .map { $0.standardizedFileURL.appendingPathComponent("Config/Secrets.xcconfig") }
            .filter { seen.insert($0.path).inserted }
    }

    private static func key(from url: URL) -> String? {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }

        for line in text.components(separatedBy: .newlines) {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedLine.hasPrefix("#"),
                  let separator = trimmedLine.firstIndex(of: "=")
            else {
                continue
            }

            let name = trimmedLine[..<separator].trimmingCharacters(in: .whitespacesAndNewlines)
            guard name == "API_FOOTBALL_KEY" else { continue }

            let rawValue = trimmedLine[trimmedLine.index(after: separator)...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            return clean(String(rawValue))
        }

        return nil
    }

    private static func clean(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty,
              value != "replace_with_your_api_football_key"
        else {
            return nil
        }
        return value
    }
}
