import Cocoa
import WebKit

struct PostResult {
    let ok: Bool
    let reason: String
    let detail: String
}

final class AccountSession: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    let id: String
    var storeUuid: UUID
    var name: String
    var selected: Bool = true
    var group: String = ""
    var avatarUrl: String = ""
    var customName: Bool = false

    var opened: Bool = false
    var loggedIn: Bool = false
    var loginExpire: Int64 = 0
    var pausedByUser: Bool = false
    var statusText: String = "未打开"
    var sentCount: Int = 0
    var failCount: Int = 0
    var todayCount: Int = 0

    var avatarImage: NSImage?
    private var fetchedAvatarUrl: String = ""

    private(set) var webView: WKWebView?
    private var websiteDataStore: WKWebsiteDataStore?
    private var pendingPosts: [String: (PostResult) -> Void] = [:]
    private var cookieCheckTimer: Timer?
    private var pumpTimer: Timer?
    private var lastProfileCheck: Date = .distantPast
    private var lastRefreshAttempt: Date = .distantPast
    private var refreshingLogin: Bool = false
    private var lastCheckedKey: String = ""
    private var serverInvalidKey: String = ""

    var onStateChanged: (() -> Void)?
    var onLog: ((String, String) -> Void)?

    init(dto: AccountDto) {
        self.id = dto.id
        self.storeUuid = UUID(uuidString: dto.storeUuid ?? "") ?? UUID()
        self.name = dto.name
        self.selected = dto.selected
        self.group = dto.group
        self.avatarUrl = dto.avatarUrl
        self.customName = dto.customName
        super.init()
    }

    func toDto() -> AccountDto {
        return AccountDto(
            id: id,
            name: name,
            selected: selected,
            group: group,
            avatarUrl: avatarUrl,
            customName: customName,
            storeUuid: storeUuid.uuidString
        )
    }

    func ensureWebView(initialUrl: String) -> WKWebView {
        if let existing = webView {
            return existing
        }

        let config = WKWebViewConfiguration()
        let store: WKWebsiteDataStore
        if #available(macOS 14.0, *) {
            store = WKWebsiteDataStore(forIdentifier: storeUuid)
        } else {
            store = WKWebsiteDataStore.nonPersistent()
        }
        websiteDataStore = store
        config.websiteDataStore = store
        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        let ucc = WKUserContentController()
        let bridgeScript = WKUserScript(
            source: "window.__qyHost = { post: function(s) { try { window.webkit.messageHandlers.qyHost.postMessage(s); } catch(e) {} } };",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        ucc.addUserScript(bridgeScript)
        if !AppConstants.automationJs.isEmpty {
            let autoScript = WKUserScript(
                source: AppConstants.automationJs,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
            ucc.addUserScript(autoScript)
        }
        ucc.add(self, name: "qyHost")
        config.userContentController = ucc

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.customUserAgent = AppConstants.desktopUA
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.translatesAutoresizingMaskIntoConstraints = false
        self.webView = wv
        self.opened = true
        self.statusText = "正在加载…"

        let loadTarget = { [weak self, weak wv] in
            guard let self = self, let wv = wv else { return }
            if let url = URL(string: initialUrl) {
                wv.load(URLRequest(url: url))
            }
            self.startTimers()
            self.onStateChanged?()
        }

        // macOS 12-13 fallback: restore persisted cookies before loading
        if #available(macOS 14.0, *) {
            loadTarget()
        } else {
            let saved = AppStorage.shared.loadCookies(for: id)
            if saved.isEmpty {
                loadTarget()
            } else {
                let grp = DispatchGroup()
                for ck in saved {
                    grp.enter()
                    store.httpCookieStore.setCookie(ck) {
                        grp.leave()
                    }
                }
                grp.notify(queue: .main) {
                    loadTarget()
                }
            }
        }
        return wv
    }

    func navigate(to urlString: String) {
        guard let url = URL(string: urlString) else { return }
        if let wv = webView {
            wv.load(URLRequest(url: url))
        } else {
            _ = ensureWebView(initialUrl: urlString)
        }
    }

    func reload() {
        webView?.reload()
    }

    func closeView() {
        stopTimers()
        if let store = websiteDataStore {
            store.httpCookieStore.getAllCookies { [id] cookies in
                AppStorage.shared.saveCookies(cookies, for: id)
            }
        }
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "qyHost")
        webView?.removeFromSuperview()
        webView = nil
        opened = false
        statusText = "已关闭"
        failAllPending(reason: "closed", detail: "账号页面已关闭")
        onStateChanged?()
    }

    private func startTimers() {
        stopTimers()
        cookieCheckTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.checkCookiesAndProfile()
        }
        pumpTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.webView?.evaluateJavaScript("if(window.__qyPump)window.__qyPump(); true;", completionHandler: nil)
        }
    }

    private func stopTimers() {
        cookieCheckTimer?.invalidate()
        cookieCheckTimer = nil
        pumpTimer?.invalidate()
        pumpTimer = nil
    }

    func checkCookiesAndProfile() {
        guard let store = websiteDataStore else { return }
        store.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            let nowDate = Date()
            let qqCookies = cookies.filter { c in
                guard c.domain.contains("qq.com") else { return false }
                if let exp = c.expiresDate, exp <= nowDate { return false }
                return true
            }
            var foundKey = false
            var currentKey = ""
            var keyExpUnix: Int64 = 0
            for c in qqCookies {
                if AppConstants.loginCookieNames.contains(c.name) && !c.value.isEmpty {
                    foundKey = true
                    if currentKey.isEmpty || c.name == "qm_keyst" {
                        currentKey = c.value
                    }
                    if let exp = c.expiresDate {
                        let u = Int64(exp.timeIntervalSince1970)
                        if keyExpUnix == 0 || u < keyExpUnix { keyExpUnix = u }
                    }
                }
            }
            if foundKey {
                AppStorage.shared.saveCookies(qqCookies, for: self.id)
            }
            let cookieMap = Dictionary(qqCookies.map { ($0.name, $0.value) }, uniquingKeysWith: { _, b in b })
            let cookieHeader = qqCookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            DispatchQueue.main.async {
                if keyExpUnix > 0 {
                    self.loginExpire = keyExpUnix
                }
                let keyChanged = (!currentKey.isEmpty && currentKey != self.lastCheckedKey)
                if keyChanged {
                    self.lastCheckedKey = currentKey
                    if currentKey != self.serverInvalidKey {
                        self.serverInvalidKey = ""
                    }
                }
                let effectiveLoggedIn = foundKey && (currentKey.isEmpty || currentKey != self.serverInvalidKey)
                let changed = (self.loggedIn != effectiveLoggedIn)
                self.loggedIn = effectiveLoggedIn
                if effectiveLoggedIn {
                    if self.statusText == "未登录" || self.statusText == "正在加载…" || self.statusText == "未打开" || self.statusText == "登录已失效" {
                        self.statusText = "已登录"
                    }
                    let needsNick = (!self.customName && Self.isPlaceholderName(self.name))
                    let interval: TimeInterval = needsNick ? 5.0 : 45.0
                    if changed || keyChanged || Date().timeIntervalSince(self.lastProfileCheck) > interval {
                        self.lastProfileCheck = Date()
                        self.fetchProfile(cookieMap: cookieMap, cookieHeader: cookieHeader, currentKey: currentKey)
                    }
                    let nowUnix = Int64(Date().timeIntervalSince1970)
                    if self.loginExpire > 0 && self.loginExpire - nowUnix < 129600 && Date().timeIntervalSince(self.lastRefreshAttempt) > 600 {
                        self.tryAutoRefreshLogin()
                    }
                } else {
                    if !foundKey {
                        self.loginExpire = 0
                        if self.statusText == "正在加载…" || self.statusText == "已登录" {
                            self.statusText = "未登录"
                        }
                    } else {
                        self.statusText = "登录已失效"
                    }
                }
                if changed {
                    self.onStateChanged?()
                }
            }
        }
    }

    private static func isPlaceholderName(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return true }
        return t.hasPrefix("账号")
    }

    private static func cleanNick(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || t.count > 40 { return "" }
        let bad = ["登录", "登陆", "马上登录", "立即登录", "QQ音乐", "开通", "绿钻", "个人主页", "退出", "切换账号"]
        for b in bad {
            if t == b || t.hasPrefix(b) { return "" }
        }
        return t
    }

    private static func calcGtk(_ key: String) -> Int64 {
        var hash: Int32 = 5381
        for u in key.utf16 {
            hash = hash &+ (hash &<< 5) &+ Int32(u)
        }
        return Int64(hash & 0x7fffffff)
    }

    private func fetchProfile(cookieMap: [String: String], cookieHeader: String, currentKey: String) {
        let js = """
        (function(){
          try {
            function bad(s){
              s = String(s || '').trim();
              if (!s || s.length > 40) return true;
              return /^(登录|登陆|马上登录|立即登录|开通|QQ音乐|绿钻|退出)/.test(s);
            }
            var nick = '', avatar = '', domState = 'unknown';
            var box = document.querySelector('.mod_top_login');
            if (box) {
              var lk = box.querySelector('.top_login__link');
              var bt = (box.innerText || '').replace(/\\s+/g, '');
              if ((lk && /^(登录|登陆|立即登录)$/.test((lk.innerText || '').trim())) || /^(登录|登陆)$/.test(bt)) {
                domState = 'no';
              } else if (bt.length > 0) {
                domState = 'yes';
              }
              var imgs = box.querySelectorAll('img');
              for (var i = 0; i < imgs.length; i++) {
                var src = imgs[i].getAttribute('src') || imgs[i].src || '';
                if (!avatar && src && !/default|placeholder|login/i.test(src)) avatar = src;
                var alt = (imgs[i].getAttribute('alt') || imgs[i].getAttribute('title') || '').trim();
                if (!nick && !bad(alt)) nick = alt;
              }
              if (!nick) {
                var cand = box.querySelector('.popup_user__name,.top_login__name,.user_name,[class*="nick"],[class*="name"]');
                if (cand) { var ct = (cand.innerText || '').trim(); if (!bad(ct)) nick = ct; }
              }
              if (!nick && lk) {
                var lt = (lk.getAttribute('title') || lk.innerText || '').trim();
                if (!bad(lt)) nick = lt;
              }
            }
            if (!nick) {
              var p = document.querySelector('.popup_user__name,.profile__tit_txt,.user_info__name');
              if (p) { var pt = (p.innerText || '').trim(); if (!bad(pt)) nick = pt; }
            }
            if (!avatar) {
              var pa = document.querySelector('.popup_user__cover img,.top_login__cover img,.profile__cover img');
              if (pa) avatar = pa.getAttribute('src') || pa.src || '';
            }
            try {
              if (window.__INITIAL_DATA__) {
                var u = window.__INITIAL_DATA__.userInfo || window.__INITIAL_DATA__.user;
                if (u) {
                  if (!nick && u.nick && !bad(u.nick)) nick = String(u.nick);
                  if (!avatar && (u.headpic || u.logo || u.avatar)) avatar = String(u.headpic || u.logo || u.avatar);
                }
              }
            } catch(e) {}
            return JSON.stringify({ nick: nick, avatar: avatar, domState: domState });
          } catch(e) { return '{}'; }
        })();
        """
        webView?.evaluateJavaScript(js) { [weak self] val, _ in
            guard let self = self else { return }
            var nick = ""
            var avatar = ""
            var domState = "unknown"
            if let s = val as? String,
               let data = s.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                nick = Self.cleanNick(obj["nick"] as? String ?? "")
                avatar = (obj["avatar"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                domState = (obj["domState"] as? String) ?? "unknown"
            }
            if nick.isEmpty, let wxn = cookieMap["wxnick"], !wxn.isEmpty {
                nick = Self.cleanNick(wxn.removingPercentEncoding ?? wxn)
            }
            if !nick.isEmpty || !avatar.isEmpty {
                self.applyProfile(nick: nick, avatar: avatar)
            }
            if domState == "no" || nick.isEmpty || avatar.isEmpty {
                self.fetchProfileFromApi(cookieMap: cookieMap, cookieHeader: cookieHeader, currentKey: currentKey, domLoggedOut: domState == "no")
            }
        }
    }

    private func fetchProfileFromApi(cookieMap: [String: String], cookieHeader: String, currentKey: String, domLoggedOut: Bool) {
        let key = (cookieMap["qm_keyst"]?.isEmpty == false) ? cookieMap["qm_keyst"]! : (cookieMap["qqmusic_key"] ?? "")
        guard !key.isEmpty else { return }
        let gtk = Self.calcGtk(key)
        let urlStr = "https://c.y.qq.com/rsc/fcgi-bin/fcg_get_profile_homepage.fcg?cid=205360838&ct=20&userid=0&reqfrom=1&reqtype=0&format=json&inCharset=utf8&outCharset=utf-8&g_tk=\(gtk)"
        guard let url = URL(string: urlStr) else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue(AppConstants.desktopUA, forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            guard let self = self, let data = data,
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            let code = (root["code"] as? Int) ?? -1
            if code != 0 {
                DispatchQueue.main.async {
                    if Date().timeIntervalSince(self.lastRefreshAttempt) > 600 {
                        self.tryAutoRefreshLogin()
                    } else if domLoggedOut {
                        self.serverInvalidKey = currentKey
                        self.loggedIn = false
                        self.statusText = "登录已失效"
                        self.onStateChanged?()
                    }
                }
                return
            }
            guard let d = root["data"] as? [String: Any] else { return }
            var foundNick = ""
            var foundAvatar = ""
            if let cr = d["creator"] as? [String: Any] {
                foundNick = Self.cleanNick(cr["nick"] as? String ?? "")
                foundAvatar = (cr["headpic"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if foundNick.isEmpty { foundNick = Self.cleanNick(d["nick"] as? String ?? "") }
            if foundNick.isEmpty { foundNick = Self.cleanNick(d["nickname"] as? String ?? "") }
            if foundAvatar.isEmpty { foundAvatar = (d["headpic"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
            DispatchQueue.main.async {
                if !foundNick.isEmpty || !foundAvatar.isEmpty {
                    self.serverInvalidKey = ""
                    self.applyProfile(nick: foundNick, avatar: foundAvatar)
                } else if domLoggedOut {
                    self.serverInvalidKey = currentKey
                    self.loggedIn = false
                    self.statusText = "登录已失效"
                    self.onStateChanged?()
                }
            }
        }.resume()
    }

    func tryAutoRefreshLogin() {
        guard !refreshingLogin, let wv = webView else { return }
        refreshingLogin = true
        lastRefreshAttempt = Date()
        ensureAutomationInjected { [weak self] ready in
            guard let self = self else { return }
            guard ready else {
                self.refreshingLogin = false
                return
            }
            let kickJs = "(function(){ if(window.__qys && window.__qys.refreshKick){ window.__qys.refreshKick(); return true; } return false; })();"
            wv.evaluateJavaScript(kickJs) { [weak self] val, _ in
                guard let self = self else { return }
                guard (val as? Bool) == true else {
                    self.refreshingLogin = false
                    return
                }
                self.pollRefreshResult(remaining: 25)
            }
        }
    }

    private func pollRefreshResult(remaining: Int) {
        guard remaining > 0, let wv = webView else {
            refreshingLogin = false
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self = self else { return }
            wv.evaluateJavaScript("typeof window.__qysRefresh === 'string' ? window.__qysRefresh : ''") { [weak self] val, _ in
                guard let self = self else { return }
                let raw = (val as? String) ?? ""
                if raw.isEmpty {
                    self.pollRefreshResult(remaining: remaining - 1)
                    return
                }
                self.refreshingLogin = false
                if let data = raw.data(using: .utf8),
                   let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                   (obj["ok"] as? Bool) == true {
                    let expIn = (obj["expiresIn"] as? NSNumber)?.int64Value ?? 259200
                    self.loginExpire = Int64(Date().timeIntervalSince1970) + max(86400, expIn)
                    self.serverInvalidKey = ""
                    self.onLog?("dim", "\(self.name) 登录已自动续期")
                    self.checkCookiesAndProfile()
                } else {
                    let obj = (try? JSONSerialization.jsonObject(with: Data(raw.utf8))) as? [String: Any]
                    let detail = (obj?["detail"] as? String) ?? "登录已失效，请重新扫码登录"
                    self.onLog?("warn", "\(self.name) 自动续期未通过：\(detail)")
                    self.serverInvalidKey = self.lastCheckedKey
                    self.loggedIn = false
                    self.statusText = "登录已失效"
                    self.onStateChanged?()
                }
            }
        }
    }

    private func applyProfile(nick: String, avatar: String) {
        var updated = false
        if !nick.isEmpty && (!customName || Self.isPlaceholderName(name)) && name != nick {
            name = nick
            updated = true
        }
        var normAv = avatar
        if normAv.hasPrefix("//") { normAv = "https:" + normAv }
        if normAv.hasPrefix("http://") { normAv = "https://" + normAv.dropFirst(7) }
        if !normAv.isEmpty && normAv != avatarUrl {
            avatarUrl = normAv
            updated = true
        }
        if !avatarUrl.isEmpty && avatarUrl != fetchedAvatarUrl {
            fetchedAvatarUrl = avatarUrl
            loadAvatarImage(from: avatarUrl)
        }
        if updated {
            onStateChanged?()
        }
    }

    func loadAvatarIfNeeded() {
        guard !avatarUrl.isEmpty, avatarImage == nil, avatarUrl != fetchedAvatarUrl else { return }
        fetchedAvatarUrl = avatarUrl
        loadAvatarImage(from: avatarUrl)
    }

    private func loadAvatarImage(from urlStr: String) {
        guard let url = URL(string: urlStr) else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self = self, let data = data, let img = NSImage(data: data) else { return }
            DispatchQueue.main.async {
                self.avatarImage = img
                self.onStateChanged?()
            }
        }.resume()
    }

    func ensureAutomationInjected(completion: @escaping (Bool) -> Void) {
        guard let wv = webView else {
            completion(false)
            return
        }
        wv.evaluateJavaScript("!!(window.__qys && window.__qys.version === '2.6')") { [weak self] val, _ in
            if let ok = val as? Bool, ok {
                completion(true)
                return
            }
            guard self != nil, !AppConstants.automationJs.isEmpty else {
                completion(false)
                return
            }
            let bridge = "window.__qyHost = { post: function(s) { try { window.webkit.messageHandlers.qyHost.postMessage(s); } catch(e) {} } };\n"
            wv.evaluateJavaScript(bridge + AppConstants.automationJs + "\ntrue;") { _, err in
                completion(err == nil)
            }
        }
    }

    func postComment(text: String, typeMin: Int, typeMax: Int, atYuanbao: Bool, completion: @escaping (PostResult) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let wv = self.webView else {
                completion(PostResult(ok: false, reason: "no_view", detail: "账号浏览器未打开"))
                return
            }
            self.ensureAutomationInjected { [weak self] ready in
                guard let self = self else { return }
                if !ready {
                    completion(PostResult(ok: false, reason: "no_js", detail: "页面脚本注入失败"))
                    return
                }
                let reqId = UUID().uuidString
                self.pendingPosts[reqId] = completion

                // Safety timeout (35s)
                DispatchQueue.main.asyncAfter(deadline: .now() + 35) { [weak self] in
                    guard let self = self else { return }
                    if let cb = self.pendingPosts.removeValue(forKey: reqId) {
                        cb(PostResult(ok: false, reason: "timeout", detail: "页面发表响应超时"))
                    }
                }

                let textJson = Self.jsonLiteral(text)
                let reqIdJson = Self.jsonLiteral(reqId)
                let optsJson = "{\"typeMin\":\(max(5, typeMin)),\"typeMax\":\(max(10, typeMax)),\"atYuanbao\":\(atYuanbao ? "true" : "false")}"
                // Must return a primitive (true) instead of Promise, otherwise WKWebView throws WKErrorJavaScriptResultTypeIsUnsupported
                let js = "(function(){ if(window.__qys && window.__qys.post){ window.__qys.post(\(textJson), \(optsJson), \(reqIdJson)); return true; } return false; })();"
                wv.evaluateJavaScript(js) { [weak self] val, err in
                    if let err = err, let cb = self?.pendingPosts.removeValue(forKey: reqId) {
                        cb(PostResult(ok: false, reason: "exception", detail: err.localizedDescription))
                    } else if let started = val as? Bool, !started, let cb = self?.pendingPosts.removeValue(forKey: reqId) {
                        cb(PostResult(ok: false, reason: "no_js", detail: "页面自动化未就绪"))
                    }
                }
            }
        }
    }

    private func failAllPending(reason: String, detail: String) {
        let all = pendingPosts
        pendingPosts.removeAll()
        for (_, cb) in all {
            cb(PostResult(ok: false, reason: reason, detail: detail))
        }
    }

    private static func jsonLiteral(_ s: String) -> String {
        if let data = try? JSONSerialization.data(withJSONObject: [s]),
           let arr = String(data: data, encoding: .utf8),
           arr.count >= 2 {
            return String(arr.dropFirst().dropLast())
        }
        return "\"\""
    }

    // MARK: - WKScriptMessageHandler
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "qyHost",
              let raw = message.body as? String,
              let data = raw.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let reqId = obj["qys"] as? String else { return }
        guard let cb = pendingPosts.removeValue(forKey: reqId) else { return }
        let res = obj["result"] as? [String: Any] ?? [:]
        let ok = (res["ok"] as? Bool) ?? false
        let reason = (res["reason"] as? String) ?? (ok ? "ok" : "failed")
        let detail = (res["detail"] as? String) ?? (res["msg"] as? String) ?? ""
        cb(PostResult(ok: ok, reason: reason, detail: detail))
    }

    // MARK: - WKNavigationDelegate
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ensureAutomationInjected { _ in }
        checkCookiesAndProfile()
    }

    // MARK: - WKUIDelegate (keep QQ/WeChat login popups working inside same view)
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}
