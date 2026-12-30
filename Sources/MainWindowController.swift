import Cocoa
import UniformTypeIdentifiers
import WebKit

final class MainWindowController: NSWindowController, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSplitViewDelegate {
    private var config: AppConfig
    private var sessions: [AccountSession] = []
    private var activeSession: AccountSession?
    private var copyLines: [String] = []
    private var history: [TaskRecord] = []
    private var logEntries: [LogEntry] = []
    private var searchResults: [SearchItem] = []

    private let engine = CommentEngine()
    private var aboutWC: AboutWindowController?
    private var guideWC: GuideWindowController?

    private var activeTab = 0
    private var logShowRun = true
    private var logAccFilterId = ""
    private var suppressParamEvents = false
    private var advOpen = false
    private var uiTimer: Timer?

    // Header
    private var headStatsLbl: NSTextField!

    // Left workspace
    private var splitView: NSSplitView!
    private var leftPane: RoundedBoxView!
    private var startBtn: PillButton!
    private var pauseBtn: PillButton!
    private var stopBtn: PillButton!
    private var statusLbl: NSTextField!
    private var statsLbl: NSTextField!
    private var tabButtons: [PillButton] = []
    private var pageTitleLbl: NSTextField!
    private var pageHintLbl: NSTextField!
    private var contentHost: NSView!

    // Tab panes
    private var paneAccounts: NSView!
    private var paneParams: NSView!
    private var paneCopy: NSView!
    private var paneLog: NSView!
    private var paneHistory: NSView!
    private var paneRank: NSView!

    // Rank tab
    private var rankGlobalLbl: NSTextField!
    private var rankMeLbl: NSTextField!
    private var rankStatusLbl: NSTextField!
    private var rankSubBtns: [PillButton] = []
    private var rankSongBar: NSView!
    private var rankSongPopup: NSPopUpButton!
    private var rankStack: NSStackView!
    private var rankTab: String = "day"
    private var rankSong: String = "Dumb"
    private var rankRunToken: Int = 0
    private var rankReportedSent: Int = 0
    private var rankEventSeq: Int = 0

    // Accounts tab
    private var selAllBtn: PillButton!
    private var grpPopup: NSPopUpButton!
    private var accountsScroll: NSScrollView!
    private var accountsStack: NSStackView!

    // Params tab
    private var presetPopup: NSPopUpButton!
    private var modePopup: NSPopUpButton!
    private var numFields: [String: NSTextField] = [:]
    private var waveRowView: NSView!
    private var planSummaryLbl: NSTextField!
    private var advToggleBtn: PillButton!
    private var advBox: NSView!
    private var retryChk: NSButton!
    private var refreshChk: NSButton!

    // Copy tab
    private var copyCountLbl: NSTextField!
    private var copyTextView: NSTextView!
    private var emojiChk: NSButton!
    private var emojiField: NSTextField!
    private var atYbChk: NSButton!

    // Log tab
    private var logRunTabBtn: PillButton!
    private var logSysTabBtn: PillButton!
    private var logAccPopup: NSPopUpButton!
    private var logTextView: NSTextView!

    // History tab
    private var histCountLbl: NSTextField!
    private var histScroll: NSScrollView!
    private var histStack: NSStackView!

    // Right browser stage
    private var targetLbl: NSTextField!
    private var searchField: NSTextField!
    private var searchBtn: PillButton!
    private var singerBtn: PillButton!
    private var lockCurBtn: PillButton!
    private var searchDropBox: RoundedBoxView!
    private var searchTable: NSTableView!
    private var browserHost: NSView!
    private var emptyView: NSView!

