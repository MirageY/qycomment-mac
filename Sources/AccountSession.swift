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
    var pausedByUser: Bool = false
    var statusText: String = "未打开"
    var sentCount: Int = 0
    var failCount: Int = 0
    var todayCount: Int = 0

    private(set) var webView: WKWebView?
    private var websiteDataStore: WKWebsiteDataStore?
    private var pendingPosts: [String: (PostResult) -> Void] = [:]
    private var cookieCheckTimer: Timer?
    private var pumpTimer: Timer?
    private var lastProfileCheck: Date = .distantPast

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
            self?.webView?.evaluateJavaScript("if(window.__qyPump)window.__qyPump();", completionHandler: nil)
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
            let qqCookies = cookies.filter { $0.domain.contains("qq.com") }
            var foundKey = false
            for c in qqCookies {
                if AppConstants.loginCookieNames.contains(c.name) && !c.value.isEmpty {
                    foundKey = true
                    break
                }
            }
            if foundKey {
                AppStorage.shared.saveCookies(qqCookies, for: self.id)
            }
            DispatchQueue.main.async {
                let changed = (self.loggedIn != foundKey)
                self.loggedIn = foundKey
                if foundKey {
                    if self.statusText == "未登录" || self.statusText == "正在加载…" || self.statusText == "未打开" {
                        self.statusText = "已登录"
                    }
                    if !self.customName && Date().timeIntervalSince(self.lastProfileCheck) > 20 {
                        self.lastProfileCheck = Date()
                        self.fetchNicknameFromPage()
                    }
                } else {
                    if self.statusText == "正在加载…" || self.statusText == "已登录" {
                        self.statusText = "未登录"
                    }
                }
                if changed {
                    self.onStateChanged?()
                }
            }
        }
    }

    private func fetchNicknameFromPage() {
        let js = """
        (function(){
          try {
            var img = document.querySelector('.top_login__cover, .top_login__link img, .mod_header img[src*="qlogo"], img[src*="thirdqq"], img[src*="wx.qlogo"]');
            var nick = '';
            var el = document.querySelector('.top_login__link, .popup_user__name, .user_name');
            if (el) nick = (el.getAttribute('title') || el.innerText || '').trim();
            if (nick === '登录' || nick === '马上登录') nick = '';
            return JSON.stringify({ nick: nick, avatar: img ? (img.src || '') : '' });
          } catch(e) { return '{}'; }
        })()
        """
        webView?.evaluateJavaScript(js) { [weak self] val, _ in
            guard let self = self, let s = val as? String,
                  let data = s.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            let nick = (obj["nick"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let av = (obj["avatar"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            var updated = false
            if !self.customName && !nick.isEmpty && nick != self.name {
                self.name = nick
                updated = true
            }
            if !av.isEmpty && av != self.avatarUrl {
                self.avatarUrl = av
                updated = true
            }
            if updated {
                DispatchQueue.main.async { self.onStateChanged?() }
            }
        }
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
            guard let self = self, !AppConstants.automationJs.isEmpty else {
                completion(false)
                return
            }
            let bridge = "window.__qyHost = { post: function(s) { try { window.webkit.messageHandlers.qyHost.postMessage(s); } catch(e) {} } };\n"
            wv.evaluateJavaScript(bridge + AppConstants.automationJs) { _, err in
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
                let js = "window.__qys && window.__qys.post(\(textJson), \(optsJson), \(reqIdJson));"
                wv.evaluateJavaScript(js) { [weak self] _, err in
                    if let err = err, let cb = self?.pendingPosts.removeValue(forKey: reqId) {
                        cb(PostResult(ok: false, reason: "exception", detail: err.localizedDescription))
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
