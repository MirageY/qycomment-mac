import Foundation
import CommonCrypto

struct RankProfileDto: Codable {
    var userId: String = ""
    var deviceId: String = ""
    var nickname: String = ""
    var backfilled: Bool = false
}

struct RankRowItem {
    let rank: Int
    let mask: String
    let nickname: String
    let count: Int
    let isMe: Bool
}

struct RankBoardData {
    let ok: Bool
    let errorMsg: String
    let tab: String
    let day: String
    let song: String
    let songs: [String]
    let globalToday: Int
    let globalWeek: Int
    let globalTotal: Int
    let globalSongTotal: Int
    let usersCount: Int
    let meNickname: String
    let meCount: Int
    let meRank: Int
    let meGapToPrev: Int
    let meTodayAll: Int
    let meWeekAll: Int
    let meTotalAll: Int
    let list: [RankRowItem]
}

final class RankClient {
    static let shared = RankClient()

    private let apiBase = "https://qy.bield.com"
    private let signSecret = "QyShen#2026!BlueWhale$RankKey9v"
    private let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    private let lock = NSLock()
    private let profileUrl: URL

    private init() {
        profileUrl = AppStorage.shared.baseDir.appendingPathComponent("rank_profile.json")
    }

    private func randomCode(prefix: String, len: Int) -> String {
        var out = prefix
        for _ in 0..<len {
            let idx = Int.random(in: 0..<alphabet.count)
            out.append(alphabet[idx])
        }
        return out
    }