    init() {
        self.config = AppStorage.shared.loadConfig()
        self.copyLines = AppStorage.shared.loadCopy()
        self.history = AppStorage.shared.loadHistory()

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1240, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.minSize = NSSize(width: 980, height: 600)
        win.title = "\(AppConstants.appName) \(AppConstants.appVersion)"
        win.backgroundColor = Theme.bg
        win.center()
        super.init(window: win)
        win.delegate = self

        buildUI(in: win)
        bindEngine()
        loadInitialData()
        selectTab(0)
        ensureDefaultSongResolved()
        RankClient.shared.backfillHistory(history) { [weak self] added in
            if added > 0 {
                self?.addLog(level: "info", message: "已自动补录历史评论 \(added) 条到应援榜", isRun: false, accId: "")
            }
        }

        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.refreshLiveStats()
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Build UI
    private func buildUI(in win: NSWindow) {
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Theme.bg.cgColor
        win.contentView = root

        // 1. Top Deep-Blue Gradient Header
        let header = GradientHeaderView()
        header.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(header)

        let logoView = NSImageView()
        logoView.image = Theme.loadLogo()
        logoView.imageScaling = .scaleProportionallyUpOrDown
        logoView.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(logoView)

        let titleLbl = Theme.makeLabel(AppConstants.appName, font: Theme.h1, color: .white)
        header.addSubview(titleLbl)

        let verPill = RoundedBoxView(
            fill: NSColor(srgbRed: 40/255, green: 94/255, blue: 174/255, alpha: 1),
            border: NSColor(srgbRed: 96/255, green: 150/255, blue: 226/255, alpha: 1),
            radius: 10
        )
        let verLbl = Theme.makeLabel(AppConstants.appVersion, font: Theme.tiny, color: NSColor(srgbRed: 230/255, green: 242/255, blue: 255/255, alpha: 1), align: .center)
        verPill.addSubview(verLbl)
        header.addSubview(verPill)

        let subLbl = Theme.makeLabel("深海工作台 · 仅支持周深曲目", font: Theme.small, color: NSColor(srgbRed: 188/255, green: 214/255, blue: 248/255, alpha: 1))
        header.addSubview(subLbl)

        headStatsLbl = Theme.makeLabel("账号 0 ｜ 已打开 0 ｜ 已登录 0", font: Theme.small, color: NSColor(srgbRed: 208/255, green: 226/255, blue: 252/255, alpha: 1), align: .right)
        header.addSubview(headStatsLbl)

        let guideBtn = Theme.makePillButton("使用指南", bg: Theme.headerBtn, fg: .white, font: Theme.smallBold, radius: 8, target: self, action: #selector(onOpenGuide))
        let settingsBtn = Theme.makePillButton("⚙ 设置", bg: Theme.headerBtn, fg: .white, font: Theme.smallBold, radius: 8, target: self, action: #selector(onOpenAbout))
        header.addSubview(guideBtn)
        header.addSubview(settingsBtn)

        // 2. Main 2-Column SplitView
        splitView = NSSplitView()
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        splitView.delegate = self
        splitView.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(splitView)

        let leftWrap = NSView()
        leftWrap.wantsLayer = true
        leftWrap.layer?.backgroundColor = Theme.bg.cgColor
        leftPane = RoundedBoxView(fill: Theme.card, border: Theme.border, radius: 14)
        leftWrap.addSubview(leftPane)
        NSLayoutConstraint.activate([
            leftPane.leadingAnchor.constraint(equalTo: leftWrap.leadingAnchor, constant: 12),
            leftPane.trailingAnchor.constraint(equalTo: leftWrap.trailingAnchor, constant: -6),
            leftPane.topAnchor.constraint(equalTo: leftWrap.topAnchor, constant: 12),
            leftPane.bottomAnchor.constraint(equalTo: leftWrap.bottomAnchor, constant: -12)
        ])

        let rightWrap = NSView()
        rightWrap.wantsLayer = true
        rightWrap.layer?.backgroundColor = Theme.bg.cgColor

        splitView.addArrangedSubview(leftWrap)
        splitView.addArrangedSubview(rightWrap)
        splitView.setHoldingPriority(.defaultHigh, forSubviewAt: 0)
        splitView.setHoldingPriority(.defaultLow, forSubviewAt: 1)

        buildLeftWorkspace(in: leftPane)
        buildRightStage(in: rightWrap)

        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.heightAnchor.constraint(equalToConstant: 56),

            logoView.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 14),
            logoView.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            logoView.widthAnchor.constraint(equalToConstant: 34),
            logoView.heightAnchor.constraint(equalToConstant: 34),

            titleLbl.leadingAnchor.constraint(equalTo: logoView.trailingAnchor, constant: 10),
            titleLbl.centerYAnchor.constraint(equalTo: header.centerYAnchor),

            verPill.leadingAnchor.constraint(equalTo: titleLbl.trailingAnchor, constant: 8),
            verPill.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            verPill.widthAnchor.constraint(equalToConstant: 52),
            verPill.heightAnchor.constraint(equalToConstant: 21),
            verLbl.centerXAnchor.constraint(equalTo: verPill.centerXAnchor),
            verLbl.centerYAnchor.constraint(equalTo: verPill.centerYAnchor),

            subLbl.leadingAnchor.constraint(equalTo: verPill.trailingAnchor, constant: 12),
            subLbl.centerYAnchor.constraint(equalTo: header.centerYAnchor),

            settingsBtn.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
            settingsBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            settingsBtn.widthAnchor.constraint(equalToConstant: 74),
            settingsBtn.heightAnchor.constraint(equalToConstant: 28),

            guideBtn.trailingAnchor.constraint(equalTo: settingsBtn.leadingAnchor, constant: -8),
            guideBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            guideBtn.widthAnchor.constraint(equalToConstant: 76),
            guideBtn.heightAnchor.constraint(equalToConstant: 28),

            headStatsLbl.trailingAnchor.constraint(equalTo: guideBtn.leadingAnchor, constant: -14),
            headStatsLbl.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            headStatsLbl.leadingAnchor.constraint(greaterThanOrEqualTo: subLbl.trailingAnchor, constant: 8),

            splitView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            splitView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            splitView.topAnchor.constraint(equalTo: header.bottomAnchor),
            splitView.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let w = max(370, min(560, self.config.leftWidth))
            self.splitView.setPosition(CGFloat(w), ofDividerAt: 0)
        }
    }

    private func buildLeftWorkspace(in container: NSView) {
        // Execution Control Deck at TOP
        let execDeck = RoundedBoxView(fill: Theme.soft2, border: Theme.border, radius: 12)
        container.addSubview(execDeck)

        startBtn = Theme.makePillButton("▶ 开始增评", bg: Theme.accent, fg: .white, font: Theme.bold, radius: 8, target: self, action: #selector(onStartClicked))
        pauseBtn = Theme.makePillButton("暂停", bg: Theme.warnBg, fg: Theme.warn, font: Theme.smallBold, radius: 8, target: self, action: #selector(onPauseClicked))
        stopBtn = Theme.makePillButton("停止", bg: Theme.redBg, fg: Theme.red, font: Theme.smallBold, radius: 8, target: self, action: #selector(onStopClicked))
        pauseBtn.isEnabled = false
        stopBtn.isEnabled = false

        let btnStack = NSStackView(views: [startBtn, pauseBtn, stopBtn])
        btnStack.orientation = .horizontal
        btnStack.spacing = 8
        btnStack.distribution = .fill
        btnStack.translatesAutoresizingMaskIntoConstraints = false
        execDeck.addSubview(btnStack)

        statusLbl = Theme.makeLabel("空闲", font: Theme.smallBold, color: Theme.accentDark)
        statsLbl = Theme.makeLabel("就绪，勾选账号后点击「▶ 开始增评」", font: Theme.tiny, color: Theme.sub)
        execDeck.addSubview(statusLbl)
        execDeck.addSubview(statsLbl)

        // 5-Tab Segmented Navigation Strip
        let tabBar = RoundedBoxView(fill: Theme.tabIdle, border: Theme.border, radius: 10)
        container.addSubview(tabBar)

        let tabTitles = ["账号", "策略", "文案", "日志", "历史", "榜单"]
        let tabStack = NSStackView()
        tabStack.orientation = .horizontal
        tabStack.spacing = 3
        tabStack.distribution = .fillEqually
        tabStack.translatesAutoresizingMaskIntoConstraints = false
        tabBar.addSubview(tabStack)

        tabButtons = []
        for (idx, t) in tabTitles.enumerated() {
            let b = Theme.makePillButton(t, bg: Theme.tabIdle, fg: Theme.sub, font: Theme.small, radius: 7, target: self, action: #selector(onTabClicked(_:)))
            b.tag = idx
            tabButtons.append(b)
            tabStack.addArrangedSubview(b)
        }

        // Section Header
        pageTitleLbl = Theme.makeLabel("账号管理", font: Theme.h2, color: Theme.accentDark)
        pageHintLbl = Theme.makeLabel("独立环境 · 登录一次自动保存", font: Theme.tiny, color: Theme.sub)
        container.addSubview(pageTitleLbl)
        container.addSubview(pageHintLbl)

        // Content Host
        contentHost = NSView()
        contentHost.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(contentHost)

        paneAccounts = buildAccountsPane()
        paneParams = buildParamsPane()
        paneCopy = buildCopyPane()
        paneLog = buildLogPane()
        paneHistory = buildHistoryPane()
        paneRank = buildRankPane()

        for p in [paneAccounts!, paneParams!, paneCopy!, paneLog!, paneHistory!, paneRank!] {
            p.translatesAutoresizingMaskIntoConstraints = false
            contentHost.addSubview(p)
            NSLayoutConstraint.activate([
                p.leadingAnchor.constraint(equalTo: contentHost.leadingAnchor),
                p.trailingAnchor.constraint(equalTo: contentHost.trailingAnchor),
                p.topAnchor.constraint(equalTo: contentHost.topAnchor),
                p.bottomAnchor.constraint(equalTo: contentHost.bottomAnchor)
            ])
        }

        NSLayoutConstraint.activate([
            execDeck.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            execDeck.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            execDeck.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            execDeck.heightAnchor.constraint(equalToConstant: 92),

            btnStack.leadingAnchor.constraint(equalTo: execDeck.leadingAnchor, constant: 10),
            btnStack.trailingAnchor.constraint(equalTo: execDeck.trailingAnchor, constant: -10),
            btnStack.topAnchor.constraint(equalTo: execDeck.topAnchor, constant: 10),
            btnStack.heightAnchor.constraint(equalToConstant: 34),
            pauseBtn.widthAnchor.constraint(equalToConstant: 72),
            stopBtn.widthAnchor.constraint(equalToConstant: 72),

            statusLbl.leadingAnchor.constraint(equalTo: execDeck.leadingAnchor, constant: 12),
            statusLbl.trailingAnchor.constraint(equalTo: execDeck.trailingAnchor, constant: -12),
            statusLbl.topAnchor.constraint(equalTo: btnStack.bottomAnchor, constant: 8),

            statsLbl.leadingAnchor.constraint(equalTo: execDeck.leadingAnchor, constant: 12),
            statsLbl.trailingAnchor.constraint(equalTo: execDeck.trailingAnchor, constant: -12),
            statsLbl.topAnchor.constraint(equalTo: statusLbl.bottomAnchor, constant: 3),

            tabBar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            tabBar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            tabBar.topAnchor.constraint(equalTo: execDeck.bottomAnchor, constant: 10),
            tabBar.heightAnchor.constraint(equalToConstant: 34),

            tabStack.leadingAnchor.constraint(equalTo: tabBar.leadingAnchor, constant: 3),
            tabStack.trailingAnchor.constraint(equalTo: tabBar.trailingAnchor, constant: -3),
            tabStack.topAnchor.constraint(equalTo: tabBar.topAnchor, constant: 3),
            tabStack.bottomAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: -3),

            pageTitleLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            pageTitleLbl.topAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: 10),

            pageHintLbl.leadingAnchor.constraint(equalTo: pageTitleLbl.trailingAnchor, constant: 8),
            pageHintLbl.centerYAnchor.constraint(equalTo: pageTitleLbl.centerYAnchor),
            pageHintLbl.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -12),

            contentHost.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            contentHost.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            contentHost.topAnchor.constraint(equalTo: pageTitleLbl.bottomAnchor, constant: 8),
            contentHost.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12)
        ])
    }

    // MARK: - Tab 0: Accounts
    private func buildAccountsPane() -> NSView {
        let v = NSView()
        let addBtn = Theme.makePillButton("＋ 添加账号", bg: Theme.accent, fg: .white, font: Theme.smallBold, radius: 8, target: self, action: #selector(onAddAccount))
        let openAllBtn = Theme.makePillButton("打开全部账号", bg: Theme.soft, fg: Theme.accentDark, font: Theme.smallBold, radius: 8, target: self, action: #selector(onOpenAllAccounts))
        let topRow = NSStackView(views: [addBtn, openAllBtn])
        topRow.orientation = .horizontal
        topRow.spacing = 8
        topRow.distribution = .fillEqually
        topRow.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(topRow)

        selAllBtn = Theme.makePillButton("全选", bg: Theme.soft2, fg: Theme.accentDark, font: Theme.tiny, radius: 7, target: self, action: #selector(onSelectAllToggle))
        grpPopup = NSPopUpButton()
        grpPopup.font = Theme.tiny
        grpPopup.addItem(withTitle: "按分组勾选…")
        grpPopup.target = self
        grpPopup.action = #selector(onGroupFilterPicked)
        grpPopup.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(selAllBtn)
        v.addSubview(grpPopup)

        accountsScroll = NSScrollView()
        accountsScroll.hasVerticalScroller = true
        accountsScroll.drawsBackground = false
        accountsScroll.borderType = .noBorder
        accountsScroll.translatesAutoresizingMaskIntoConstraints = false

        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        accountsStack = NSStackView()
        accountsStack.orientation = .vertical
        accountsStack.alignment = .leading
        accountsStack.spacing = 8
        accountsStack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(accountsStack)
        accountsScroll.documentView = doc
        v.addSubview(accountsScroll)

        NSLayoutConstraint.activate([
            topRow.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            topRow.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            topRow.topAnchor.constraint(equalTo: v.topAnchor),
            topRow.heightAnchor.constraint(equalToConstant: 30),

            selAllBtn.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            selAllBtn.topAnchor.constraint(equalTo: topRow.bottomAnchor, constant: 8),
            selAllBtn.widthAnchor.constraint(equalToConstant: 86),
            selAllBtn.heightAnchor.constraint(equalToConstant: 24),

            grpPopup.leadingAnchor.constraint(equalTo: selAllBtn.trailingAnchor, constant: 8),
            grpPopup.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            grpPopup.centerYAnchor.constraint(equalTo: selAllBtn.centerYAnchor),

            accountsScroll.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            accountsScroll.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            accountsScroll.topAnchor.constraint(equalTo: selAllBtn.bottomAnchor, constant: 8),
            accountsScroll.bottomAnchor.constraint(equalTo: v.bottomAnchor),

            doc.widthAnchor.constraint(equalTo: accountsScroll.contentView.widthAnchor),
            accountsStack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            accountsStack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -4),
            accountsStack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 2),
            accountsStack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -6)
        ])
        return v
    }

    // MARK: - Tab 1: Strategy Params
    private func buildParamsPane() -> NSView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder

        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(stack)
        scroll.documentView = doc

        // Preset row
        presetPopup = NSPopUpButton()
        presetPopup.addItems(withTitles: AppConstants.presetOrder)
        presetPopup.target = self
        presetPopup.action = #selector(onPresetChanged)
        stack.addArrangedSubview(makeLabeledPopupRow(label: "节奏方案", popup: presetPopup))

        // Mode row
        modePopup = NSPopUpButton()
        modePopup.addItems(withTitles: ["多号并行（推荐，≤10 号）", "分批轮换（多号省内存）"])
        modePopup.target = self
        modePopup.action = #selector(onModeChanged)
        stack.addArrangedSubview(makeLabeledPopupRow(label: "执行方式", popup: modePopup))

        // Main numeric pairs
        stack.addArrangedSubview(makeNumPairRow(("rounds", "每批轮数"), ("batches", "总批次数")))
        stack.addArrangedSubview(makeNumPairRow(("roundGap", "轮间休息（秒）"), ("rate", "每号速率（条/分）")))
        stack.addArrangedSubview(makeNumPairRow(("breakH", "批间休息（小时）"), ("waveSize", "每批账号数（≤10）")))
        waveRowView = numFields["waveSize"]?.superview

        // Summary box
        let sumBox = RoundedBoxView(fill: Theme.soft, border: Theme.border, radius: 10)
        planSummaryLbl = NSTextField(wrappingLabelWithString: "")
        planSummaryLbl.font = Theme.tiny
        planSummaryLbl.textColor = Theme.accentDark
        planSummaryLbl.translatesAutoresizingMaskIntoConstraints = false
        sumBox.addSubview(planSummaryLbl)
        NSLayoutConstraint.activate([
            planSummaryLbl.leadingAnchor.constraint(equalTo: sumBox.leadingAnchor, constant: 10),
            planSummaryLbl.trailingAnchor.constraint(equalTo: sumBox.trailingAnchor, constant: -10),
            planSummaryLbl.topAnchor.constraint(equalTo: sumBox.topAnchor, constant: 8),
            planSummaryLbl.bottomAnchor.constraint(equalTo: sumBox.bottomAnchor, constant: -8)
        ])
        stack.addArrangedSubview(sumBox)

        // Expandable extra params
        advToggleBtn = Theme.makePillButton("▸ 展开更多参数", bg: Theme.soft2, fg: Theme.accentDark, font: Theme.tiny, radius: 7, target: self, action: #selector(onToggleAdv))
        advToggleBtn.heightAnchor.constraint(equalToConstant: 26).isActive = true
        advToggleBtn.widthAnchor.constraint(equalToConstant: 132).isActive = true
        stack.addArrangedSubview(advToggleBtn)

        let advStack = NSStackView()
        advStack.orientation = .vertical
        advStack.alignment = .leading
        advStack.spacing = 8
        advStack.translatesAutoresizingMaskIntoConstraints = false
        advStack.addArrangedSubview(makeNumPairRow(("perRound", "每轮条数（默认8）"), ("dailyCap", "每日上限（0=不限）")))
        advStack.addArrangedSubview(makeNumPairRow(("restMin", "限频冷却（分钟）"), ("typeMin", "输入下限（毫秒/字）")))
        advStack.addArrangedSubview(makeNumPairRow(("typeMax", "输入上限（毫秒/字）"), nil))

        retryChk = NSButton(checkboxWithTitle: "单条失败自动重试一次", target: self, action: #selector(onParamEdited))
        retryChk.font = Theme.tiny
        refreshChk = NSButton(checkboxWithTitle: "每批结束自动刷新一次页面", target: self, action: #selector(onParamEdited))
        refreshChk.font = Theme.tiny
        advStack.addArrangedSubview(retryChk)
        advStack.addArrangedSubview(refreshChk)

        advBox = advStack
        advBox.isHidden = true
        stack.addArrangedSubview(advBox)

        for v in stack.arrangedSubviews where v !== advToggleBtn {
            v.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }

        NSLayoutConstraint.activate([
            doc.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            stack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 2),
            stack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -10)
        ])
        return scroll
    }

    private func makeLabeledPopupRow(label: String, popup: NSPopUpButton) -> NSView {
        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false
        let lbl = Theme.makeLabel(label, font: Theme.small, color: Theme.sub)
        popup.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(lbl)
        row.addSubview(popup)
        NSLayoutConstraint.activate([
            row.heightAnchor.constraint(equalToConstant: 28),
            lbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            lbl.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            lbl.widthAnchor.constraint(equalToConstant: 62),
            popup.leadingAnchor.constraint(equalTo: lbl.trailingAnchor, constant: 6),
            popup.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            popup.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func makeNumCell(key: String, title: String) -> NSView {
        let box = NSView()
        box.translatesAutoresizingMaskIntoConstraints = false
        let lbl = Theme.makeLabel(title, font: Theme.tiny, color: Theme.sub)
        let tf = NSTextField()
        tf.font = Theme.small
        tf.alignment = .center
        tf.target = self
        tf.action = #selector(onParamEdited)
        tf.translatesAutoresizingMaskIntoConstraints = false
        numFields[key] = tf
        box.addSubview(lbl)
        box.addSubview(tf)
        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            lbl.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            lbl.topAnchor.constraint(equalTo: box.topAnchor),
            tf.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            tf.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            tf.topAnchor.constraint(equalTo: lbl.bottomAnchor, constant: 3),
            tf.heightAnchor.constraint(equalToConstant: 24),
            tf.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])
        return box
    }

    private func makeNumPairRow(_ left: (String, String), _ right: (String, String)?) -> NSView {
        let c1 = makeNumCell(key: left.0, title: left.1)
        let c2 = right.map { makeNumCell(key: $0.0, title: $0.1) } ?? NSView()
        let st = NSStackView(views: [c1, c2])
        st.orientation = .horizontal
        st.spacing = 10
        st.distribution = .fillEqually
        st.translatesAutoresizingMaskIntoConstraints = false
        return st
    }

    // MARK: - Tab 2: Copy
    private func buildCopyPane() -> NSView {
        let v = NSView()
        let hint = Theme.makeLabel("每行一条文案，发表时随机抽取", font: Theme.tiny, color: Theme.sub)
        copyCountLbl = Theme.makeLabel("共 0 条", font: Theme.tiny, color: Theme.accentDark, align: .right)
        v.addSubview(hint)
        v.addSubview(copyCountLbl)

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let tv = NSTextView()
        tv.isEditable = true
        tv.isRichText = false
        tv.font = Theme.body
        tv.textColor = Theme.text
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.textContainer?.widthTracksTextView = true
        copyTextView = tv
        scroll.documentView = tv
        v.addSubview(scroll)

        let importBtn = Theme.makePillButton("导入 txt…", bg: Theme.soft, fg: Theme.accentDark, font: Theme.tiny, radius: 7, target: self, action: #selector(onImportCopy))
        let saveBtn = Theme.makePillButton("保存文案", bg: Theme.accent, fg: .white, font: Theme.tiny, radius: 7, target: self, action: #selector(onSaveCopy))
        let resetBtn = Theme.makePillButton("恢复默认", bg: Theme.soft2, fg: Theme.text, font: Theme.tiny, radius: 7, target: self, action: #selector(onResetCopy))
        let btnRow = NSStackView(views: [importBtn, saveBtn, resetBtn])
        btnRow.orientation = .horizontal
        btnRow.spacing = 8
        btnRow.distribution = .fillEqually
        btnRow.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(btnRow)

        emojiChk = NSButton(checkboxWithTitle: "随机附带表情", target: self, action: #selector(onParamEdited))
        emojiChk.font = Theme.tiny
        emojiChk.translatesAutoresizingMaskIntoConstraints = false
        emojiField = NSTextField()
        emojiField.font = NSFont.systemFont(ofSize: 12)
        emojiField.target = self
        emojiField.action = #selector(onParamEdited)
        emojiField.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(emojiChk)
        v.addSubview(emojiField)

        atYbChk = NSButton(checkboxWithTitle: "元宝互动问答（自动 @元宝 提问）", target: self, action: #selector(onParamEdited))
        atYbChk.font = Theme.tiny
        atYbChk.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(atYbChk)

        NSLayoutConstraint.activate([
            hint.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            hint.topAnchor.constraint(equalTo: v.topAnchor),
            copyCountLbl.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            copyCountLbl.centerYAnchor.constraint(equalTo: hint.centerYAnchor),

            scroll.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: hint.bottomAnchor, constant: 6),
            scroll.bottomAnchor.constraint(equalTo: btnRow.topAnchor, constant: -8),

            btnRow.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            btnRow.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            btnRow.heightAnchor.constraint(equalToConstant: 26),
            btnRow.bottomAnchor.constraint(equalTo: emojiChk.topAnchor, constant: -8),

            emojiChk.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            emojiChk.bottomAnchor.constraint(equalTo: atYbChk.topAnchor, constant: -8),

            emojiField.leadingAnchor.constraint(equalTo: emojiChk.trailingAnchor, constant: 8),
            emojiField.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            emojiField.centerYAnchor.constraint(equalTo: emojiChk.centerYAnchor),
            emojiField.heightAnchor.constraint(equalToConstant: 24),

            atYbChk.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            atYbChk.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -2)
        ])
        return v
    }

    // MARK: - Tab 3: Logs
    private func buildLogPane() -> NSView {
        let v = NSView()
        logRunTabBtn = Theme.makePillButton("评论日志", bg: Theme.accent, fg: .white, font: Theme.tiny, radius: 6, target: self, action: #selector(onLogRunTab))
        logSysTabBtn = Theme.makePillButton("系统日志", bg: Theme.tabIdle, fg: Theme.sub, font: Theme.tiny, radius: 6, target: self, action: #selector(onLogSysTab))
        logAccPopup = NSPopUpButton()
        logAccPopup.font = Theme.tiny
        logAccPopup.addItem(withTitle: "全部账号")
        logAccPopup.target = self
        logAccPopup.action = #selector(onLogAccChanged)
        logAccPopup.translatesAutoresizingMaskIntoConstraints = false

        let clearBtn = Theme.makePillButton("清空", bg: Theme.soft2, fg: Theme.sub, font: Theme.tiny, radius: 6, target: self, action: #selector(onClearLogs))
        let exportBtn = Theme.makePillButton("导出", bg: Theme.soft, fg: Theme.accentDark, font: Theme.tiny, radius: 6, target: self, action: #selector(onExportLogs))

        for sub in [logRunTabBtn!, logSysTabBtn!, logAccPopup!, clearBtn, exportBtn] {
            v.addSubview(sub)
        }

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let tv = NSTextView()
        tv.isEditable = false
        tv.isRichText = true
        tv.font = Theme.small
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.textContainer?.widthTracksTextView = true
        logTextView = tv
        scroll.documentView = tv
        v.addSubview(scroll)

        NSLayoutConstraint.activate([
            logRunTabBtn.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            logRunTabBtn.topAnchor.constraint(equalTo: v.topAnchor),
            logRunTabBtn.widthAnchor.constraint(equalToConstant: 64),
            logRunTabBtn.heightAnchor.constraint(equalToConstant: 24),

            logSysTabBtn.leadingAnchor.constraint(equalTo: logRunTabBtn.trailingAnchor, constant: 4),
            logSysTabBtn.centerYAnchor.constraint(equalTo: logRunTabBtn.centerYAnchor),
            logSysTabBtn.widthAnchor.constraint(equalToConstant: 64),
            logSysTabBtn.heightAnchor.constraint(equalToConstant: 24),

            exportBtn.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            exportBtn.centerYAnchor.constraint(equalTo: logRunTabBtn.centerYAnchor),
            exportBtn.widthAnchor.constraint(equalToConstant: 42),
            exportBtn.heightAnchor.constraint(equalToConstant: 24),

            clearBtn.trailingAnchor.constraint(equalTo: exportBtn.leadingAnchor, constant: -4),
            clearBtn.centerYAnchor.constraint(equalTo: logRunTabBtn.centerYAnchor),
            clearBtn.widthAnchor.constraint(equalToConstant: 42),
            clearBtn.heightAnchor.constraint(equalToConstant: 24),

            logAccPopup.leadingAnchor.constraint(equalTo: logSysTabBtn.trailingAnchor, constant: 6),
            logAccPopup.trailingAnchor.constraint(equalTo: clearBtn.leadingAnchor, constant: -6),
            logAccPopup.centerYAnchor.constraint(equalTo: logRunTabBtn.centerYAnchor),

            scroll.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: logRunTabBtn.bottomAnchor, constant: 8),
            scroll.bottomAnchor.constraint(equalTo: v.bottomAnchor)
        ])
        return v
    }

    // MARK: - Tab 4: History
    private func buildHistoryPane() -> NSView {
        let v = NSView()
        histCountLbl = Theme.makeLabel("共 0 条记录", font: Theme.tiny, color: Theme.sub)
        let clearBtn = Theme.makePillButton("清空记录", bg: Theme.soft2, fg: Theme.sub, font: Theme.tiny, radius: 6, target: self, action: #selector(onClearHistory))
        v.addSubview(histCountLbl)
        v.addSubview(clearBtn)

        histScroll = NSScrollView()
        histScroll.hasVerticalScroller = true
        histScroll.drawsBackground = false
        histScroll.borderType = .noBorder
        histScroll.translatesAutoresizingMaskIntoConstraints = false

        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        histStack = NSStackView()
        histStack.orientation = .vertical
        histStack.alignment = .leading
        histStack.spacing = 8
        histStack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(histStack)
        histScroll.documentView = doc
        v.addSubview(histScroll)

        NSLayoutConstraint.activate([
            histCountLbl.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            histCountLbl.topAnchor.constraint(equalTo: v.topAnchor, constant: 3),

            clearBtn.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            clearBtn.topAnchor.constraint(equalTo: v.topAnchor),
            clearBtn.widthAnchor.constraint(equalToConstant: 66),
            clearBtn.heightAnchor.constraint(equalToConstant: 24),

            histScroll.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            histScroll.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            histScroll.topAnchor.constraint(equalTo: clearBtn.bottomAnchor, constant: 8),
            histScroll.bottomAnchor.constraint(equalTo: v.bottomAnchor),

            doc.widthAnchor.constraint(equalTo: histScroll.contentView.widthAnchor),
            histStack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            histStack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -4),
            histStack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 2),
            histStack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -6)
        ])
        return v
    }

    // MARK: - Tab 5: Leaderboard (榜单)
    private func buildRankPane() -> NSView {
        let v = NSView()

        let hero = RoundedBoxView(fill: Theme.accentDark, border: Theme.accentDark, radius: 11)
        v.addSubview(hero)

        rankGlobalLbl = Theme.makeLabel("全员今日：— ｜ 本周：— ｜ 累计：—", font: Theme.smallBold, color: .white)
        let heroSub = Theme.makeLabel("深海应援榜 · 实时累计统计", font: Theme.tiny, color: NSColor(srgbRed: 205/255, green: 224/255, blue: 250/255, alpha: 1))
        let refreshBtn = Theme.makePillButton("刷新", bg: NSColor(srgbRed: 46/255, green: 104/255, blue: 188/255, alpha: 1), fg: .white, font: Theme.tiny, radius: 7, target: self, action: #selector(onRankRefresh))
        hero.addSubview(rankGlobalLbl)
        hero.addSubview(heroSub)
        hero.addSubview(refreshBtn)

        let meBox = RoundedBoxView(fill: Theme.soft2, border: Theme.border, radius: 10)
        v.addSubview(meBox)
        let prof = RankClient.shared.loadProfile()
        rankMeLbl = NSTextField(wrappingLabelWithString: "\(prof.nickname) · 同步码 \(prof.userId)")
        rankMeLbl.font = Theme.tiny
        rankMeLbl.textColor = Theme.text
        rankMeLbl.translatesAutoresizingMaskIntoConstraints = false
        let copyBtn = Theme.makePillButton("复制码", bg: Theme.card, fg: Theme.accentDark, font: Theme.tiny, radius: 6, target: self, action: #selector(onRankCopyCode))
        let editBtn = Theme.makePillButton("改昵称/合并", bg: Theme.accent, fg: .white, font: Theme.tiny, radius: 6, target: self, action: #selector(onRankEditProfile))
        meBox.addSubview(rankMeLbl)
        meBox.addSubview(copyBtn)
        meBox.addSubview(editBtn)

        let subStack = NSStackView()
        subStack.orientation = .horizontal
        subStack.spacing = 4
        subStack.distribution = .fillEqually
        subStack.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(subStack)

        rankSubBtns = []
        let subTitles = ["今日榜", "周榜", "总榜", "单曲榜"]
        for (i, t) in subTitles.enumerated() {
            let b = Theme.makePillButton(t, bg: i == 0 ? Theme.accent : Theme.tabIdle, fg: i == 0 ? .white : Theme.sub, font: Theme.tiny, radius: 7, target: self, action: #selector(onRankSubTab(_:)))
            b.tag = i
            rankSubBtns.append(b)
            subStack.addArrangedSubview(b)
        }

        rankSongBar = NSView()
        rankSongBar.translatesAutoresizingMaskIntoConstraints = false
        rankSongBar.isHidden = true
        v.addSubview(rankSongBar)
        let songLbl = Theme.makeLabel("曲目：", font: Theme.tiny, color: Theme.sub)
        rankSongPopup = NSPopUpButton()
        rankSongPopup.font = Theme.tiny
        rankSongPopup.target = self
        rankSongPopup.action = #selector(onRankSongChanged)
        rankSongPopup.translatesAutoresizingMaskIntoConstraints = false
        rankSongPopup.addItems(withTitles: ["Dumb", "Edge of the Knife"])
        rankSongBar.addSubview(songLbl)
        rankSongBar.addSubview(rankSongPopup)

        rankStatusLbl = Theme.makeLabel("点「刷新」加载实时榜单", font: Theme.tiny, color: Theme.sub)
        v.addSubview(rankStatusLbl)

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        rankStack = NSStackView()
        rankStack.orientation = .vertical
        rankStack.alignment = .leading
        rankStack.spacing = 6
        rankStack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(rankStack)
        scroll.documentView = doc
        v.addSubview(scroll)

        NSLayoutConstraint.activate([
            hero.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            hero.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            hero.topAnchor.constraint(equalTo: v.topAnchor, constant: 2),
            hero.heightAnchor.constraint(equalToConstant: 56),

            rankGlobalLbl.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 10),
            rankGlobalLbl.trailingAnchor.constraint(lessThanOrEqualTo: refreshBtn.leadingAnchor, constant: -8),
            rankGlobalLbl.topAnchor.constraint(equalTo: hero.topAnchor, constant: 9),

            heroSub.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 10),
            heroSub.topAnchor.constraint(equalTo: rankGlobalLbl.bottomAnchor, constant: 4),

            refreshBtn.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -10),
            refreshBtn.centerYAnchor.constraint(equalTo: hero.centerYAnchor),
            refreshBtn.widthAnchor.constraint(equalToConstant: 54),
            refreshBtn.heightAnchor.constraint(equalToConstant: 26),

            meBox.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            meBox.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            meBox.topAnchor.constraint(equalTo: hero.bottomAnchor, constant: 8),
            meBox.heightAnchor.constraint(equalToConstant: 46),

            editBtn.trailingAnchor.constraint(equalTo: meBox.trailingAnchor, constant: -8),
            editBtn.centerYAnchor.constraint(equalTo: meBox.centerYAnchor),
            editBtn.widthAnchor.constraint(equalToConstant: 78),
            editBtn.heightAnchor.constraint(equalToConstant: 24),

            copyBtn.trailingAnchor.constraint(equalTo: editBtn.leadingAnchor, constant: -5),
            copyBtn.centerYAnchor.constraint(equalTo: meBox.centerYAnchor),
            copyBtn.widthAnchor.constraint(equalToConstant: 52),
            copyBtn.heightAnchor.constraint(equalToConstant: 24),

            rankMeLbl.leadingAnchor.constraint(equalTo: meBox.leadingAnchor, constant: 8),
            rankMeLbl.trailingAnchor.constraint(equalTo: copyBtn.leadingAnchor, constant: -6),
            rankMeLbl.centerYAnchor.constraint(equalTo: meBox.centerYAnchor),

            subStack.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            subStack.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            subStack.topAnchor.constraint(equalTo: meBox.bottomAnchor, constant: 8),
            subStack.heightAnchor.constraint(equalToConstant: 26),

            rankSongBar.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            rankSongBar.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            rankSongBar.topAnchor.constraint(equalTo: subStack.bottomAnchor, constant: 6),
            rankSongBar.heightAnchor.constraint(equalToConstant: 26),

            songLbl.leadingAnchor.constraint(equalTo: rankSongBar.leadingAnchor, constant: 2),
            songLbl.centerYAnchor.constraint(equalTo: rankSongBar.centerYAnchor),
            rankSongPopup.leadingAnchor.constraint(equalTo: songLbl.trailingAnchor, constant: 6),
            rankSongPopup.centerYAnchor.constraint(equalTo: rankSongBar.centerYAnchor),
            rankSongPopup.widthAnchor.constraint(equalToConstant: 210),

            rankStatusLbl.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 2),
            rankStatusLbl.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -2),
            rankStatusLbl.topAnchor.constraint(equalTo: rankSongBar.bottomAnchor, constant: 6),

            scroll.leadingAnchor.constraint(equalTo: v.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: v.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: rankStatusLbl.bottomAnchor, constant: 6),
            scroll.bottomAnchor.constraint(equalTo: v.bottomAnchor),

            doc.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            rankStack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            rankStack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -4),
            rankStack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 2),
            rankStack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -6)
        ])
        return v
    }

    @objc private func onRankRefresh() {
        loadRankBoard()
    }

    @objc private func onRankSubTab(_ sender: NSButton) {
        let keys = ["day", "week", "total", "song"]
        let idx = max(0, min(keys.count - 1, sender.tag))
        rankTab = keys[idx]
        if rankTab == "song" {
            let cur = config.targetName.components(separatedBy: " - ").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !cur.isEmpty { rankSong = cur }
        }
        for (i, b) in rankSubBtns.enumerated() {
            let on = (i == idx)
            b.bgColor = on ? Theme.accent : Theme.tabIdle
            b.fgColor = on ? .white : Theme.sub
            b.refreshAppearance()
        }
        rankSongBar.isHidden = (rankTab != "song")
        loadRankBoard()
    }

    @objc private func onRankSongChanged() {
        if let sel = rankSongPopup.titleOfSelectedItem, !sel.isEmpty {
            rankSong = sel
            loadRankBoard()
        }
    }

    @objc private func onRankCopyCode() {
        let code = RankClient.shared.loadProfile().userId
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        addLog(level: "info", message: "已复制榜单同步码：\(code)", isRun: false, accId: "")
        showAlert("已复制同步码：\(code)\n在手机或 Windows 端填入同一个同步码，多端评论将自动合并统计。")
    }

    @objc private func onRankEditProfile() {
        let cur = RankClient.shared.loadProfile()
        let alert = NSAlert()
        alert.messageText = "榜单昵称与多端同步"
        alert.informativeText = "可修改排行榜展示昵称；多台设备填同一个同步码即可合并评论总数："
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 64))
        let nickTf = NSTextField(frame: NSRect(x: 0, y: 36, width: 300, height: 24))
        nickTf.stringValue = cur.nickname
        nickTf.placeholderString = "展示昵称（最多 20 字）"
        let codeTf = NSTextField(frame: NSRect(x: 0, y: 4, width: 300, height: 24))
        codeTf.stringValue = cur.userId
        codeTf.placeholderString = "多端同步码（如 ZS8K3M2P）"
        box.addSubview(nickTf)
        box.addSubview(codeTf)
        alert.accessoryView = box
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        RankClient.shared.updateProfile(nickname: nickTf.stringValue, syncCode: codeTf.stringValue) { [weak self] p, _ in
            guard let self = self else { return }
            self.addLog(level: "info", message: "榜单档案已更新：\(p.nickname)（同步码 \(p.userId)）", isRun: false, accId: "")
            self.loadRankBoard()
        }
    }

