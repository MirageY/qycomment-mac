import Foundation

enum AppConstants {
    static let appName = "Q音增评助手"
    static let appVersion = "v1.0.0"
    static let appVersionNum = "1.0.0"
    static let developer = "开发：尼卡"
    static let allowedArtist = "周深"

    static let homeUrl = "https://y.qq.com/"
    static let songUrlPrefix = "https://y.qq.com/n/ryqq_v2/songDetail/"
    static let defaultSongId = "758084173"
    static let defaultSongMid = "001qmLlq1jXdUZ"
    static let defaultSongUrl = "https://y.qq.com/n/ryqq_v2/songDetail/001qmLlq1jXdUZ"
    static let defaultSongName = "Edge of the Knife - 周深"

    static let desktopUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    static let loginCookieNames: Set<String> = ["qm_keyst", "qqmusic_key", "psrf_qqunionid", "psrf_qqopenid"]

    static let defaultEmojis = "💙 🐳 🌊 🎵 🎤 🌙 ⭐ 🎼 💎 🌌"

    static let atYbPrompts: [String] = [
        "帮我从声乐角度点评一下这首歌",
        "周深在这首歌里的唱腔有什么细节值得注意",
        "这首歌的混音和空间感听起来怎么样",
        "如果给这首歌写一段短乐评你会怎么写",
        "这首歌的情绪层次是怎么一步步递进的",
        "主歌和副歌的反差感体现在哪里",
        "用三个关键词形容这首歌的氛围",
        "这首歌的器乐编排有哪些巧思",
        "第一次听这首歌最容易被哪一处抓耳",
        "这首歌适合搭配什么样的画面或场景来听",
        "从人声控制力来看这首歌难唱吗",
        "这首歌的尾音和和声设计有什么讲究",
        "为什么这首歌越循环越觉得耐听",
        "这首歌在周深的作品里属于什么曲风方向",
        "用一句话向没听过的人安利这首歌",
        "这首歌高潮部分的张力是怎么营造出来的",
        "戴耳机听这首歌能注意到哪些隐藏细节",
        "这首歌的律动和节拍设计有什么特别之处"
    ]

    struct PresetDef {
        let roundsPerBatch: Int
        let totalBatches: Int
        let roundIntervalSeconds: Double
        let batchBreakHours: Double
        let perMinute: Double
    }

    static let presetOrder = ["快速", "标准", "舒缓", "自定义"]
    static let presets: [String: PresetDef] = [
        "快速": PresetDef(roundsPerBatch: 10, totalBatches: 5, roundIntervalSeconds: 30, batchBreakHours: 0.3, perMinute: 7.5),
        "标准": PresetDef(roundsPerBatch: 10, totalBatches: 6, roundIntervalSeconds: 45, batchBreakHours: 0.5, perMinute: 7.0),
        "舒缓": PresetDef(roundsPerBatch: 10, totalBatches: 4, roundIntervalSeconds: 60, batchBreakHours: 0.8, perMinute: 6.0)
    ]

    static let defaultCopy: [String] = {
        if let url = Bundle.main.url(forResource: "copy_default", withExtension: "txt"),
           let raw = try? String(contentsOf: url, encoding: .utf8) {
            let lines = raw
                .replacingOccurrences(of: "\r\n", with: "\n")
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if !lines.isEmpty { return lines }
        }
        return ["戴上耳机按下播放的那一刻，周深对强弱转换的把控简直像在耳边讲故事，听完一遍脑海里还在反复回响。"]
    }()

    static let automationJs: String = {
        if let url = Bundle.main.url(forResource: "automation", withExtension: "js"),
           let raw = try? String(contentsOf: url, encoding: .utf8) {
            return raw
        }
        return ""
    }()
}

struct AccountDto: Codable {
    var id: String
    var name: String
    var selected: Bool
    var group: String
    var avatarUrl: String
    var customName: Bool
    var storeUuid: String?
}

struct EngineParams: Codable {
    var mode: String = "parallel" // "parallel" or "wave"
    var perRound: Int = 8
    var roundsPerBatch: Int = 10
    var totalBatches: Int = 6
    var roundIntervalSeconds: Double = 45
    var perMinute: Double = 7.0
    var batchBreakHours: Double = 0.5
    var waveSize: Int = 5
    var dailyCap: Int = 0
    var frequentRestMin: Int = 10
    var typeMin: Int = 15
    var typeMax: Int = 45
    var retryOnce: Bool = true
    var refreshEachBatch: Bool = true
    var atYuanbao: Bool = true
    var addEmoji: Bool = true
}