    func loadProfile() -> RankProfileDto {
        lock.lock()
        defer { lock.unlock() }
        var p = RankProfileDto()
        if let data = try? Data(contentsOf: profileUrl),
           let decoded = try? JSONDecoder().decode(RankProfileDto.self, from: data) {
            p = decoded
        }
        var dirty = false
        if p.userId.count < 4 {
            p.userId = randomCode(prefix: "ZS", len: 6)
            dirty = true
        }
        if p.deviceId.count < 8 {
            p.deviceId = randomCode(prefix: "MC", len: 12)
            dirty = true
        }
        if p.nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let tail = String(p.userId.suffix(4))
            p.nickname = "生米_\(tail)"
            dirty = true
        }
        if dirty {
            saveProfileLocalLocked(p)
        }
        return p
    }

    private func saveProfileLocalLocked(_ p: RankProfileDto) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted]
        if let data = try? enc.encode(p) {
            try? data.write(to: profileUrl, options: .atomic)
        }
    }

    private func hmacSha256Hex(secret: String, message: String) -> String {
        let keyData = Data(secret.utf8)
        let msgData = Data(message.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        keyData.withUnsafeBytes { keyBytes in
            msgData.withUnsafeBytes { msgBytes in
                CCHmac(
                    CCHmacAlgorithm(kCCHmacAlgSHA256),
                    keyBytes.baseAddress, keyData.count,
                    msgBytes.baseAddress, msgData.count,
                    &digest
                )
            }
        }
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func postSignedSync(path: String, payload: [String: Any]) -> [String: Any]? {
        guard let url = URL(string: apiBase + path),
              let bodyData = try? JSONSerialization.data(withJSONObject: payload),
              let bodyStr = String(data: bodyData, encoding: .utf8) else { return nil }
        let ts = String(Int64(Date().timeIntervalSince1970))
        let sig = hmacSha256Hex(secret: signSecret, message: "\(ts)\n\(bodyStr)")

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 8
        req.httpBody = bodyData
        req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue(ts, forHTTPHeaderField: "X-Qy-Ts")
        req.setValue(sig, forHTTPHeaderField: "X-Qy-Sig")

        let sem = DispatchSemaphore(value: 0)
        var out: [String: Any]?
        URLSession.shared.dataTask(with: req) { data, _, _ in
            if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                out = obj
            }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 9)
        return out
    }

    func updateProfile(nickname: String, syncCode: String, completion: @escaping (_ profile: RankProfileDto, _ onlineOk: Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            var p = self.loadProfile()
            var switched = false
            let cleanedCode = syncCode.trimmingCharacters(in: .whitespacesAndNewlines)
                .uppercased()
                .replacingOccurrences(of: "[^A-Z0-9_-]", with: "", options: .regularExpression)
            if cleanedCode.count >= 4 && cleanedCode.count <= 24 {
                if cleanedCode != p.userId { switched = true }
                p.userId = cleanedCode
            }
            let cleanedNick = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "[\\r\\n\\t]+", with: " ", options: .regularExpression)
            let hasExplicitNick = !cleanedNick.isEmpty
            if hasExplicitNick {
                p.nickname = String(cleanedNick.prefix(20))
            }
            self.lock.lock()
            self.saveProfileLocalLocked(p)
            self.lock.unlock()

            var payload: [String: Any] = ["user_id": p.userId]
            if !switched || hasExplicitNick {
                payload["nickname"] = p.nickname
            }
            var onlineOk = false
            if let resp = self.postSignedSync(path: "/api/v1/profile", payload: payload),
               (resp["ok"] as? Bool) == true {
                onlineOk = true
                if let u = resp["user"] as? [String: Any],
                   let srvNick = u["nickname"] as? String, !srvNick.isEmpty {
                    p.nickname = srvNick
                    self.lock.lock()
                    self.saveProfileLocalLocked(p)
                    self.lock.unlock()
                }
            }
            DispatchQueue.main.async { completion(p, onlineOk) }
        }
    }

    func backfillHistory(_ history: [TaskRecord], completion: @escaping (_ accepted: Int) -> Void) {
        DispatchQueue.global(qos: .utility).async {
            var p = self.loadProfile()
            if p.backfilled {
                DispatchQueue.main.async { completion(0) }
                return
            }
            var records: [[String: Any]] = []
            for (idx, r) in history.prefix(50).enumerated() where r.totalSent > 0 {
                records.append([
                    "id": r.id.isEmpty ? "h_\(idx)" : r.id,
                    "song": r.songName.isEmpty ? "Dumb" : r.songName,
                    "date": r.startTime,
                    "count": r.totalSent
                ])
            }
            if records.isEmpty {
                p.backfilled = true
                self.lock.lock()
                self.saveProfileLocalLocked(p)
                self.lock.unlock()
                DispatchQueue.main.async { completion(0) }
                return
            }
            let payload: [String: Any] = [
                "user_id": p.userId,
                "nickname": p.nickname,
                "device_id": p.deviceId,
                "records": records
            ]
            if let resp = self.postSignedSync(path: "/api/v1/backfill", payload: payload),
               (resp["ok"] as? Bool) == true {
                p.backfilled = true
                self.lock.lock()
                self.saveProfileLocalLocked(p)
                self.lock.unlock()
                let acc = (resp["accepted"] as? Int) ?? 0
                DispatchQueue.main.async { completion(acc) }
                return
            }
            DispatchQueue.main.async { completion(0) }
        }
    }

    func reportDelta(song: String, delta: Int, eventId: String, completion: ((Bool) -> Void)? = nil) {
        guard delta > 0 else {
            completion?(true)
            return
        }
        DispatchQueue.global(qos: .utility).async {
            let p = self.loadProfile()
            let payload: [String: Any] = [
                "user_id": p.userId,
                "nickname": p.nickname,
                "song": song.isEmpty ? "Dumb" : song,
                "delta": min(delta, 200),
                "event_id": eventId,
                "platform": "mac"
            ]
            let resp = self.postSignedSync(path: "/api/v1/report", payload: payload)
            let ok = (resp?["ok"] as? Bool) == true
            if let cb = completion {
                DispatchQueue.main.async { cb(ok) }
            }
        }
    }

    func fetchBoard(tab: String, song: String, completion: @escaping (RankBoardData) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let p = self.loadProfile()
            let effTab = tab.isEmpty ? "day" : tab
            let effSong = song.isEmpty ? "Dumb" : song
            let fail = RankBoardData(
                ok: false, errorMsg: "排行榜暂时连不上，请稍后点刷新重试",
                tab: effTab, day: "", song: effSong, songs: ["Dumb"],
                globalToday: 0, globalWeek: 0, globalTotal: 0, globalSongTotal: 0, usersCount: 0,
                meNickname: p.nickname, meCount: 0, meRank: 0, meGapToPrev: 0,
                meTodayAll: 0, meWeekAll: 0, meTotalAll: 0, list: []
            )
            var comps = URLComponents(string: self.apiBase + "/api/v1/board")
            comps?.queryItems = [
                URLQueryItem(name: "tab", value: effTab),
                URLQueryItem(name: "song", value: effSong),
                URLQueryItem(name: "user_id", value: p.userId)
            ]
            guard let url = comps?.url else {
                DispatchQueue.main.async { completion(fail) }
                return
            }
            var req = URLRequest(url: url)
            req.timeoutInterval = 8
            let sem = DispatchSemaphore(value: 0)
            var root: [String: Any]?
            URLSession.shared.dataTask(with: req) { data, _, _ in
                if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    root = obj
                }
                sem.signal()
            }.resume()
            _ = sem.wait(timeout: .now() + 9)

            guard let r = root, (r["ok"] as? Bool) == true else {
                DispatchQueue.main.async { completion(fail) }
                return
            }
            let g = (r["global"] as? [String: Any]) ?? [:]
            let me = (r["me"] as? [String: Any]) ?? [:]
            let rawList = (r["list"] as? [[String: Any]]) ?? []
            let rows = rawList.map { row in
                RankRowItem(
                    rank: (row["rank"] as? Int) ?? 0,
                    mask: (row["user_id_mask"] as? String) ?? "",
                    nickname: (row["nickname"] as? String) ?? "",
                    count: (row["count"] as? Int) ?? 0,
                    isMe: (row["is_me"] as? Bool) ?? false
                )
            }
            let board = RankBoardData(
                ok: true,
                errorMsg: "",
                tab: (r["tab"] as? String) ?? effTab,
                day: (r["day"] as? String) ?? "",
                song: (r["song"] as? String) ?? effSong,
                songs: (r["songs"] as? [String]) ?? ["Dumb"],
                globalToday: (g["today"] as? Int) ?? 0,
                globalWeek: (g["week"] as? Int) ?? 0,
                globalTotal: (g["total"] as? Int) ?? 0,
                globalSongTotal: (g["song_total"] as? Int) ?? 0,
                usersCount: (g["users_count"] as? Int) ?? 0,
                meNickname: (me["nickname"] as? String) ?? p.nickname,
                meCount: (me["count"] as? Int) ?? 0,
                meRank: (me["rank"] as? Int) ?? 0,
                meGapToPrev: (me["gap_to_prev"] as? Int) ?? 0,
                meTodayAll: (me["today_all"] as? Int) ?? 0,
                meWeekAll: (me["week_all"] as? Int) ?? 0,
                meTotalAll: (me["total_all"] as? Int) ?? 0,
                list: rows
            )
            DispatchQueue.main.async { completion(board) }
        }
    }
}