    private func loadRankBoard() {
        rankSongBar.isHidden = (rankTab != "song")
        rankStatusLbl.stringValue = "正在加载实时榜单…"
        let curTab = rankTab
        let curSong = rankSong
        RankClient.shared.fetchBoard(tab: curTab, song: curSong) { [weak self] board in
            guard let self = self else { return }
            if !board.ok {
                self.rankStatusLbl.stringValue = board.errorMsg
                return
            }
            self.rankGlobalLbl.stringValue = "全员今日 \(board.globalToday) ｜ 本周 \(board.globalWeek) ｜ 累计 \(board.globalTotal)"
            let prof = RankClient.shared.loadProfile()
            let myNick = board.meNickname.isEmpty ? prof.nickname : board.meNickname
            let rankTxt: String
            if board.meRank > 0 {
                let tail = board.meRank == 1 ? " 🎉" : (board.meGapToPrev > 0 ? " 差上名\(board.meGapToPrev)" : "")
                rankTxt = "第\(board.meRank)名(\(board.meCount)条)\(tail)"
            } else {
                rankTxt = "暂未上榜"
            }
            self.rankMeLbl.stringValue = "\(myNick) · 码:\(prof.userId)\n\(rankTxt) ｜ 总计 \(board.meTotalAll)"

            self.rankSongPopup.removeAllItems()
            self.rankSongPopup.addItems(withTitles: board.songs)
            self.rankSongPopup.selectItem(withTitle: board.song)
            self.rankSong = board.song

            for v in self.rankStack.arrangedSubviews {
                self.rankStack.removeArrangedSubview(v)
                v.removeFromSuperview()
            }
            for row in board.list {
                let card = RoundedBoxView(
                    fill: row.isMe ? NSColor(srgbRed: 232/255, green: 242/255, blue: 255/255, alpha: 1) : Theme.soft2,
                    border: row.isMe ? Theme.accent : Theme.border,
                    radius: 8
                )
                let medal: String
                switch row.rank {
                case 1: medal = "🥇 #1"
                case 2: medal = "🥈 #2"
                case 3: medal = "🥉 #3"
                default: medal = "#\(row.rank)"
                }
                let left = Theme.makeLabel("\(medal)  \(row.nickname)\(row.isMe ? "（我）" : "")", font: Theme.smallBold, color: Theme.text)
                let right = Theme.makeLabel("\(row.count) 条", font: Theme.smallBold, color: Theme.accentDark, align: .right)
                card.addSubview(left)
                card.addSubview(right)
                self.rankStack.addArrangedSubview(card)
                NSLayoutConstraint.activate([
                    card.widthAnchor.constraint(equalTo: self.rankStack.widthAnchor),
                    card.heightAnchor.constraint(equalToConstant: 32),
                    left.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
                    left.trailingAnchor.constraint(lessThanOrEqualTo: right.leadingAnchor, constant: -8),
                    left.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                    right.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
                    right.centerYAnchor.constraint(equalTo: card.centerYAnchor)
                ])
            }
            let tabLabel: String
            switch curTab {
            case "week": tabLabel = "周榜"
            case "total": tabLabel = "总榜"
            case "song": tabLabel = "《\(board.song)》榜 · 本曲共 \(board.globalSongTotal) 条"
            default: tabLabel = "今日榜"
            }
            self.rankStatusLbl.stringValue = board.list.isEmpty
                ? "\(tabLabel) 暂无数据，发评后自动计入"
                : "\(tabLabel) Top \(board.list.count) · 共 \(board.usersCount) 人上榜"
        }
    }

