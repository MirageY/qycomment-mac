import Foundation

final class CommentEngine {
    private let lock = NSLock()
    private var _running = false
    private var _paused = false
    private var _stopRequested = false

    private var startDate: Date = Date()
    private var endDate: Date?
    private var totalSent = 0
    private var totalFail = 0
    private var deck: [String] = []

    var onLog: ((_ level: String, _ message: String, _ isRun: Bool, _ accId: String) -> Void)?
    var onProgress: (() -> Void)?
    var onFinished: ((TaskRecord) -> Void)?

    var isRunning: Bool {
        lock.lock(); defer { lock.unlock() }
        return _running
    }

    var isPaused: Bool {
        lock.lock(); defer { lock.unlock() }
        return _running && _paused
    }

    var stats: (sent: Int, fail: Int, elapsedSec: Int) {
        lock.lock(); defer { lock.unlock() }
        let ref = _running ? Date() : (endDate ?? Date())
        return (totalSent, totalFail, max(0, Int(ref.timeIntervalSince(startDate))))
    }

    func setPaused(_ p: Bool) {
        lock.lock()
        _paused = p
        lock.unlock()
        emitLog("info", p ? "任务已暂停" : "任务已恢复运行", isRun: false, accId: "")
        notifyProgress()
    }

    func stop() {
        lock.lock()
        _stopRequested = true
        _paused = false
        lock.unlock()
        emitLog("info", "正在停止所有账号任务…", isRun: false, accId: "")
    }

