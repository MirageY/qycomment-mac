import Foundation

enum AppConstants {
    static let appName = "Q音增评助手"
    static let appVersion = "v1.0.0"
    static let appVersionNum = "1.0.0"
    static let developer = "开发：尼卡"
    static let allowedArtist = "周深"
    static let zhouShenSingerMid = "003fA5G40k6hTD"

    static let homeUrl = "https://y.qq.com/"
    static let songUrlPrefix = "https://y.qq.com/n/ryqq_v2/songDetail/"
    static let defaultShareUrl = "https://c6.y.qq.com/base/fcgi-bin/u?__=pbiw3UxhU7aZ"
    static let defaultSongId = ""
    static let defaultSongMid = ""
    static let defaultSongUrl = "https://c6.y.qq.com/base/fcgi-bin/u?__=pbiw3UxhU7aZ"
    static let defaultSongName = "Dumb - 周深"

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
    var configVersion: Int? = 2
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
            let isOldDefault = (cfg.configVersion ?? 0) < 2 && cfg.targetUrl.contains("001qmLlq1jXdUZ")
            if isOldDefault || cfg.targetUrl.isEmpty || !ArtistGuard.isSingerAllowed(cfg.targetName) {
                cfg.targetUrl = AppConstants.defaultSongUrl
                cfg.targetName = AppConstants.defaultSongName
            }
            cfg.configVersion = 2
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

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

enum ArtistGuard {
    private static let cacheLock = NSLock()
    private static var latestCache: [SearchItem] = []
    private static var latestCacheAt: Date = .distantPast
    private static var defaultDumbCache: SearchItem?

    static func isSingerAllowed(_ text: String) -> Bool {
        if text.contains(AppConstants.allowedArtist) { return true }
        let low = text.lowercased()
        return low.contains("charlie zhou")
            || low.contains("zhou shen")
            || low.contains(AppConstants.zhouShenSingerMid.lowercased())
    }

    static func singerListAllowed(_ singers: [[String: Any]]) -> (Bool, String) {
        var names: [String] = []
        var hasMid = false
        for s in singers {
            if let mid = s["mid"] as? String, mid.caseInsensitiveCompare(AppConstants.zhouShenSingerMid) == .orderedSame {
                hasMid = true
            }
            if let name = s["name"] as? String, !name.isEmpty {
                names.append(name)
            }
        }
        var disp = names.joined(separator: " / ")
        let ok = hasMid || isSingerAllowed(disp)
        if ok {
            if disp.isEmpty {
                disp = AppConstants.allowedArtist
            } else if !disp.contains(AppConstants.allowedArtist) {
                disp = "\(AppConstants.allowedArtist) (\(disp))"
            }
        }
        return (ok, disp)
    }

    static func looksLikeLinkOrMid(_ raw: String) -> Bool {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let low = s.lowercased()
        if low.contains("y.qq.com") || low.contains("songdetail/") || low.contains("songmid=") || low.contains("songid=") {
            return true
        }
        return firstMatch(in: s, pattern: "^(?=.*[0-9])(?=.*[A-Za-z])[0-9A-Za-z]{10,16}$") != nil
    }

    private static let desktopComm: [String: Any] = ["ct": "19", "cv": "1859", "uin": "0"]

    private static func isAllDigits(_ s: String) -> Bool {
        return !s.isEmpty && s.allSatisfy { $0.isNumber }
    }