    private func flushRankDelta(force: Bool, songOverride: String? = nil, sentOverride: Int? = nil) {
        let curSent = sentOverride ?? engine.stats.sent
        let delta = curSent - rankReportedSent
        if delta <= 0 { return }
        if !force && delta < 5 { return }
        rankReportedSent = curSent
        rankEventSeq += 1
        let tok = rankRunToken
        let evtId = "\(tok)_\(rankEventSeq)"
        let songName = songOverride ?? config.targetName
        RankClient.shared.reportDelta(song: songName, delta: delta, eventId: evtId) { [weak self] ok in
            guard let self = self, !ok, self.rankRunToken == tok else { return }
            self.rankReportedSent = max(0, self.rankReportedSent - delta)
        }
    }

    // MARK: - Right Browser Stage
    private func buildRightStage(in container: NSView) {
        let toolbar = RoundedBoxView(fill: Theme.card, border: Theme.border, radius: 12)
        container.addSubview(toolbar)

        targetLbl = Theme.makeLabel("当前歌曲：\(config.targetName)", font: Theme.smallBold, color: Theme.accentDark)
        toolbar.addSubview(targetLbl)

        searchField = NSTextField()
        searchField.placeholderString = "搜歌名、粘贴QQ音乐链接，或留空点按钮看周深新歌"
        searchField.font = Theme.small
        searchField.target = self
        searchField.action = #selector(onSearchSongs)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        toolbar.addSubview(searchField)

        searchBtn = Theme.makePillButton("周深搜歌", bg: Theme.accent, fg: .white, font: Theme.smallBold, radius: 8, target: self, action: #selector(onSearchSongs))
        toolbar.addSubview(searchBtn)

        singerBtn = Theme.makePillButton("周深主页", bg: Theme.bg, fg: Theme.accentDark, font: Theme.smallBold, radius: 8, target: self, action: #selector(onOpenZhouShenHome))
        toolbar.addSubview(singerBtn)

        lockCurBtn = Theme.makePillButton("锁定当前歌", bg: Theme.ok, fg: .white, font: Theme.smallBold, radius: 8, target: self, action: #selector(onLockCurrentPageSong))
        toolbar.addSubview(lockCurBtn)

        let browserCard = RoundedBoxView(fill: Theme.card, border: Theme.border, radius: 12)
        container.addSubview(browserCard)

        browserHost = NSView()
        browserHost.translatesAutoresizingMaskIntoConstraints = false
        browserCard.addSubview(browserHost)

        // Empty State with centered Zhou Shen whale logo
        emptyView = NSView()
        emptyView.translatesAutoresizingMaskIntoConstraints = false
        let emptyLogo = NSImageView()
        emptyLogo.image = Theme.loadLogo()
        emptyLogo.imageScaling = .scaleProportionallyUpOrDown
        emptyLogo.translatesAutoresizingMaskIntoConstraints = false
        let emptyTitle = Theme.makeLabel("尚未打开账号页面", font: Theme.h1, color: Theme.accentDark, align: .center)
        let emptySub = NSTextField(wrappingLabelWithString: "在左侧「账号」页点击「＋ 添加账号」，即可打开 QQ 音乐网页端\n扫码或账号登录后会自动记住登录状态，下次打开无需重复登录")
        emptySub.font = Theme.small
        emptySub.textColor = Theme.sub
        emptySub.alignment = .center
        emptySub.translatesAutoresizingMaskIntoConstraints = false
        let emptyBtn = Theme.makePillButton("＋ 添加第一个账号", bg: Theme.accent, fg: .white, font: Theme.bold, radius: 9, target: self, action: #selector(onAddAccount))

        let emptyStack = NSStackView(views: [emptyLogo, emptyTitle, emptySub, emptyBtn])
        emptyStack.orientation = .vertical
        emptyStack.alignment = .centerX
        emptyStack.spacing = 12
        emptyStack.translatesAutoresizingMaskIntoConstraints = false
        emptyView.addSubview(emptyStack)
        browserHost.addSubview(emptyView)

        // Search Results Dropdown Overlay
        searchDropBox = RoundedBoxView(fill: Theme.card, border: Theme.accent, radius: 10)
        searchDropBox.isHidden = true
        let tblScroll = NSScrollView()
        tblScroll.hasVerticalScroller = true
        tblScroll.borderType = .noBorder
        tblScroll.translatesAutoresizingMaskIntoConstraints = false
        searchTable = NSTableView()
        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("song"))
        col.width = 380
        searchTable.addTableColumn(col)
        searchTable.headerView = nil
        searchTable.rowHeight = 26
        searchTable.dataSource = self
        searchTable.delegate = self
        searchTable.target = self
        searchTable.action = #selector(onSearchRowClicked)
        tblScroll.documentView = searchTable
        searchDropBox.addSubview(tblScroll)
        container.addSubview(searchDropBox)

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 6),
            toolbar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            toolbar.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            toolbar.heightAnchor.constraint(equalToConstant: 46),

            lockCurBtn.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor, constant: -10),
            lockCurBtn.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            lockCurBtn.widthAnchor.constraint(equalToConstant: 84),
            lockCurBtn.heightAnchor.constraint(equalToConstant: 28),

            singerBtn.trailingAnchor.constraint(equalTo: lockCurBtn.leadingAnchor, constant: -6),
            singerBtn.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            singerBtn.widthAnchor.constraint(equalToConstant: 72),
            singerBtn.heightAnchor.constraint(equalToConstant: 28),

            searchBtn.trailingAnchor.constraint(equalTo: singerBtn.leadingAnchor, constant: -6),
            searchBtn.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            searchBtn.widthAnchor.constraint(equalToConstant: 72),
            searchBtn.heightAnchor.constraint(equalToConstant: 28),

            searchField.trailingAnchor.constraint(equalTo: searchBtn.leadingAnchor, constant: -6),
            searchField.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            searchField.widthAnchor.constraint(equalToConstant: 185),
            searchField.heightAnchor.constraint(equalToConstant: 26),

            targetLbl.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor, constant: 14),
            targetLbl.trailingAnchor.constraint(lessThanOrEqualTo: searchField.leadingAnchor, constant: -10),
            targetLbl.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),