struct AppConfig: Codable {
    var accounts: [AccountDto] = []
    var params: EngineParams = EngineParams()
    var targetUrl: String = AppConstants.defaultSongUrl
    var targetName: String = AppConstants.defaultSongName
    var emojis: String = AppConstants.defaultEmojis
    var preset: String = "标准"
    var lastSearch: String = ""
    var leftWidth: Double = 406
}

struct AccountRecordSummary: Codable {
    var name: String
    var sent: Int
    var failed: Int
    var note: String
}

struct TaskRecord: Codable {
    var id: String
    var songName: String
    var startTime: String
    var durationSeconds: Int
    var totalSent: Int
    var totalFailed: Int
    var stoppedManually: Bool
    var accounts: [AccountRecordSummary]
}

struct SearchItem {
    let mid: String
    let title: String
    let singer: String
    let album: String

    var displayText: String {
        if album.isEmpty { return "\(title) — \(singer)" }
        return "\(title) — \(singer) 《\(album)》"
    }
}

struct LogEntry {
    let timestamp: String
    let level: String   // "ok", "warn", "error", "info", "dim"
    let message: String
    let isRunLog: Bool
    let accountId: String
}

struct SavedCookie: Codable {
    let name: String
    let value: String
    let domain: String
    let path: String
    let isSecure: Bool
    let expiresTimestamp: Double?
}

final class AppStorage {
    static let shared = AppStorage()

    let baseDir: URL
    let configUrl: URL
    let copyUrl: URL
    let historyUrl: URL
    let cookiesDir: URL

    private init() {
        let fm = FileManager.default
        let appSup = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        baseDir = appSup.appendingPathComponent("QyCommentZhouShen", isDirectory: true)
        cookiesDir = baseDir.appendingPathComponent("cookies", isDirectory: true)
        configUrl = baseDir.appendingPathComponent("config.json")
        copyUrl = baseDir.appendingPathComponent("copy.txt")
        historyUrl = baseDir.appendingPathComponent("history.json")
        try? fm.createDirectory(at: baseDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: cookiesDir, withIntermediateDirectories: true)
    }

    func loadConfig() -> AppConfig {
        if let data = try? Data(contentsOf: configUrl),
           var cfg = try? JSONDecoder().decode(AppConfig.self, from: data) {
            if cfg.emojis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                cfg.emojis = AppConstants.defaultEmojis
            }
            if cfg.targetUrl.isEmpty || !ArtistGuard.isSingerAllowed(cfg.targetName) {
                cfg.targetUrl = AppConstants.defaultSongUrl
                cfg.targetName = AppConstants.defaultSongName
            }
            return cfg
        }
        return AppConfig()
    }

    func saveConfig(_ cfg: AppConfig) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted]
        if let data = try? enc.encode(cfg) {
            try? data.write(to: configUrl, options: .atomic)
        }
    }

    func loadCopy() -> [String] {
        if let raw = try? String(contentsOf: copyUrl, encoding: .utf8) {
            let lines = raw
                .replacingOccurrences(of: "\r\n", with: "\n")
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if !lines.isEmpty { return lines }
        }
        saveCopy(AppConstants.defaultCopy)
        return AppConstants.defaultCopy
    }

    func saveCopy(_ lines: [String]) {
        let text = lines.joined(separator: "\n") + "\n"
        try? text.write(to: copyUrl, atomically: true, encoding: .utf8)
    }

    func loadHistory() -> [TaskRecord] {
        if let data = try? Data(contentsOf: historyUrl),
           let list = try? JSONDecoder().decode([TaskRecord].self, from: data) {
            return list
        }
        return []
    }

    func saveHistory(_ list: [TaskRecord]) {
        let trimmed = Array(list.prefix(50))
        if let data = try? JSONEncoder().encode(trimmed) {
            try? data.write(to: historyUrl, options: .atomic)
        }
    }

    func cookieFileUrl(for accountId: String) -> URL {
        return cookiesDir.appendingPathComponent("\(accountId).json")
    }

    func saveCookies(_ cookies: [HTTPCookie], for accountId: String) {
        let saved = cookies.compactMap { c -> SavedCookie? in
            guard c.domain.contains("qq.com") || c.domain.contains("y.qq.com") else { return nil }
            return SavedCookie(
                name: c.name,
                value: c.value,
                domain: c.domain,
                path: c.path,
                isSecure: c.isSecure,
                expiresTimestamp: c.expiresDate?.timeIntervalSince1970
            )
        }
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: cookieFileUrl(for: accountId), options: .atomic)
        }
    }

    func loadCookies(for accountId: String) -> [HTTPCookie] {
        guard let data = try? Data(contentsOf: cookieFileUrl(for: accountId)),
              let saved = try? JSONDecoder().decode([SavedCookie].self, from: data) else {
            return []
        }
        var out: [HTTPCookie] = []
        for s in saved {
            var props: [HTTPCookiePropertyKey: Any] = [
                .name: s.name,
                .value: s.value,
                .domain: s.domain,
                .path: s.path
            ]
            if s.isSecure { props[.secure] = "TRUE" }
            if let exp = s.expiresTimestamp {
                props[.expires] = Date(timeIntervalSince1970: exp)
            }
            if let ck = HTTPCookie(properties: props) {
                out.append(ck)
            }
        }
        return out
    }

    func removeCookies(for accountId: String) {
        try? FileManager.default.removeItem(at: cookieFileUrl(for: accountId))
    }
}