    private func shouldStop() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return _stopRequested
    }

    private func waitIfPaused(account: AccountSession) {
        while !shouldStop() {
            let p: Bool = {
                lock.lock(); defer { lock.unlock() }
                return _paused
            }()
            if !p && !account.pausedByUser { break }
            Thread.sleep(forTimeInterval: 0.25)
        }
    }

    private func sleepPausable(_ seconds: Double, account: AccountSession) {
        var remaining = seconds
        while remaining > 0 && !shouldStop() {
            waitIfPaused(account: account)
            if shouldStop() { break }
            let step = min(0.3, remaining)
            Thread.sleep(forTimeInterval: step)
            remaining -= step
        }
    }

    private func nextComment(copyPool: [String], emojis: [String], addEmoji: Bool, atYuanbao: Bool) -> String {
        lock.lock()
        if deck.isEmpty {
            deck = copyPool.shuffled()
        }
        let base = deck.popLast() ?? "周深的声音真的太绝了，每次听都让人心动不已。"
        lock.unlock()

        var text = base
        if addEmoji && !emojis.isEmpty, let em = emojis.randomElement() {
            text += " \(em)"
        }
        if atYuanbao, let q = AppConstants.atYbPrompts.randomElement() {
            text += " @元宝 \(q)"
        }
        return text
    }

    func start(
        accounts: [AccountSession],
        targetUrl: String,
        targetName: String,
        params: EngineParams,
        copyPool: [String],
        emojis: [String]
    ) {
        lock.lock()
        if _running { lock.unlock(); return }
        _running = true
        _paused = false
        _stopRequested = false
        startDate = Date()
        endDate = nil
        totalSent = 0
        totalFail = 0
        deck = copyPool.shuffled()
        lock.unlock()

        for acc in accounts {
            acc.sentCount = 0
            acc.failCount = 0
            acc.statusText = "准备运行"
        }
        notifyProgress()

        let startStr: String = {
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd HH:mm:ss"
            return df.string(from: Date())
        }()

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let isWave = params.mode == "wave"
            let groupSize = isWave ? max(1, min(10, params.waveSize)) : max(1, accounts.count)
            let chunks = stride(from: 0, to: accounts.count, by: groupSize).map {
                Array(accounts[$0..<min($0 + groupSize, accounts.count)])
            }

            if isWave {
                self.emitLog("info", "分批轮换模式：共 \(accounts.count) 个账号，每批 \(groupSize) 个，分 \(chunks.count) 批执行", isRun: false, accId: "")
            } else {
                self.emitLog("info", "多号并行模式：\(accounts.count) 个账号同时启动，各号独立控速（\(String(format: "%.1f", params.perMinute)) 条/分）", isRun: false, accId: "")
            }

            for (waveIdx, waveAccounts) in chunks.enumerated() {
                if self.shouldStop() { break }
                if isWave {
                    self.emitLog("info", "启动第 \(waveIdx + 1)/\(chunks.count) 批账号（\(waveAccounts.count) 个）…", isRun: false, accId: "")
                }
                let wg = DispatchGroup()
                for (idx, acc) in waveAccounts.enumerated() {
                    wg.enter()
                    DispatchQueue.global(qos: .userInitiated).async {
                        defer { wg.leave() }
                        self.runSingleAccount(
                            acc: acc,
                            slotIndex: idx,
                            targetUrl: targetUrl,
                            params: params,
                            copyPool: copyPool,
                            emojis: emojis
                        )
                    }
                }
                wg.wait()
            }

            let stoppedManually = self.shouldStop()
            self.lock.lock()
            self._running = false
            self._paused = false
            self.endDate = Date()
            let finalSent = self.totalSent
            let finalFail = self.totalFail
            let dur = max(1, Int((self.endDate ?? Date()).timeIntervalSince(self.startDate)))
            self.lock.unlock()

            let summaries = accounts.map {
                AccountRecordSummary(name: $0.name, sent: $0.sentCount, failed: $0.failCount, note: $0.statusText)
            }
            let record = TaskRecord(
                id: UUID().uuidString,
                songName: targetName,
                startTime: startStr,
                durationSeconds: dur,
                totalSent: finalSent,
                totalFailed: finalFail,
                stoppedManually: stoppedManually,
                accounts: summaries
            )
            self.emitLog("ok", stoppedManually ? "任务已手动停止（共成功 \(finalSent) 条）" : "全部任务已完成（共成功 \(finalSent) 条，失败 \(finalFail) 条）", isRun: true, accId: "")
            DispatchQueue.main.async {
                self.onProgress?()
                self.onFinished?(record)
            }
        }
    }

    private func runSingleAccount(
        acc: AccountSession,
        slotIndex: Int,
        targetUrl: String,
        params: EngineParams,
        copyPool: [String],
        emojis: [String]
    ) {
        // Stagger start slightly to avoid simultaneous burst
        if slotIndex > 0 {
            let stagger = Double(slotIndex) * 1.8 + Double.random(in: 0.2...1.0)
            sleepPausable(stagger, account: acc)
        }
        if shouldStop() { return }

        // Ensure browser opened & navigated to target song
        let navSem = DispatchSemaphore(value: 0)
        DispatchQueue.main.async {
            _ = acc.ensureWebView(initialUrl: targetUrl)
            if !(acc.webView?.url?.absoluteString.hasPrefix(targetUrl) ?? false) {
                acc.navigate(to: targetUrl)
            }
            acc.statusText = "运行中"
            navSem.signal()
        }
        navSem.wait()
        sleepPausable(3.5, account: acc)

        let minGap = max(2.5, 60.0 / max(0.2, params.perMinute))
        let totalBatches = max(1, params.totalBatches)
        let roundsPerBatch = max(1, params.roundsPerBatch)
        let perRound = max(1, params.perRound)

        var accStopped = false
        for b in 1...totalBatches {
            if shouldStop() || accStopped { break }
            var consecFail = 0
            for r in 1...roundsPerBatch {
                if shouldStop() || accStopped { break }
                for k in 1...perRound {
                    waitIfPaused(account: acc)
                    if shouldStop() || accStopped { break }

                    if params.dailyCap > 0 && acc.todayCount >= params.dailyCap {
                        setStatus(acc, "已达日限 \(params.dailyCap)")
                        emitLog("info", "「\(acc.name)」已达到今日上限（\(params.dailyCap) 条），停止该号", isRun: false, accId: acc.id)
                        accStopped = true
                        break
                    }

                    let t0 = Date()
                    let text = nextComment(
                        copyPool: copyPool,
                        emojis: emojis,
                        addEmoji: params.addEmoji,
                        atYuanbao: params.atYuanbao
                    )

                    var res = postSync(acc: acc, text: text, params: params)
                    if !res.ok && params.retryOnce && res.reason != "login" && res.reason != "verify" && res.reason != "frequent" && !shouldStop() {
                        sleepPausable(2.5, account: acc)
                        if !shouldStop() {
                            res = postSync(acc: acc, text: text, params: params)
                        }
                    }

                    if res.ok {
                        consecFail = 0
                        acc.sentCount += 1
                        acc.todayCount += 1
                        lock.lock(); totalSent += 1; lock.unlock()
                        setStatus(acc, "运行中（已发 \(acc.sentCount)）")
                        let preview = text.count > 36 ? String(text.prefix(36)) + "…" : text
                        emitLog("ok", "✓ [\(acc.name)] \(preview)", isRun: true, accId: acc.id)
                    } else {
                        acc.failCount += 1
                        consecFail += 1
                        lock.lock(); totalFail += 1; lock.unlock()
                        let reasonText = Self.friendlyReason(res.reason, detail: res.detail)
                        emitLog("warn", "× [\(acc.name)] 未发出（\(reasonText)）", isRun: true, accId: acc.id)

                        if res.reason == "login" {
                            setStatus(acc, "登录失效")
                            emitLog("warn", "「\(acc.name)」登录已失效，已停止该号，请在右侧重新登录", isRun: false, accId: acc.id)
                            accStopped = true
                        } else if res.reason == "verify" {
                            setStatus(acc, "需安全验证")
                            emitLog("warn", "「\(acc.name)」触发安全验证，请点击左侧该账号卡片到右侧完成滑块验证", isRun: false, accId: acc.id)
                            accStopped = true
                        } else if res.reason == "toofast" {
                            setStatus(acc, "短暂减速")
                            sleepPausable(Double.random(in: 20...28), account: acc)
                        } else if res.reason == "frequent" || consecFail >= 3 {
                            let restMin = max(1, params.frequentRestMin)
                            setStatus(acc, "冷却 \(restMin) 分")
                            emitLog("warn", "「\(acc.name)」疑似限频，冷却休息 \(restMin) 分钟后继续", isRun: false, accId: acc.id)
                            sleepPausable(Double(restMin) * 60.0, account: acc)
                            consecFail = 0
                        }
                    }
                    notifyProgress()

                    let spent = Date().timeIntervalSince(t0)
                    if !accStopped && !shouldStop() && k < perRound && spent < minGap {
                        let wait = (minGap - spent) * Double.random(in: 0.9...1.18)
                        sleepPausable(max(1.2, wait), account: acc)
                    }
                }
                if !accStopped && !shouldStop() && r < roundsPerBatch && params.roundIntervalSeconds > 0 {
                    setStatus(acc, "轮间休息")
                    sleepPausable(params.roundIntervalSeconds, account: acc)
                }
            }
            if !accStopped && !shouldStop() && b < totalBatches {
                if params.refreshEachBatch {
                    DispatchQueue.main.async { acc.reload() }
                }
                let breakSec = max(0.05, params.batchBreakHours) * 3600.0
                setStatus(acc, "批间休息")
                emitLog("info", "「\(acc.name)」第 \(b) 批完成，批间休息中…", isRun: false, accId: acc.id)
                sleepPausable(breakSec, account: acc)
            }
        }

        if !accStopped {
            setStatus(acc, shouldStop() ? "已停止" : "已完成")
        }
        notifyProgress()
    }

    private func postSync(acc: AccountSession, text: String, params: EngineParams) -> PostResult {
        let sem = DispatchSemaphore(value: 0)
        var result = PostResult(ok: false, reason: "timeout", detail: "超时")
        acc.postComment(text: text, typeMin: params.typeMin, typeMax: params.typeMax, atYuanbao: params.atYuanbao) { r in
            result = r
            sem.signal()
        }
        _ = sem.wait(timeout: .now() + 40)
        return result
    }

    private func setStatus(_ acc: AccountSession, _ text: String) {
        DispatchQueue.main.async {
            acc.statusText = text
            acc.onStateChanged?()
        }
    }

    private func emitLog(_ level: String, _ msg: String, isRun: Bool, accId: String) {
        DispatchQueue.main.async {
            self.onLog?(level, msg, isRun, accId)
        }
    }

    private func notifyProgress() {
        DispatchQueue.main.async {
            self.onProgress?()
        }
    }

    private static func friendlyReason(_ reason: String, detail: String) -> String {
        let map: [String: String] = [
            "no_composer": "评论输入框未出现",
            "no_btn": "未找到发表按钮",
            "type_failed": "文案写入失败",
            "failed": "发送后输入框未清空",
            "login": "需要重新登录",
            "frequent": "接口提示频繁",
            "toofast": "发送过快",
            "verify": "需要安全验证",
            "timeout": "页面响应超时",
            "no_js": "脚本未注入",
            "not_found": "发送后未在评论区看到",
            "net_fail": "网络异常"
        ]
        let base = map[reason] ?? reason
        return detail.isEmpty ? base : "\(base): \(detail)"
    }
}