            browserCard.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 6),
            browserCard.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            browserCard.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 10),
            browserCard.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),

            browserHost.leadingAnchor.constraint(equalTo: browserCard.leadingAnchor, constant: 2),
            browserHost.trailingAnchor.constraint(equalTo: browserCard.trailingAnchor, constant: -2),
            browserHost.topAnchor.constraint(equalTo: browserCard.topAnchor, constant: 2),
            browserHost.bottomAnchor.constraint(equalTo: browserCard.bottomAnchor, constant: -2),

            emptyView.leadingAnchor.constraint(equalTo: browserHost.leadingAnchor),
            emptyView.trailingAnchor.constraint(equalTo: browserHost.trailingAnchor),
            emptyView.topAnchor.constraint(equalTo: browserHost.topAnchor),
            emptyView.bottomAnchor.constraint(equalTo: browserHost.bottomAnchor),

            emptyStack.centerXAnchor.constraint(equalTo: emptyView.centerXAnchor),
            emptyStack.centerYAnchor.constraint(equalTo: emptyView.centerYAnchor),
            emptyLogo.widthAnchor.constraint(equalToConstant: 68),
            emptyLogo.heightAnchor.constraint(equalToConstant: 68),
            emptySub.widthAnchor.constraint(equalToConstant: 420),
            emptyBtn.widthAnchor.constraint(equalToConstant: 184),
            emptyBtn.heightAnchor.constraint(equalToConstant: 36),

            searchDropBox.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor),
            searchDropBox.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 4),
            searchDropBox.widthAnchor.constraint(equalToConstant: 380),
            searchDropBox.heightAnchor.constraint(equalToConstant: 210),
            tblScroll.leadingAnchor.constraint(equalTo: searchDropBox.leadingAnchor, constant: 4),
            tblScroll.trailingAnchor.constraint(equalTo: searchDropBox.trailingAnchor, constant: -4),
            tblScroll.topAnchor.constraint(equalTo: searchDropBox.topAnchor, constant: 4),
            tblScroll.bottomAnchor.constraint(equalTo: searchDropBox.bottomAnchor, constant: -4)
        ])
    }

    // MARK: - Data & Binding
    private func bindEngine() {
        engine.onLog = { [weak self] level, msg, isRun, accId in
            self?.addLog(level: level, message: msg, isRun: isRun, accId: accId)
        }
        engine.onProgress = { [weak self] in
            self?.refreshLiveStats()
            self?.renderAccountCards()
        }
        engine.onFinished = { [weak self] rec in
            guard let self = self else { return }
            self.flushRankDelta(force: true, songOverride: rec.songName, sentOverride: rec.totalSent)
            self.history.insert(rec, at: 0)
            AppStorage.shared.saveHistory(self.history)
            self.renderHistoryCards()
            self.refreshLiveStats()
        }
    }

    private func loadInitialData() {
        suppressParamEvents = true
        let p = config.params
        presetPopup.selectItem(withTitle: config.preset)
        if presetPopup.indexOfSelectedItem < 0 { presetPopup.selectItem(at: 1) }
        modePopup.selectItem(at: p.mode == "wave" ? 1 : 0)
        numFields["rounds"]?.stringValue = "\(p.roundsPerBatch)"
        numFields["batches"]?.stringValue = "\(p.totalBatches)"
        numFields["roundGap"]?.stringValue = String(format: "%g", p.roundIntervalSeconds)
        numFields["rate"]?.stringValue = String(format: "%g", p.perMinute)
        numFields["breakH"]?.stringValue = String(format: "%g", p.batchBreakHours)
        numFields["waveSize"]?.stringValue = "\(p.waveSize)"
        numFields["perRound"]?.stringValue = "\(p.perRound)"
        numFields["dailyCap"]?.stringValue = "\(p.dailyCap)"
        numFields["restMin"]?.stringValue = "\(p.frequentRestMin)"
        numFields["typeMin"]?.stringValue = "\(p.typeMin)"
        numFields["typeMax"]?.stringValue = "\(p.typeMax)"
        retryChk.state = p.retryOnce ? .on : .off
        refreshChk.state = p.refreshEachBatch ? .on : .off
        emojiChk.state = p.addEmoji ? .on : .off
        atYbChk.state = p.atYuanbao ? .on : .off
        emojiField.stringValue = config.emojis
        copyTextView.string = copyLines.joined(separator: "\n")
        searchField.stringValue = config.lastSearch
        suppressParamEvents = false

        for dto in config.accounts {
            let s = AccountSession(dto: dto)
            hookSession(s)
            s.loadAvatarIfNeeded()
            sessions.append(s)
        }

        updateCopyCount()
        updateWaveVisibility()
        updatePlanSummary()
        renderAccountCards()
        renderHistoryCards()
        refreshGroupPopups()
        refreshLiveStats()

        addLog(level: "dim", message: "数据目录：\(AppStorage.shared.baseDir.path)", isRun: false, accId: "")
    }

    private func hookSession(_ s: AccountSession) {
        s.onStateChanged = { [weak self] in
            self?.saveConfig()
            self?.renderAccountCards()
            self?.refreshGroupPopups()
            self?.refreshLiveStats()
        }
    }

    private func saveConfig() {
        config.accounts = sessions.map { $0.toDto() }
        config.params = readParamsFromUI()
        config.emojis = emojiField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if config.emojis.isEmpty { config.emojis = AppConstants.defaultEmojis }
        config.preset = presetPopup.titleOfSelectedItem ?? "标准"
        config.lastSearch = searchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = splitView.arrangedSubviews.first {
            config.leftWidth = Double(first.frame.width)
        }
        AppStorage.shared.saveConfig(config)
    }

    private func readParamsFromUI() -> EngineParams {
        var p = EngineParams()
        p.mode = modePopup.indexOfSelectedItem == 1 ? "wave" : "parallel"
        p.roundsPerBatch = max(1, min(99, Int(numFields["rounds"]?.stringValue ?? "10") ?? 10))
        p.totalBatches = max(1, min(99, Int(numFields["batches"]?.stringValue ?? "6") ?? 6))
        p.roundIntervalSeconds = max(0, min(600, Double(numFields["roundGap"]?.stringValue ?? "45") ?? 45))
        p.perMinute = max(0.5, min(30, Double(numFields["rate"]?.stringValue ?? "7") ?? 7.0))
        p.batchBreakHours = max(0.05, min(24, Double(numFields["breakH"]?.stringValue ?? "0.5") ?? 0.5))
        p.waveSize = max(1, min(10, Int(numFields["waveSize"]?.stringValue ?? "5") ?? 5))
        p.perRound = max(1, min(30, Int(numFields["perRound"]?.stringValue ?? "8") ?? 8))
        p.dailyCap = max(0, min(9999, Int(numFields["dailyCap"]?.stringValue ?? "0") ?? 0))
        p.frequentRestMin = max(1, min(720, Int(numFields["restMin"]?.stringValue ?? "10") ?? 10))
        p.typeMin = max(1, min(300, Int(numFields["typeMin"]?.stringValue ?? "15") ?? 15))
        p.typeMax = max(1, min(500, Int(numFields["typeMax"]?.stringValue ?? "45") ?? 45))
        p.retryOnce = retryChk.state == .on
        p.refreshEachBatch = refreshChk.state == .on
        p.addEmoji = emojiChk.state == .on
        p.atYuanbao = atYbChk.state == .on
        return p
    }

    // MARK: - Tabs
    @objc private func onTabClicked(_ sender: NSButton) {
        selectTab(sender.tag)
    }

    private func selectTab(_ idx: Int) {
        activeTab = idx
        let titles = ["账号管理", "策略参数", "评论文案", "运行日志", "历史记录", "深海应援榜"]
        let hints = [
            "独立环境 · 登录一次自动保存",
            "选好方案后点上方「▶ 开始增评」",
            "每行一条，发表时随机抽取",
            "可按账号筛选或导出日志",
            "任务结束后自动留档，支持导出",
            "今日 / 周榜 / 总榜 / 单曲榜 · 支持多端合并"
        ]
        pageTitleLbl.stringValue = titles[idx]
        pageHintLbl.stringValue = hints[idx]

        paneAccounts.isHidden = idx != 0
        paneParams.isHidden = idx != 1
        paneCopy.isHidden = idx != 2
        paneLog.isHidden = idx != 3
        paneHistory.isHidden = idx != 4
        paneRank.isHidden = idx != 5

        for (i, b) in tabButtons.enumerated() {
            let active = (i == idx)
            b.bgColor = active ? Theme.accent : Theme.tabIdle
            b.fgColor = active ? .white : Theme.sub
            b.font = active ? Theme.smallBold : Theme.small
            b.refreshAppearance()
        }
        if idx == 4 { renderHistoryCards() }
        if idx == 5 { loadRankBoard() }
    }

    // MARK: - Accounts Actions
    @objc private func onAddAccount() {
        let num = sessions.count + 1
        let dto = AccountDto(
            id: "acc_\(Int(Date().timeIntervalSince1970))_\(Int.random(in: 100...999))",
            name: "账号 \(num)",
            selected: true,
            group: "",
            avatarUrl: "",
            customName: false,
            storeUuid: UUID().uuidString
        )
        let s = AccountSession(dto: dto)
        hookSession(s)
        sessions.append(s)
        saveConfig()
        showSessionInBrowser(s)
        renderAccountCards()
        refreshGroupPopups()
        refreshLiveStats()
        addLog(level: "info", message: "已添加「\(s.name)」，请在右侧 QQ 音乐网页右上角完成登录", isRun: false, accId: s.id)
    }

    @objc private func onOpenAllAccounts() {
        guard !sessions.isEmpty else {
            showAlert("还没有账号，请先点击「＋ 添加账号」。")
            return
        }
        for s in sessions where !s.opened {
            _ = s.ensureWebView(initialUrl: config.targetUrl)
        }
        if let first = sessions.first {
            showSessionInBrowser(first)
        }
        renderAccountCards()
        refreshLiveStats()
        addLog(level: "info", message: "已批量打开 \(sessions.count) 个账号页面", isRun: false, accId: "")
    }

    @objc private func onSelectAllToggle() {
        guard !engine.isRunning else {
            showAlert("任务正在运行中，请先停止再修改勾选。")
            return
        }
        let allSel = !sessions.isEmpty && sessions.allSatisfy { $0.selected }
        for s in sessions { s.selected = !allSel }
        saveConfig()
        renderAccountCards()
        refreshLiveStats()
    }

    @objc private func onGroupFilterPicked() {
        let idx = grpPopup.indexOfSelectedItem
        guard idx > 0 else { return }
        guard !engine.isRunning else {
            grpPopup.selectItem(at: 0)
            showAlert("任务正在运行中，请先停止再修改勾选。")
            return
        }
        let chosen = grpPopup.titleOfSelectedItem ?? ""
        for s in sessions {
            let g = s.group.isEmpty ? "未分组" : s.group
            s.selected = (g == chosen)
        }
        grpPopup.selectItem(at: 0)
        saveConfig()
        renderAccountCards()
        refreshLiveStats()
    }

    private func showSessionInBrowser(_ s: AccountSession) {
        activeSession = s
        let wv = s.ensureWebView(initialUrl: config.targetUrl)
        for sub in browserHost.subviews where sub !== emptyView {
            sub.isHidden = true
        }
        emptyView.isHidden = true
        if wv.superview !== browserHost {
            browserHost.addSubview(wv)
            NSLayoutConstraint.activate([
                wv.leadingAnchor.constraint(equalTo: browserHost.leadingAnchor),
                wv.trailingAnchor.constraint(equalTo: browserHost.trailingAnchor),
                wv.topAnchor.constraint(equalTo: browserHost.topAnchor),
                wv.bottomAnchor.constraint(equalTo: browserHost.bottomAnchor)
            ])
        }
        wv.isHidden = false
        renderAccountCards()
        refreshLiveStats()
    }

    private func renderAccountCards() {
        for v in accountsStack.arrangedSubviews {
            accountsStack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        let allSel = !sessions.isEmpty && sessions.allSatisfy { $0.selected }
        selAllBtn.title = allSel ? "取消全选" : "全选"

        if sessions.isEmpty {
            let lbl = NSTextField(wrappingLabelWithString: "暂无账号\n点上方「＋ 添加账号」打开 QQ 音乐登录，支持多账号独立保存登录态。")
            lbl.font = Theme.small
            lbl.textColor = Theme.sub
            lbl.alignment = .center
            lbl.translatesAutoresizingMaskIntoConstraints = false
            accountsStack.addArrangedSubview(lbl)
            lbl.widthAnchor.constraint(equalTo: accountsStack.widthAnchor).isActive = true
            return
        }

        for (idx, s) in sessions.enumerated() {
            let isCurrent = (activeSession === s)
            let card = RoundedBoxView(
                fill: isCurrent ? Theme.soft2 : .white,
                border: isCurrent ? Theme.accent : Theme.border,
                radius: 10
            )

            let chk = NSButton(checkboxWithTitle: "", target: self, action: #selector(onCardCheckToggled(_:)))
            chk.state = s.selected ? .on : .off
            chk.tag = idx
            chk.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(chk)

            let initial = String(s.name.prefix(1))
            let avatar = RoundedBoxView(fill: Theme.accent, border: nil, radius: 16)
            avatar.layer?.masksToBounds = true
            if let avImg = s.avatarImage {
                let iv = NSImageView()
                iv.image = avImg
                iv.imageScaling = .scaleAxesIndependently
                iv.translatesAutoresizingMaskIntoConstraints = false
                avatar.addSubview(iv)
                NSLayoutConstraint.activate([
                    iv.leadingAnchor.constraint(equalTo: avatar.leadingAnchor),
                    iv.trailingAnchor.constraint(equalTo: avatar.trailingAnchor),
                    iv.topAnchor.constraint(equalTo: avatar.topAnchor),
                    iv.bottomAnchor.constraint(equalTo: avatar.bottomAnchor)
                ])
            } else {
                let avLbl = Theme.makeLabel(initial, font: Theme.bold, color: .white, align: .center)
                avatar.addSubview(avLbl)
                NSLayoutConstraint.activate([
                    avLbl.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
                    avLbl.centerYAnchor.constraint(equalTo: avatar.centerYAnchor)
                ])
            }
            card.addSubview(avatar)

            let nameLbl = Theme.makeLabel(s.name, font: Theme.bold, color: Theme.text)
            let groupTag = s.group.isEmpty ? "" : " · \(s.group)"
            let subLbl = Theme.makeLabel("\(s.statusText)\(groupTag) · 已发 \(s.sentCount)", font: Theme.tiny, color: s.loggedIn ? Theme.ok : Theme.sub)
            card.addSubview(nameLbl)
            card.addSubview(subLbl)

            let openBtn = Theme.makePillButton(s.opened ? "查看" : "打开", bg: isCurrent ? Theme.accent : Theme.soft, fg: isCurrent ? .white : Theme.accentDark, font: Theme.tiny, radius: 6, target: self, action: #selector(onCardOpenClicked(_:)))
            openBtn.tag = idx
            card.addSubview(openBtn)

            let moreBtn = Theme.makePillButton("⋯", bg: Theme.soft2, fg: Theme.sub, font: Theme.bold, radius: 6, target: self, action: #selector(onCardMoreClicked(_:)))
            moreBtn.tag = idx
            card.addSubview(moreBtn)

            NSLayoutConstraint.activate([
                card.heightAnchor.constraint(equalToConstant: 56),
                chk.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
                chk.centerYAnchor.constraint(equalTo: card.centerYAnchor),

                avatar.leadingAnchor.constraint(equalTo: chk.trailingAnchor, constant: 4),
                avatar.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                avatar.widthAnchor.constraint(equalToConstant: 32),
                avatar.heightAnchor.constraint(equalToConstant: 32),

                moreBtn.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -8),
                moreBtn.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                moreBtn.widthAnchor.constraint(equalToConstant: 28),
                moreBtn.heightAnchor.constraint(equalToConstant: 24),

                openBtn.trailingAnchor.constraint(equalTo: moreBtn.leadingAnchor, constant: -6),
                openBtn.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                openBtn.widthAnchor.constraint(equalToConstant: 46),
                openBtn.heightAnchor.constraint(equalToConstant: 24),

                nameLbl.leadingAnchor.constraint(equalTo: avatar.trailingAnchor, constant: 8),
                nameLbl.trailingAnchor.constraint(lessThanOrEqualTo: openBtn.leadingAnchor, constant: -6),
                nameLbl.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),

                subLbl.leadingAnchor.constraint(equalTo: avatar.trailingAnchor, constant: 8),
                subLbl.trailingAnchor.constraint(lessThanOrEqualTo: openBtn.leadingAnchor, constant: -6),
                subLbl.topAnchor.constraint(equalTo: nameLbl.bottomAnchor, constant: 3)
            ])

            accountsStack.addArrangedSubview(card)
            card.widthAnchor.constraint(equalTo: accountsStack.widthAnchor).isActive = true
        }
    }

    @objc private func onCardCheckToggled(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        if engine.isRunning {
            sender.state = sessions[idx].selected ? .on : .off
            showAlert("任务正在运行中，请先停止再修改勾选。")
            return
        }
        sessions[idx].selected = (sender.state == .on)
        saveConfig()
        refreshLiveStats()
    }

    @objc private func onCardOpenClicked(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        showSessionInBrowser(sessions[idx])
    }

    @objc private func onCardMoreClicked(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        let s = sessions[idx]
        let menu = NSMenu()

        let renameItem = NSMenuItem(title: "重命名备注…", action: #selector(onMenuRename(_:)), keyEquivalent: "")
        renameItem.tag = idx
        renameItem.target = self
        menu.addItem(renameItem)

        let groupItem = NSMenuItem(title: "设置分组…", action: #selector(onMenuGroup(_:)), keyEquivalent: "")
        groupItem.tag = idx
        groupItem.target = self
        menu.addItem(groupItem)

        let pauseTitle = s.pausedByUser ? "恢复此账号" : "暂停此账号"
        let pauseItem = NSMenuItem(title: pauseTitle, action: #selector(onMenuTogglePause(_:)), keyEquivalent: "")
        pauseItem.tag = idx
        pauseItem.target = self
        menu.addItem(pauseItem)

        if s.opened {
            let closeItem = NSMenuItem(title: "关闭此账号页面", action: #selector(onMenuCloseView(_:)), keyEquivalent: "")
            closeItem.tag = idx
            closeItem.target = self
            menu.addItem(closeItem)
        }

        menu.addItem(.separator())
        let delItem = NSMenuItem(title: "删除账号", action: #selector(onMenuDelete(_:)), keyEquivalent: "")
        delItem.tag = idx
        delItem.target = self
        menu.addItem(delItem)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
    }

    @objc private func onMenuRename(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        let s = sessions[idx]
        if let val = promptInput(title: "重命名账号", message: "输入新的备注名：", initial: s.name) {
            let trimmed = val.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                s.name = trimmed
                s.customName = true
                saveConfig()
                renderAccountCards()
                refreshGroupPopups()
            }
        }
    }

    @objc private func onMenuGroup(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        let s = sessions[idx]
        if let val = promptInput(title: "设置分组", message: "输入分组名（留空表示取消分组）：", initial: s.group) {
            s.group = val.trimmingCharacters(in: .whitespacesAndNewlines)
            saveConfig()
            renderAccountCards()
            refreshGroupPopups()
        }
    }

    @objc private func onMenuTogglePause(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        let s = sessions[idx]
        s.pausedByUser.toggle()
        s.statusText = s.pausedByUser ? "已单独暂停" : (s.loggedIn ? "已登录" : "未登录")
        renderAccountCards()
    }

    @objc private func onMenuCloseView(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        let s = sessions[idx]
        s.closeView()
        if activeSession === s {
            activeSession = nil
            emptyView.isHidden = false
        }
        renderAccountCards()
        refreshLiveStats()
    }

    @objc private func onMenuDelete(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < sessions.count else { return }
        if engine.isRunning {
            showAlert("任务正在运行中，请先停止再删除账号。")
            return
        }
        let s = sessions[idx]
        if confirmAlert(title: "删除账号", message: "确定删除「\(s.name)」吗？删除后需重新登录。") {
            s.closeView()
            AppStorage.shared.removeCookies(for: s.id)
            if activeSession === s {
                activeSession = nil
                emptyView.isHidden = false
            }
            sessions.remove(at: idx)
            saveConfig()
            renderAccountCards()
            refreshGroupPopups()
            refreshLiveStats()
        }
    }

    private func refreshGroupPopups() {
        let groups = Array(Set(sessions.map { $0.group.isEmpty ? "未分组" : $0.group })).sorted()
        grpPopup.removeAllItems()
        grpPopup.addItem(withTitle: "按分组勾选…")
        for g in groups { grpPopup.addItem(withTitle: g) }
        grpPopup.selectItem(at: 0)

        let prevSel = logAccFilterId
        logAccPopup.removeAllItems()
        logAccPopup.addItem(withTitle: "全部账号")
        for s in sessions { logAccPopup.addItem(withTitle: s.name) }
        if let idx = sessions.firstIndex(where: { $0.id == prevSel }) {
            logAccPopup.selectItem(at: idx + 1)
        } else {
            logAccPopup.selectItem(at: 0)
            logAccFilterId = ""
        }
    }

    // MARK: - Strategy Actions
    @objc private func onPresetChanged() {
        guard !suppressParamEvents else { return }
        let name = presetPopup.titleOfSelectedItem ?? "标准"
        if name == "自定义" {
            advOpen = true
            advBox.isHidden = false
            advToggleBtn.title = "▾ 收起更多参数"
        } else if let pr = AppConstants.presets[name] {
            suppressParamEvents = true
            numFields["rounds"]?.stringValue = "\(pr.roundsPerBatch)"
            numFields["batches"]?.stringValue = "\(pr.totalBatches)"
            numFields["roundGap"]?.stringValue = String(format: "%g", pr.roundIntervalSeconds)
            numFields["rate"]?.stringValue = String(format: "%g", pr.perMinute)
            numFields["breakH"]?.stringValue = String(format: "%g", pr.batchBreakHours)
            suppressParamEvents = false
        }
        updatePlanSummary()
        saveConfig()
    }

    @objc private func onModeChanged() {
        guard !suppressParamEvents else { return }
        updateWaveVisibility()
        updatePlanSummary()
        saveConfig()
    }

    @objc private func onParamEdited() {
        guard !suppressParamEvents else { return }
        updatePlanSummary()
        saveConfig()
    }

    @objc private func onToggleAdv() {
        advOpen.toggle()
        advBox.isHidden = !advOpen
        advToggleBtn.title = advOpen ? "▾ 收起更多参数" : "▸ 展开更多参数"
    }

    private func updateWaveVisibility() {
        waveRowView?.isHidden = (modePopup.indexOfSelectedItem != 1)
    }

    private func updatePlanSummary() {
        let p = readParamsFromUI()
        let singleTotal = p.totalBatches * p.roundsPerBatch * p.perRound
        let roundSec = Double(p.roundsPerBatch * p.perRound) * (60.0 / max(0.2, p.perMinute)) + Double(max(0, p.roundsPerBatch - 1)) * p.roundIntervalSeconds
        let totalMin = (Double(p.totalBatches) * roundSec + Double(max(0, p.totalBatches - 1)) * p.batchBreakHours * 3600.0) / 60.0
        let durText = totalMin >= 60 ? "\(Int(totalMin / 60)) 小时 \(Int(totalMin.truncatingRemainder(dividingBy: 60))) 分" : "\(max(1, Int(totalMin))) 分钟"
        planSummaryLbl.stringValue = """
        单号计划 \(singleTotal) 条（\(p.totalBatches) 批 × \(p.roundsPerBatch) 轮 × \(p.perRound) 条）
        轮间 \(String(format: "%g", p.roundIntervalSeconds)) 秒 · 批间 \(String(format: "%g", p.batchBreakHours)) 小时 · 速率 \(String(format: "%g", p.perMinute)) 条/分
        预计用时约 \(durText) · 触发限频自动冷却休息
        """
    }

    // MARK: - Copy Actions
    private func readCopyFromUI() -> [String] {
        let raw = copyTextView.string
        var seen = Set<String>()
        var out: [String] = []
        for line in raw.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty && seen.insert(t).inserted {
                out.append(t)
            }
        }
        return out
    }

    private func updateCopyCount() {
        copyCountLbl.stringValue = "共 \(readCopyFromUI().count) 条"
    }

    @objc private func onSaveCopy() {
        copyLines = readCopyFromUI()
        AppStorage.shared.saveCopy(copyLines)
        updateCopyCount()
        addLog(level: "ok", message: "文案库已保存（\(copyLines.count) 条）", isRun: false, accId: "")
    }

    @objc private func onResetCopy() {
        if confirmAlert(title: "恢复默认文案", message: "确定恢复内置的 \(AppConstants.defaultCopy.count) 条纯中文周深评论文案吗？") {
            copyLines = AppConstants.defaultCopy
            copyTextView.string = copyLines.joined(separator: "\n")
            AppStorage.shared.saveCopy(copyLines)
            updateCopyCount()
            addLog(level: "info", message: "已恢复默认文案（\(copyLines.count) 条）", isRun: false, accId: "")
        }
    }

    @objc private func onImportCopy() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText]
        panel.allowsMultipleSelection = false
        panel.title = "选择文案 txt 文件"
        if panel.runModal() == .OK, let url = panel.url,
           let raw = try? String(contentsOf: url, encoding: .utf8) {
            let lines = raw.replacingOccurrences(of: "\r\n", with: "\n")
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if !lines.isEmpty {
                copyLines = lines
                copyTextView.string = lines.joined(separator: "\n")
                AppStorage.shared.saveCopy(lines)
                updateCopyCount()
                addLog(level: "ok", message: "已从文件导入 \(lines.count) 条文案", isRun: false, accId: "")
            }
        }
    }

    // MARK: - Search Songs (Strictly Zhou Shen)
    private func ensureDefaultSongResolved() {
        guard config.targetUrl.contains("c6.y.qq.com") else { return }
        ArtistGuard.resolveDefaultDumb { [weak self] item in
            guard let self = self, let item = item, !item.mid.isEmpty else { return }
            if self.config.targetUrl.contains("c6.y.qq.com") {
                self.config.targetUrl = AppConstants.songUrlPrefix + item.mid
                self.config.targetName = "\(item.title) - \(item.singer)"
                self.targetLbl.stringValue = "当前歌曲：\(self.config.targetName)"
                self.saveConfig()
                self.addLog(level: "info", message: "已自动解析默认曲目：\(self.config.targetName)", isRun: false, accId: "")
            }
        }
    }

    private func activeOpenedSession() -> AccountSession? {
        if let cur = activeSession, cur.opened, cur.webView != nil { return cur }
        return sessions.first { $0.opened && $0.webView != nil }
    }

    @objc private func onOpenZhouShenHome() {
        guard let sess = activeOpenedSession() else {
            showAlert("请先在左侧添加或点开一个账号页面，再点「周深主页」直接浏览选歌。")
            return
        }
        let url = "https://y.qq.com/n/ryqq_v2/search?w=%E5%91%A8%E6%B7%B1&t=song&remoteplace=txt.yqq.top"
        sess.navigate(to: url)
        addLog(level: "info", message: "已在右侧浏览器打开周深歌曲列表页，点进《Dumb》或任意周深歌曲后，点右上角「锁定当前歌」即可", isRun: false, accId: "")
    }

    @objc private func onLockCurrentPageSong() {
        guard let sess = activeOpenedSession(), let wv = sess.webView else {
            showAlert("请先在左侧打开一个账号浏览器，并进入目标歌曲页面。")
            return
        }
        let js = """
        (function(){
          var href = location.href || '';
          var title = '';
          var h1 = document.querySelector('h1.data__name_txt, .data__name_txt, h1');
          if (h1) title = (h1.textContent || '').trim();
          if (!title) title = (document.title || '').replace(/\\s*[-–—_]\\s*QQ音乐.*$/i, '').trim();
          var singers = [];
          var hasZsMid = false;
          var links = document.querySelectorAll('a[href*="/singer/"]');
          for (var i = 0; i < links.length; i++) {
            var a = links[i];
            var ah = a.getAttribute('href') || '';
            var at = (a.textContent || '').trim();
            if (ah.indexOf('003fA5G40k6hTD') >= 0) hasZsMid = true;
            if (at && singers.indexOf(at) < 0 && singers.length < 4) singers.push(at);
          }
          var bodyHead = (document.body ? (document.body.innerText || '').slice(0, 1200) : '');
          return JSON.stringify({url: href, title: title, singers: singers.join(' / '), hasZsMid: hasZsMid, bodyHead: bodyHead});
        })()
        """
        wv.evaluateJavaScript(js) { [weak self] res, err in
            guard let self = self else { return }
            if let err = err {
                self.addLog(level: "error", message: "读取当前网页歌曲失败：\(err.localizedDescription)", isRun: false, accId: "")
                return
            }
            guard let raw = res as? String,
                  let data = raw.data(using: .utf8),
                  let info = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                self.showAlert("未能读取当前网页信息，请等页面加载完成后再点「锁定当前歌」。")
                return
            }
            let curUrl = (info["url"] as? String) ?? ""
            var title = (info["title"] as? String) ?? ""
            var singers = (info["singers"] as? String) ?? ""
            let hasZsMid = (info["hasZsMid"] as? Bool) ?? false
            let bodyHead = (info["bodyHead"] as? String) ?? ""

            guard let mid = ArtistGuard.extractSongMid(from: curUrl) else {
                self.showAlert("当前浏览器页面不是歌曲详情页。\n请先点「周深主页」或直接在右侧 QQ 音乐网页里点进《Dumb》的歌曲页面，再点「锁定当前歌」。")
                return
            }
            let finishLock: (Bool) -> Void = { ok in
                if !ok {
                    self.showAlert("当前网页歌曲的歌手不是「周深」（检测到：\(singers.isEmpty ? "未知" : singers)），本软件仅支持周深曲目。")
                    return
                }
                let cleanTitle = title.isEmpty ? "歌曲 \(mid)" : title
                let cleanSinger = (singers.isEmpty || !singers.contains(AppConstants.allowedArtist)) ? AppConstants.allowedArtist : singers
                let target = AppConstants.songUrlPrefix + mid
                self.config.targetUrl = target
                self.config.targetName = "\(cleanTitle) - \(cleanSinger)"
                self.targetLbl.stringValue = "当前歌曲：\(self.config.targetName)"
                self.saveConfig()
                self.addLog(level: "ok", message: "已直接锁定右侧网页歌曲：\(self.config.targetName)（\(target)）", isRun: false, accId: "")
            }

            if hasZsMid || ArtistGuard.isSingerAllowed(singers) || ArtistGuard.isSingerAllowed(title) || ArtistGuard.isSingerAllowed(bodyHead) {
                finishLock(true)
            } else {
                ArtistGuard.verifySong(mid: mid) { allowed, apiTitle, apiSinger in
                    if allowed == true {
                        if title.isEmpty { title = apiTitle }
                        if !apiSinger.isEmpty { singers = apiSinger }
                        finishLock(true)
                    } else {
                        finishLock(false)
                    }
                }
            }
        }
    }

    @objc private func onSearchSongs() {
        let kw = searchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        config.lastSearch = kw
        saveConfig()
        searchBtn.isEnabled = false

        if !kw.isEmpty && ArtistGuard.looksLikeLinkOrMid(kw) {
            searchDropBox.isHidden = true
            ArtistGuard.resolveSongFromInput(kw) { [weak self] item, allowed in
                guard let self = self else { return }
                self.searchBtn.isEnabled = true
                if let item = item, !item.mid.isEmpty {
                    if !allowed {
                        self.showAlert("本软件仅支持歌手「周深」的曲目。\n这首歌的歌手是：\(item.singer)，已拦截。")
                        return
                    }
                    self.config.targetUrl = AppConstants.songUrlPrefix + item.mid
                    self.config.targetName = "\(item.title) - \(item.singer)"
                    self.targetLbl.stringValue = "当前歌曲：\(self.config.targetName)"
                    self.saveConfig()
                    self.activeSession?.navigate(to: self.config.targetUrl)
                    self.addLog(level: "info", message: "已从分享链接切换目标歌曲：\(self.config.targetName)", isRun: false, accId: "")
                    return
                }
                if let range = kw.range(of: "https?://[^\\s\"'<>，；。！？）)】]+", options: .regularExpression),
                   let sess = self.activeOpenedSession() {
                    let directUrl = String(kw[range])
                    sess.navigate(to: directUrl)
                    self.addLog(level: "info", message: "接口未直接解析该链接，已在右侧浏览器打开；跳转至歌曲页后点右上角「锁定当前歌」即可", isRun: false, accId: "")
                    return
                }
                self.showAlert("未能从该链接中识别到周深曲目；可先点右上角「周深主页」进入歌曲页后点「锁定当前歌」。")
            }
            return
        }

        ArtistGuard.searchSongs(keyword: kw) { [weak self] allowed, totalRaw, err in
            guard let self = self else { return }
            self.searchBtn.isEnabled = true
            if let err = err {
                self.addLog(level: "warn", message: "搜歌失败：\(err)", isRun: false, accId: "")
                return
            }
            if allowed.isEmpty {
                self.searchDropBox.isHidden = true
                if totalRaw == 0 {
                    self.showAlert("未搜索到相关歌曲，可直接粘贴 QQ 音乐分享链接，或留空点「周深搜歌」查看周深最新曲库。")
                } else {
                    self.showAlert("本软件仅支持歌手「周深」的曲目。\n本次搜到的 \(totalRaw) 首均非周深曲目，可直接粘贴 QQ 音乐分享链接或留空点「周深搜歌」看周深新歌。")
                }
                return
            }
            self.searchResults = allowed
            self.searchTable.reloadData()
            self.searchDropBox.isHidden = false
        }
    }

    func numberOfRows(in tableView: NSTableView) -> Int {
        return searchResults.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row >= 0 && row < searchResults.count else { return nil }
        let lbl = Theme.makeLabel(searchResults[row].displayText, font: Theme.small, color: Theme.text)
        return lbl
    }

    @objc private func onSearchRowClicked() {
        let row = searchTable.selectedRow
        guard row >= 0 && row < searchResults.count else { return }
        let item = searchResults[row]
        searchDropBox.isHidden = true
        config.targetUrl = AppConstants.songUrlPrefix + item.mid
        config.targetName = "\(item.title) - \(item.singer)"
        targetLbl.stringValue = "当前歌曲：\(config.targetName)"
        saveConfig()
        activeSession?.navigate(to: config.targetUrl)
        addLog(level: "info", message: "已切换目标歌曲：\(config.targetName)", isRun: false, accId: "")
    }

    // MARK: - Run Controls
    @objc private func onStartClicked() {
        guard !engine.isRunning else { return }
        let lines = readCopyFromUI()
        guard !lines.isEmpty else {
            showAlert("请先在「文案」页填写至少一条评论文案。")
            selectTab(2)
            return
        }
        copyLines = lines
        AppStorage.shared.saveCopy(lines)

        let chosen = sessions.filter { $0.selected }
        guard !chosen.isEmpty else {
            showAlert("请先在「账号」页添加并勾选至少一个账号。")
            selectTab(0)
            return
        }

        guard ArtistGuard.isSingerAllowed(config.targetName) else {
            showAlert("本软件仅支持周深的歌曲，请先搜索并选择周深的曲目。")
            return
        }

        if config.targetUrl.contains("c6.y.qq.com") {
            startBtn.isEnabled = false
            ArtistGuard.resolveDefaultDumb { [weak self] item in
                guard let self = self else { return }
                self.startBtn.isEnabled = true
                if let item = item, !item.mid.isEmpty {
                    self.config.targetUrl = AppConstants.songUrlPrefix + item.mid
                    self.config.targetName = "\(item.title) - \(item.singer)"
                    self.targetLbl.stringValue = "当前歌曲：\(self.config.targetName)"
                    self.saveConfig()
                    self.onStartClicked()
                } else {
                    self.showAlert("未能自动解析《Dumb》歌曲地址，请在顶部搜索框粘贴分享链接或留空点「周深搜歌」选择。")
                }
            }
            return
        }

        let params = readParamsFromUI()
        let emojis = emojiField.stringValue
            .components(separatedBy: CharacterSet.whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        saveConfig()
        selectTab(3)

        rankRunToken = Int(Date().timeIntervalSince1970)
        rankReportedSent = 0
        rankEventSeq = 0
        engine.start(
            accounts: chosen,
            targetUrl: config.targetUrl,
            targetName: config.targetName,
            params: params,
            copyPool: lines,
            emojis: emojis
        )
        refreshLiveStats()
    }

    @objc private func onPauseClicked() {
        guard engine.isRunning else { return }
        engine.setPaused(!engine.isPaused)
        refreshLiveStats()
    }

    @objc private func onStopClicked() {
        guard engine.isRunning else { return }
        engine.stop()
        refreshLiveStats()
    }

    private func refreshLiveStats() {
        let opened = sessions.filter { $0.opened }.count
        let logged = sessions.filter { $0.loggedIn }.count
        headStatsLbl.stringValue = "账号 \(sessions.count) ｜ 已打开 \(opened) ｜ 已登录 \(logged)"

        let running = engine.isRunning
        let paused = engine.isPaused
        startBtn.isEnabled = !running
        pauseBtn.isEnabled = running
        stopBtn.isEnabled = running
        pauseBtn.title = paused ? "继续" : "暂停"

        let st = engine.stats
        if running {
            flushRankDelta(force: false)
            statusLbl.stringValue = paused ? "已暂停" : "运行中"
            statusLbl.textColor = paused ? Theme.warn : Theme.ok
            let mm = st.elapsedSec / 60
            let ss = st.elapsedSec % 60
            statsLbl.stringValue = "成功 \(st.sent) 条 · 失败 \(st.fail) 条 · 用时 \(mm) 分 \(ss) 秒"
        } else {
            statusLbl.stringValue = "空闲"
            statusLbl.textColor = Theme.accentDark
            if st.sent > 0 || st.fail > 0 {
                statsLbl.stringValue = "上次结果：成功 \(st.sent) 条 · 失败 \(st.fail) 条"
            } else {
                statsLbl.stringValue = "就绪，勾选账号后点击「▶ 开始增评」"
            }
        }
    }

    // MARK: - Logs
    private func addLog(level: String, message: String, isRun: Bool, accId: String) {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        let entry = LogEntry(timestamp: df.string(from: Date()), level: level, message: message, isRunLog: isRun, accountId: accId)
        logEntries.append(entry)
        if logEntries.count > 1500 { logEntries.removeFirst(300) }
        renderLogs()
    }

    private func renderLogs() {
        let filtered = logEntries.filter { e in
            if e.isRunLog != logShowRun { return false }
            if !logAccFilterId.isEmpty && !e.accountId.isEmpty && e.accountId != logAccFilterId { return false }
            return true
        }
        let attr = NSMutableAttributedString()
        for e in filtered.suffix(400) {
            let color: NSColor
            switch e.level {
            case "ok": color = Theme.ok
            case "warn": color = Theme.warn
            case "error": color = Theme.red
            case "info": color = Theme.accentDark
            default: color = Theme.sub
            }
            let line = "[\(e.timestamp)] \(e.message)\n"
            attr.append(NSAttributedString(string: line, attributes: [.foregroundColor: color, .font: Theme.small]))
        }
        logTextView.textStorage?.setAttributedString(attr)
        logTextView.scrollToEndOfDocument(nil)
    }

    @objc private func onLogRunTab() {
        logShowRun = true
        logRunTabBtn.bgColor = Theme.accent; logRunTabBtn.fgColor = .white
        logSysTabBtn.bgColor = Theme.tabIdle; logSysTabBtn.fgColor = Theme.sub
        renderLogs()
    }

    @objc private func onLogSysTab() {
        logShowRun = false
        logSysTabBtn.bgColor = Theme.accent; logSysTabBtn.fgColor = .white
        logRunTabBtn.bgColor = Theme.tabIdle; logRunTabBtn.fgColor = Theme.sub
        renderLogs()
    }

    @objc private func onLogAccChanged() {
        let idx = logAccPopup.indexOfSelectedItem
        if idx <= 0 || idx - 1 >= sessions.count {
            logAccFilterId = ""
        } else {
            logAccFilterId = sessions[idx - 1].id
        }
        renderLogs()
    }

    @objc private func onClearLogs() {
        logEntries.removeAll()
        renderLogs()
    }

    @objc private func onExportLogs() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "增评日志.txt"
        if panel.runModal() == .OK, let url = panel.url {
            let text = logEntries.map { "[\($0.timestamp)] \($0.message)" }.joined(separator: "\n")
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    // MARK: - History
    private func renderHistoryCards() {
        for v in histStack.arrangedSubviews {
            histStack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        histCountLbl.stringValue = "共 \(history.count) 条记录"
        if history.isEmpty {
            let lbl = NSTextField(wrappingLabelWithString: "暂无历史任务记录\n每次任务完成或手动停止后，都会自动保存在这里，方便随时查看与导出报表")
            lbl.font = Theme.small
            lbl.textColor = Theme.sub
            lbl.translatesAutoresizingMaskIntoConstraints = false
            histStack.addArrangedSubview(lbl)
            lbl.widthAnchor.constraint(equalTo: histStack.widthAnchor).isActive = true
            return
        }
        for (idx, rec) in history.enumerated() {
            let card = RoundedBoxView(fill: .white, border: Theme.border, radius: 10)
            let t1 = Theme.makeLabel(rec.songName, font: Theme.bold, color: Theme.accentDark)
            let durMin = max(1, rec.durationSeconds / 60)
            let t2 = Theme.makeLabel("\(rec.startTime) · \(rec.accounts.count) 个号 · 约 \(durMin) 分", font: Theme.tiny, color: Theme.sub)
            let t3 = Theme.makeLabel("成功 \(rec.totalSent) 条 · 失败 \(rec.totalFailed) 条\(rec.stoppedManually ? "（手动停止）" : "")", font: Theme.small, color: Theme.ok)
            let expBtn = Theme.makePillButton("导出", bg: Theme.soft, fg: Theme.accentDark, font: Theme.tiny, radius: 6, target: self, action: #selector(onExportHistory(_:)))
            expBtn.tag = idx
            for sub in [t1, t2, t3, expBtn] { card.addSubview(sub) }
            NSLayoutConstraint.activate([
                card.heightAnchor.constraint(equalToConstant: 72),
                expBtn.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
                expBtn.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                expBtn.widthAnchor.constraint(equalToConstant: 48),
                expBtn.heightAnchor.constraint(equalToConstant: 24),

                t1.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
                t1.trailingAnchor.constraint(lessThanOrEqualTo: expBtn.leadingAnchor, constant: -8),
                t1.topAnchor.constraint(equalTo: card.topAnchor, constant: 8),

                t2.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
                t2.trailingAnchor.constraint(lessThanOrEqualTo: expBtn.leadingAnchor, constant: -8),
                t2.topAnchor.constraint(equalTo: t1.bottomAnchor, constant: 3),

                t3.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
                t3.trailingAnchor.constraint(lessThanOrEqualTo: expBtn.leadingAnchor, constant: -8),
                t3.topAnchor.constraint(equalTo: t2.bottomAnchor, constant: 3)
            ])
            histStack.addArrangedSubview(card)
            card.widthAnchor.constraint(equalTo: histStack.widthAnchor).isActive = true
        }
    }

    @objc private func onClearHistory() {
        guard !history.isEmpty else { return }
        if confirmAlert(title: "清空历史记录", message: "确定清空全部 \(history.count) 条历史任务记录吗？") {
            history.removeAll()
            AppStorage.shared.saveHistory(history)
            renderHistoryCards()
        }
    }

    @objc private func onExportHistory(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < history.count else { return }
        let rec = history[idx]
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "增评报表_\(rec.startTime.replacingOccurrences(of: ":", with: "-")).csv"
        if panel.runModal() == .OK, let url = panel.url {
            var rows = ["账号,成功,失败,状态"]
            for a in rec.accounts {
                rows.append("\"\(a.name)\",\(a.sent),\(a.failed),\"\(a.note)\"")
            }
            let csv = "\u{FEFF}" + rows.joined(separator: "\n")
            try? csv.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    // MARK: - Dialogs
    @objc private func onOpenAbout() {
        if aboutWC == nil { aboutWC = AboutWindowController() }
        aboutWC?.window?.center()
        aboutWC?.showWindow(nil)
    }

    @objc private func onOpenGuide() {
        if guideWC == nil { guideWC = GuideWindowController() }
        guideWC?.window?.center()
        guideWC?.showWindow(nil)
    }

    private func showAlert(_ msg: String) {
        let a = NSAlert()
        a.messageText = AppConstants.appName
        a.informativeText = msg
        a.alertStyle = .informational
        a.addButton(withTitle: "知道了")
        a.runModal()
    }

    private func confirmAlert(title: String, message: String) -> Bool {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = message
        a.alertStyle = .warning
        a.addButton(withTitle: "确定")
        a.addButton(withTitle: "取消")
        return a.runModal() == .alertFirstButtonReturn
    }

    private func promptInput(title: String, message: String, initial: String) -> String? {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = message
        let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        tf.stringValue = initial
        a.accessoryView = tf
        a.addButton(withTitle: "保存")
        a.addButton(withTitle: "取消")
        if a.runModal() == .alertFirstButtonReturn {
            return tf.stringValue
        }
        return nil
    }

    // MARK: - SplitView & Window Delegate
    func splitView(_ splitView: NSSplitView, constrainMinCoordinate proposedMinimumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        return 360
    }

    func splitView(_ splitView: NSSplitView, constrainMaxCoordinate proposedMaximumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        return 560
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if engine.isRunning {
            if !confirmAlert(title: "退出确认", message: "增评任务仍在运行中，确定要退出吗？") {
                return false
            }
            engine.stop()
        }
        saveConfig()
        for s in sessions { s.closeView() }
        return true
    }
}