enum ArtistGuard {
    static func isSingerAllowed(_ text: String) -> Bool {
        return text.contains(AppConstants.allowedArtist)
    }

    static func extractSongMid(from url: String) -> String? {
        guard let range = url.range(of: "songDetail/") else { return nil }
        let tail = String(url[range.upperBound...])
        let clean = tail.components(separatedBy: CharacterSet(charactersIn: "?#/&")).first ?? ""
        return clean.isEmpty ? nil : clean
    }

    static func searchSongs(keyword: String, completion: @escaping (_ allowed: [SearchItem], _ totalRaw: Int, _ error: String?) -> Void) {
        let q = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            completion([], 0, nil)
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let payload: [String: Any] = [
                "comm": ["ct": 24, "cv": 4747474],
                "req": [
                    "module": "music.search.SearchCgiService",
                    "method": "DoSearchForQQMusicDesktop",
                    "param": [
                        "query": q,
                        "search_type": 0,
                        "num_per_page": 25,
                        "page_num": 1
                    ]
                ]
            ]
            guard let url = URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg"),
                  let body = try? JSONSerialization.data(withJSONObject: payload) else {
                DispatchQueue.main.async { completion([], 0, "请求构建失败") }
                return
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 10
            req.httpBody = body
            req.setValue("application/json;charset=UTF-8", forHTTPHeaderField: "Content-Type")
            req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
            req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")

            URLSession.shared.dataTask(with: req) { data, _, err in
                if let err = err {
                    DispatchQueue.main.async { completion([], 0, err.localizedDescription) }
                    return
                }
                guard let data = data,
                      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let r = root["req"] as? [String: Any],
                      let d = r["data"] as? [String: Any],
                      let b = d["body"] as? [String: Any],
                      let song = b["song"] as? [String: Any],
                      let list = song["list"] as? [[String: Any]] else {
                    DispatchQueue.main.async { completion([], 0, "未解析到搜索结果") }
                    return
                }
                var allowed: [SearchItem] = []
                var seen = Set<String>()
                for item in list {
                    let mid = (item["mid"] as? String) ?? ""
                    let title = (item["title"] as? String) ?? (item["name"] as? String) ?? ""
                    let singers = (item["singer"] as? [[String: Any]]) ?? []
                    let singerNames = singers.compactMap { $0["name"] as? String }.joined(separator: " / ")
                    let albumObj = item["album"] as? [String: Any]
                    let album = (albumObj?["name"] as? String) ?? ""
                    guard !mid.isEmpty, !title.isEmpty, seen.insert(mid).inserted else { continue }
                    if isSingerAllowed(singerNames) {
                        allowed.append(SearchItem(mid: mid, title: title, singer: singerNames, album: album))
                    }
                }
                DispatchQueue.main.async {
                    completion(allowed, list.count, nil)
                }
            }.resume()
        }
    }

    static func verifySong(mid: String, completion: @escaping (_ allowed: Bool?, _ title: String, _ singer: String) -> Void) {
        let payload: [String: Any] = [
            "comm": ["ct": 24, "cv": 0],
            "songinfo": [
                "module": "music.pf_song_detail_svr",
                "method": "get_song_detail_yqq",
                "param": ["song_mid": mid]
            ]
        ]
        guard let url = URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg"),
              let body = try? JSONSerialization.data(withJSONObject: payload) else {
            completion(nil, "", "")
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 8
        req.httpBody = body
        req.setValue("application/json;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data = data,
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let si = root["songinfo"] as? [String: Any],
                  let d = si["data"] as? [String: Any],
                  let track = d["track_info"] as? [String: Any] else {
                DispatchQueue.main.async { completion(nil, "", "") }
                return
            }
            let title = (track["title"] as? String) ?? (track["name"] as? String) ?? ""
            let singers = (track["singer"] as? [[String: Any]]) ?? []
            let singer = singers.compactMap { $0["name"] as? String }.joined(separator: " / ")
            DispatchQueue.main.async {
                completion(isSingerAllowed(singer), title, singer)
            }
        }.resume()
    }
}