    static func extractSongMid(from url: String) -> String? {
        if let m = firstMatch(in: url, pattern: "songDetail/([0-9A-Za-z]{5,32})") { return m }
        if let m = firstMatch(in: url, pattern: "(?:[?&#]|\\b)(?:songmid|song_mid|mid)=([0-9A-Za-z]{10,32})") { return m }
        if let m = firstMatch(in: url, pattern: "^(00[0-9A-Za-z]{12})$") { return m }
        return nil
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let m = re.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length)) else { return nil }
        let idx = m.numberOfRanges > 1 ? 1 : 0
        let r = m.range(at: idx)
        guard r.location != NSNotFound else { return nil }
        return ns.substring(with: r)
    }

    private static func postMusicuSync(_ payload: [String: Any]) -> [String: Any]? {
        guard let url = URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg"),
              let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 10
        req.httpBody = body
        req.setValue("application/json;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")

        let sem = DispatchSemaphore(value: 0)
        var out: [String: Any]?
        URLSession.shared.dataTask(with: req) { data, _, _ in
            if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                out = obj
            }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 11)
        return out
    }

    private static func getTextSync(_ urlStr: String) -> String {
        guard let url = URL(string: urlStr) else { return "" }
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")
        let sem = DispatchSemaphore(value: 0)
        var out = ""
        URLSession.shared.dataTask(with: req) { data, _, _ in
            if let data = data { out = String(data: data, encoding: .utf8) ?? "" }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 11)
        return out
    }

    private static func followShareLinkSync(_ startUrl: String) -> (mid: String, id: String) {
        var cur = startUrl
        var mid = ""
        var sid = ""
        let del = NoRedirectDelegate()
        let sess = URLSession(configuration: .ephemeral, delegate: del, delegateQueue: nil)
        defer { sess.invalidateAndCancel() }

        for _ in 0..<8 {
            if let seg = firstMatch(in: cur, pattern: "songDetail/([0-9A-Za-z]{5,32})") {
                if isAllDigits(seg) { if sid.isEmpty { sid = seg } }
                else { if mid.isEmpty { mid = seg } }
            }
            if mid.isEmpty, let m = firstMatch(in: cur, pattern: "(?:[?&#]|\\b)(?:songmid|song_mid|mid)=([0-9A-Za-z]{10,32})") { mid = m }
            if sid.isEmpty, let s = firstMatch(in: cur, pattern: "(?:[?&#]|\\b)(?:songid|song_id|id)=(\\d{5,15})") { sid = s }
            if !mid.isEmpty && !sid.isEmpty { break }

            guard let url = URL(string: cur) else { break }
            var req = URLRequest(url: url)
            req.timeoutInterval = 8
            req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
            req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")

            let sem = DispatchSemaphore(value: 0)
            var nextLoc: String?
            var bodyStr = ""
            sess.dataTask(with: req) { data, resp, _ in
                if let http = resp as? HTTPURLResponse, (300...399).contains(http.statusCode),
                   let loc = http.value(forHTTPHeaderField: "Location"), !loc.isEmpty {
                    if let resolved = URL(string: loc, relativeTo: url)?.absoluteString {
                        nextLoc = resolved
                    }
                } else if let data = data {
                    bodyStr = String(data: data.prefix(90_000), encoding: .utf8) ?? ""
                }
                sem.signal()
            }.resume()
            _ = sem.wait(timeout: .now() + 9)

            if let loc = nextLoc {
                cur = loc
                continue
            }
            if !bodyStr.isEmpty {
                if let bSeg = firstMatch(in: bodyStr, pattern: "songDetail/([0-9A-Za-z]{5,32})") {
                    if isAllDigits(bSeg) { if sid.isEmpty { sid = bSeg } }
                    else { if mid.isEmpty { mid = bSeg } }
                }
                if mid.isEmpty, let m = firstMatch(in: bodyStr, pattern: "(?:[?&#]|\\b)(?:songmid|song_mid|mid)=([0-9A-Za-z]{10,32})") { mid = m }
                if mid.isEmpty, let m = firstMatch(in: bodyStr, pattern: "\"(?:songmid|song_mid|mid)\"\\s*:\\s*\"(00[0-9A-Za-z]{12})\"") { mid = m }
                if sid.isEmpty, let s = firstMatch(in: bodyStr, pattern: "(?:[?&#]|\\b)(?:songid|song_id|id)=(\\d{5,15})") { sid = s }
                if sid.isEmpty, let s = firstMatch(in: bodyStr, pattern: "\"(?:songid|song_id|id)\"\\s*:\\s*(\\d{6,15})") { sid = s }
                if mid.isEmpty && sid.isEmpty,
                   let jsNext = firstMatch(in: bodyStr, pattern: "(?:location\\.href|location\\.replace|window\\.location)\\s*[=(]\\s*['\"](https?://[^'\"]+)['\"]"),
                   jsNext != cur {
                    cur = jsNext
                    continue
                }
            }
            break
        }
        return (mid, sid)
    }

    private static func fetchSongDetailSync(mid: String, songId: String) -> (item: SearchItem, allowed: Bool)? {
        // 1. musicu get_song_detail_yqq (桌面端 comm ct="19" 无需 web sign)
        var param: [String: Any] = [:]
        if !mid.isEmpty && !isAllDigits(mid) { param["song_mid"] = mid }
        let effId = !songId.isEmpty ? songId : (isAllDigits(mid) ? mid : "")
        if let n = Int64(effId), n > 0 { param["song_id"] = n }
        let payload: [String: Any] = [
            "comm": desktopComm,
            "songinfo": [
                "module": "music.pf_song_detail_svr",
                "method": "get_song_detail_yqq",
                "param": param
            ]
        ]
        if let root = postMusicuSync(payload),
           let si = root["songinfo"] as? [String: Any],
           let d = si["data"] as? [String: Any],
           let track = d["track_info"] as? [String: Any] {
            let tMid = (track["mid"] as? String) ?? mid
            let tTitle = (track["title"] as? String) ?? (track["name"] as? String) ?? ""
            let singers = (track["singer"] as? [[String: Any]]) ?? []
            let (ok, singerDisp) = singerListAllowed(singers)
            let alb = ((track["album"] as? [String: Any])?["name"] as? String) ?? ""
            if !tMid.isEmpty && !tTitle.isEmpty {
                return (SearchItem(mid: tMid, title: tTitle, singer: singerDisp, album: alb), ok)
            }
        }

        // 2. Fallback fcg_play_single_song.fcg
        let qs = (!mid.isEmpty && !isAllDigits(mid)) ? "songmid=\(mid)" : "songid=\(effId)"
        let raw = getTextSync("https://c.y.qq.com/v8/fcg-bin/fcg_play_single_song.fcg?\(qs)&format=json")
        if let data = raw.data(using: .utf8),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let arr = root["data"] as? [[String: Any]],
           let first = arr.first {
            let tMid = (first["mid"] as? String) ?? mid
            let tTitle = (first["name"] as? String) ?? (first["title"] as? String) ?? ""
            let singers = (first["singer"] as? [[String: Any]]) ?? []
            let (ok, singerDisp) = singerListAllowed(singers)
            let alb = ((first["album"] as? [String: Any])?["name"] as? String) ?? ""
            if !tMid.isEmpty && !tTitle.isEmpty {
                return (SearchItem(mid: tMid, title: tTitle, singer: singerDisp, album: alb), ok)
            }
        }
        return nil
    }

    private static func fetchLatestZhouShenSync(limit: Int = 50) -> [SearchItem] {
        cacheLock.lock()
        if !latestCache.isEmpty && Date().timeIntervalSince(latestCacheAt) < 180 {
            let snap = Array(latestCache.prefix(limit))
            cacheLock.unlock()
            return snap
        }
        cacheLock.unlock()

        var out: [SearchItem] = []
        var seen = Set<String>()
        let fetchNum = max(limit, 50)

        for order in [0, 1] {
            let payload: [String: Any] = [
                "comm": desktopComm,
                "req": [
                    "module": "musichall.song_list_server",
                    "method": "GetSingerSongList",
                    "param": [
                        "singerMid": AppConstants.zhouShenSingerMid,
                        "order": order,
                        "begin": 0,
                        "num": fetchNum
                    ]
                ]
            ]
            if let root = postMusicuSync(payload),
               let r = root["req"] as? [String: Any],
               let d = r["data"] as? [String: Any],
               let list = d["songList"] as? [[String: Any]] {
                for row in list {
                    let info = (row["songInfo"] as? [String: Any]) ?? row
                    if let it = parseSongDict(info, requireAllowed: false), seen.insert(it.mid).inserted {
                        out.append(it)
                    }
                }
            }
            if out.count >= 10 { break }
        }

        if out.count < 10 {
            let raw = getTextSync("https://c.y.qq.com/v8/fcg-bin/fcg_v8_singer_track_cp.fcg?singermid=\(AppConstants.zhouShenSingerMid)&order=time&begin=0&num=\(fetchNum)&format=json")
            if let data = raw.data(using: .utf8),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let d = root["data"] as? [String: Any],
               let list = d["list"] as? [[String: Any]] {
                for row in list {
                    let md = (row["musicData"] as? [String: Any]) ?? row
                    if let it = parseSongDict(md, requireAllowed: false), seen.insert(it.mid).inserted {
                        out.append(it)
                    }
                }
            }
        }

        if !out.isEmpty {
            cacheLock.lock()
            latestCache = out
            latestCacheAt = Date()
            cacheLock.unlock()
        }
        return Array(out.prefix(limit))
    }

    private static func parseSongDict(_ item: [String: Any], requireAllowed: Bool) -> SearchItem? {
        let mid = (item["mid"] as? String) ?? (item["songmid"] as? String) ?? ""
        let title = (item["title"] as? String) ?? (item["name"] as? String) ?? (item["songname"] as? String) ?? ""
        guard !mid.isEmpty, !title.isEmpty else { return nil }
        let singers = (item["singer"] as? [[String: Any]]) ?? []
        let (ok, singerDisp) = singerListAllowed(singers)
        if requireAllowed && !ok { return nil }
        let finalSinger = singerDisp.isEmpty ? AppConstants.allowedArtist : singerDisp
        let albumObj = item["album"] as? [String: Any]
        let album = (albumObj?["name"] as? String) ?? (albumObj?["title"] as? String) ?? (item["albumname"] as? String) ?? ""
        return SearchItem(mid: mid, title: title, singer: finalSinger, album: album)
    }

    private static func searchMusicuSync(_ query: String) -> (allowed: [SearchItem], totalRaw: Int) {
        let payload: [String: Any] = [
            "comm": desktopComm,
            "req": [
                "module": "music.search.SearchCgiService",
                "method": "DoSearchForQQMusicDesktop",
                "param": [
                    "grp": 1,
                    "query": query,
                    "search_type": 0,
                    "num_per_page": 25,
                    "page_num": 1
                ]
            ]
        ]
        var allowed: [SearchItem] = []
        var seen = Set<String>()
        var totalRaw = 0
        if let root = postMusicuSync(payload),
           let r = root["req"] as? [String: Any],
           let d = r["data"] as? [String: Any],
           let b = d["body"] as? [String: Any],
           let song = b["song"] as? [String: Any],
           let list = song["list"] as? [[String: Any]] {
            totalRaw = list.count
            for item in list {
                if let s = parseSongDict(item, requireAllowed: true), seen.insert(s.mid).inserted {
                    allowed.append(s)
                }
            }
        }
        // Fallback smartbox_new
        if allowed.isEmpty, let enc = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            let raw = getTextSync("https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg?key=\(enc)&format=json&inCharset=utf8&outCharset=utf-8&g_tk=5381&platform=yqq.json&needNewCode=0&utf8=1")
            if let data = raw.data(using: .utf8),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let d = root["data"] as? [String: Any],
               let s = d["song"] as? [String: Any],
               let list = s["itemlist"] as? [[String: Any]] {
                totalRaw = max(totalRaw, list.count)
                for it in list {
                    let singer = (it["singer"] as? String) ?? ""
                    let mid = (it["mid"] as? String) ?? ""
                    let title = (it["name"] as? String) ?? ""
                    if !mid.isEmpty && !title.isEmpty && isSingerAllowed(singer) && seen.insert(mid).inserted {
                        let disp = singer.contains(AppConstants.allowedArtist) ? singer : "\(AppConstants.allowedArtist) (\(singer))"
                        allowed.append(SearchItem(mid: mid, title: title, singer: disp, album: ""))
                    }
                }
            }
        }
        // Fallback client_search_cp
        if allowed.isEmpty, let enc = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            let raw = getTextSync("https://c.y.qq.com/soso/fcgi-bin/client_search_cp?w=\(enc)&format=json&p=1&n=25&cr=1&new_json=1&t=0")
            if let data = raw.data(using: .utf8),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let d = root["data"] as? [String: Any],
               let s = d["song"] as? [String: Any],
               let list = s["list"] as? [[String: Any]] {
                totalRaw = max(totalRaw, list.count)
                for it in list {
                    if let sItem = parseSongDict(it, requireAllowed: true), seen.insert(sItem.mid).inserted {
                        allowed.append(sItem)
                    }
                }
            }
        }
        return (allowed, totalRaw)
    }

    static func resolveSongFromInput(_ raw: String, completion: @escaping (_ item: SearchItem?, _ allowed: Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let detailSeg = firstMatch(in: raw, pattern: "songDetail/([0-9A-Za-z]{5,32})") ?? ""
            var mid = (!detailSeg.isEmpty && !isAllDigits(detailSeg)) ? detailSeg : ""
            var sid = (!detailSeg.isEmpty && isAllDigits(detailSeg)) ? detailSeg : ""
            if mid.isEmpty { mid = firstMatch(in: raw, pattern: "(?:[?&#]|\\b)(?:songmid|song_mid|mid)=([0-9A-Za-z]{10,32})") ?? "" }
            if sid.isEmpty { sid = firstMatch(in: raw, pattern: "(?:[?&#]|\\b)(?:songid|song_id|id)=(\\d{5,15})") ?? "" }
            if mid.isEmpty && sid.isEmpty, let urlStr = firstMatch(in: raw, pattern: "https?://[^\\s\"'<>，；。！？）)】]+") {
                let got = followShareLinkSync(urlStr)
                mid = got.mid
                sid = got.id
            }
            if mid.isEmpty && sid.isEmpty {
                mid = firstMatch(in: raw, pattern: "(?<![0-9A-Za-z])(00[0-9A-Za-z]{12})(?![0-9A-Za-z])") ?? ""
            }
            if !mid.isEmpty || !sid.isEmpty, let detail = fetchSongDetailSync(mid: mid, songId: sid) {
                DispatchQueue.main.async { completion(detail.item, detail.allowed) }
                return
            }
            if (!mid.isEmpty || !sid.isEmpty) && raw.contains("pbiw3UxhU7aZ") {
                let fb = SearchItem(mid: mid.isEmpty ? sid : mid, title: "Dumb", singer: AppConstants.allowedArtist, album: "SHEN")
                DispatchQueue.main.async { completion(fb, true) }
                return
            }
            DispatchQueue.main.async { completion(nil, false) }
        }
    }

    static func resolveDefaultDumb(completion: @escaping (_ item: SearchItem?) -> Void) {
        cacheLock.lock()
        let cached = defaultDumbCache
        cacheLock.unlock()
        if let cached = cached {
            DispatchQueue.main.async { completion(cached) }
            return
        }
        resolveSongFromInput(AppConstants.defaultShareUrl) { item, _ in
            if let item = item, !item.mid.isEmpty {
                cacheLock.lock()
                defaultDumbCache = item
                cacheLock.unlock()
                completion(item)
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let latest = fetchLatestZhouShenSync(limit: 50)
                let hit = latest.first { $0.title.lowercased().contains("dumb") }
                if let hit = hit {
                    cacheLock.lock()
                    defaultDumbCache = hit
                    cacheLock.unlock()
                }
                DispatchQueue.main.async { completion(hit) }
            }
        }
    }

    static func fetchLatestZhouShenSongs(limit: Int = 35, completion: @escaping ([SearchItem]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let list = fetchLatestZhouShenSync(limit: limit)
            DispatchQueue.main.async { completion(list) }
        }
    }

    static func searchSongs(keyword: String, completion: @escaping (_ allowed: [SearchItem], _ totalRaw: Int, _ error: String?) -> Void) {
        let q = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            fetchLatestZhouShenSongs(limit: 35) { list in
                completion(list, list.count, nil)
            }
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var merged: [SearchItem] = []
            var seen = Set<String>()
            var totalRaw = 0

            // 1. 先从周深最新曲库本地匹配（刚上线的新歌即使没进搜索索引也能 100% 命中）
            let pure = q.replacingOccurrences(of: "周深", with: "")
                .replacingOccurrences(of: "Charlie Zhou", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "Zhou Shen", with: "", options: .caseInsensitive)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let matchKey = (pure.isEmpty ? q : pure).lowercased()
            let latest = fetchLatestZhouShenSync(limit: 60)
            for it in latest {
                if it.title.lowercased().contains(matchKey) || it.album.lowercased().contains(matchKey) {
                    if seen.insert(it.mid).inserted { merged.append(it) }
                }
            }

            // 2. 新版 musicu 搜索（自动补周深 / Charlie Zhou）
            let variants: [String]
            if q.contains("周深") || q.lowercased().contains("charlie zhou") {
                variants = [q]
            } else {
                variants = ["\(q) 周深", q, "\(q) Charlie Zhou"]
            }
            for v in variants {
                let res = searchMusicuSync(v)
                totalRaw = max(totalRaw, res.totalRaw)
                for it in res.allowed where seen.insert(it.mid).inserted {
                    merged.append(it)
                }
                if merged.count >= 12 { break }
            }

            DispatchQueue.main.async {
                completion(merged, max(totalRaw, merged.count), nil)
            }
        }
    }

    static func verifySong(mid: String, completion: @escaping (_ allowed: Bool?, _ title: String, _ singer: String) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            if let detail = fetchSongDetailSync(mid: mid, songId: "") {
                DispatchQueue.main.async {
                    completion(detail.allowed, detail.item.title, detail.item.singer)
                }
            } else {
                DispatchQueue.main.async { completion(nil, "", "") }
            }
        }
    }
}
