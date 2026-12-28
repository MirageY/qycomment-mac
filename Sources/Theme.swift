import Cocoa

enum Theme {
    static let bg = NSColor(srgbRed: 241/255, green: 245/255, blue: 252/255, alpha: 1)
    static let card = NSColor.white
    static let accent = NSColor(srgbRed: 24/255, green: 78/255, blue: 168/255, alpha: 1)
    static let accentDark = NSColor(srgbRed: 15/255, green: 45/255, blue: 98/255, alpha: 1)
    static let headerLeft = NSColor(srgbRed: 14/255, green: 40/255, blue: 86/255, alpha: 1)
    static let headerRight = NSColor(srgbRed: 27/255, green: 74/255, blue: 142/255, alpha: 1)
    static let headerBtn = NSColor(srgbRed: 35/255, green: 86/255, blue: 162/255, alpha: 1)
    static let text = NSColor(srgbRed: 24/255, green: 36/255, blue: 56/255, alpha: 1)
    static let sub = NSColor(srgbRed: 106/255, green: 120/255, blue: 142/255, alpha: 1)
    static let border = NSColor(srgbRed: 207/255, green: 223/255, blue: 246/255, alpha: 1)
    static let soft = NSColor(srgbRed: 221/255, green: 234/255, blue: 252/255, alpha: 1)
    static let soft2 = NSColor(srgbRed: 236/255, green: 243/255, blue: 253/255, alpha: 1)
    static let tabIdle = NSColor(srgbRed: 234/255, green: 241/255, blue: 252/255, alpha: 1)
    static let warn = NSColor(srgbRed: 186/255, green: 108/255, blue: 12/255, alpha: 1)
    static let warnBg = NSColor(srgbRed: 255/255, green: 243/255, blue: 220/255, alpha: 1)
    static let red = NSColor(srgbRed: 204/255, green: 58/255, blue: 58/255, alpha: 1)
    static let redBg = NSColor(srgbRed: 253/255, green: 235/255, blue: 235/255, alpha: 1)
    static let ok = NSColor(srgbRed: 34/255, green: 148/255, blue: 86/255, alpha: 1)
    static let okBg = NSColor(srgbRed: 230/255, green: 247/255, blue: 237/255, alpha: 1)

    static let h1 = NSFont.systemFont(ofSize: 16, weight: .bold)
    static let h2 = NSFont.systemFont(ofSize: 13.5, weight: .bold)
    static let bold = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
    static let body = NSFont.systemFont(ofSize: 12, weight: .regular)
    static let small = NSFont.systemFont(ofSize: 11.5, weight: .regular)
    static let smallBold = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
    static let tiny = NSFont.systemFont(ofSize: 10.5, weight: .regular)

    static func loadLogo() -> NSImage? {
        if let url = Bundle.main.url(forResource: "logo", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        return NSApp.applicationIconImage
    }

    static func makeLabel(_ text: String, font: NSFont = body, color: NSColor = Theme.text, align: NSTextAlignment = .left) -> NSTextField {
        let lbl = NSTextField(labelWithString: text)
        lbl.font = font
        lbl.textColor = color
        lbl.alignment = align
        lbl.lineBreakMode = .byTruncatingTail
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }

    static func makePillButton(_ title: String, bg: NSColor, fg: NSColor, font: NSFont = smallBold, radius: CGFloat = 8, target: AnyObject?, action: Selector?) -> PillButton {
        let btn = PillButton(title: title, bg: bg, fg: fg, font: font, radius: radius)
        btn.target = target
        btn.action = action
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }
}

final class GradientHeaderView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        if let grad = NSGradient(starting: Theme.headerLeft, ending: Theme.headerRight) {
            grad.draw(in: bounds, angle: 0)
        }
        NSColor(srgbRed: 12/255, green: 33/255, blue: 72/255, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: 1).fill()
    }
}

final class RoundedBoxView: NSView {
    var fillColor: NSColor
    var borderColor: NSColor?
    var cornerRadius: CGFloat

    init(fill: NSColor = .white, border: NSColor? = Theme.border, radius: CGFloat = 12) {
        self.fillColor = fill
        self.borderColor = border
        self.cornerRadius = radius
        super.init(frame: .zero)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        applyStyle()
    }

    required init?(coder: NSCoder) { fatalError() }

    func applyStyle() {
        layer?.backgroundColor = fillColor.cgColor
        layer?.cornerRadius = cornerRadius
        if let bc = borderColor {
            layer?.borderColor = bc.cgColor
            layer?.borderWidth = 1
        } else {
            layer?.borderWidth = 0
        }
    }

    override func updateLayer() {
        applyStyle()
    }
}

final class PillButton: NSButton {
    var bgColor: NSColor { didSet { refreshAppearance() } }
    var fgColor: NSColor { didSet { refreshAppearance() } }
    var radius: CGFloat

    init(title: String, bg: NSColor, fg: NSColor, font: NSFont, radius: CGFloat = 8) {
        self.bgColor = bg
        self.fgColor = fg
        self.radius = radius
        super.init(frame: .zero)
        self.title = title
        self.font = font
        self.isBordered = false
        self.bezelStyle = .regularSquare
        self.wantsLayer = true
        self.focusRingType = .none
        refreshAppearance()
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isEnabled: Bool {
        didSet { refreshAppearance() }
    }

    override var title: String {
        didSet { refreshAppearance() }
    }

    func refreshAppearance() {
        layer?.cornerRadius = radius
        if isEnabled {
            layer?.backgroundColor = bgColor.cgColor
            let p = NSMutableParagraphStyle()
            p.alignment = .center
            attributedTitle = NSAttributedString(
                string: title,
                attributes: [
                    .foregroundColor: fgColor,
                    .font: font ?? Theme.smallBold,
                    .paragraphStyle: p
                ]
            )
        } else {
            layer?.backgroundColor = NSColor(srgbRed: 232/255, green: 238/255, blue: 247/255, alpha: 1).cgColor
            let p = NSMutableParagraphStyle()
            p.alignment = .center
            attributedTitle = NSAttributedString(
                string: title,
                attributes: [
                    .foregroundColor: NSColor(srgbRed: 148/255, green: 165/255, blue: 188/255, alpha: 1),
                    .font: font ?? Theme.smallBold,
                    .paragraphStyle: p
                ]
            )
        }
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class AboutWindowController: NSWindowController {
    init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 310, height: 270),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "关于"
        win.isReleasedWhenClosed = false
        win.backgroundColor = .white
        super.init(window: win)
        buildContent(in: win)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func buildContent(in win: NSWindow) {
        let root = FlippedView(frame: win.contentRect(forFrameRect: win.frame))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.white.cgColor
        win.contentView = root

        let imgView = NSImageView(frame: NSRect(x: 119, y: 24, width: 72, height: 72))
        imgView.image = Theme.loadLogo()
        imgView.imageScaling = .scaleProportionallyUpOrDown
        root.addSubview(imgView)

        let nameLbl = NSTextField(labelWithString: AppConstants.appName)
        nameLbl.frame = NSRect(x: 20, y: 108, width: 270, height: 26)
        nameLbl.font = NSFont.systemFont(ofSize: 16, weight: .bold)
        nameLbl.textColor = Theme.accentDark
        nameLbl.alignment = .center
        root.addSubview(nameLbl)

        let verLbl = NSTextField(labelWithString: "版本 \(AppConstants.appVersionNum)")
        verLbl.frame = NSRect(x: 20, y: 138, width: 270, height: 20)
        verLbl.font = Theme.small
        verLbl.textColor = Theme.sub
        verLbl.alignment = .center
        root.addSubview(verLbl)

        let div = NSView(frame: NSRect(x: 32, y: 172, width: 246, height: 1))
        div.wantsLayer = true
        div.layer?.backgroundColor = Theme.soft.cgColor
        root.addSubview(div)

        let devLbl = NSTextField(labelWithString: AppConstants.developer)
        devLbl.frame = NSRect(x: 20, y: 186, width: 270, height: 20)
        devLbl.font = Theme.small
        devLbl.textColor = Theme.sub
        devLbl.alignment = .center
        root.addSubview(devLbl)

        let closeBtn = PillButton(title: "关闭", bg: Theme.soft, fg: Theme.accentDark, font: Theme.smallBold, radius: 8)
        closeBtn.frame = NSRect(x: 214, y: 222, width: 72, height: 30)
        closeBtn.target = self
        closeBtn.action = #selector(onClose)
        root.addSubview(closeBtn)
    }

    @objc private func onClose() {
        window?.close()
    }
}

final class GuideWindowController: NSWindowController {
    private let sections: [(String, String, [String])] = [
        (
            "一、快速上手 3 步",
            "添加账号 → 选好周深曲目 → 开始增评",
            [
                "1. 在左侧工作台「账号」页点击「＋ 添加账号」，右侧内置浏览器会自动打开 QQ 音乐网页端，扫码或账号登录后自动保存昵称与登录状态。",
                "2. 在右侧浏览器顶部搜索框输入周深歌名（留空点「周深搜歌」直接看最新新歌，或直接粘贴 QQ 音乐分享链接），默认《Dumb》，本软件仅支持周深曲目。",
                "3. 切到左侧「策略」页选好节奏方案（推荐「标准」），勾选目标账号后点击左上角「▶ 开始增评」即可运行。"
            ]
        ),
        (
            "二、多账号与分组管理",
            "独立环境、自动识名、右键改名与分组",
            [
                "• 每个账号拥有独立的浏览器环境，登录一次自动记住；重启软件不会丢失登录态。",
                "• 右键账号卡片可单独暂停/继续、设置分组、重命名、关闭页面或移除账号；列表顶部支持全选与按分组勾选。",
                "• 账号 ≤ 10 个推荐「多号并行」，账号较多时可切换「分批轮换」降低内存占用。"
            ]
        ),
        (
            "三、节奏方案与评论文案",
            "快速 / 标准 / 舒缓 / 自定义",
            [
                "• 在「策略」页选「自定义」或点「展开更多参数」，可微调每轮条数、每日上限、限频休息时长与输入节奏。",
                "• 在「文案」页可编辑或导入 txt 评论文案，建议保持勾选「元宝互动问答」与「随机附带表情」，丰富互动感。"
            ]
        ),
        (
            "四、安全验证与限频处理",
            "运行中的异常处理说明",
            [
                "• 若某账号触发滑块/安全验证，点击左侧该账号卡片切换到它的页面，手动完成验证即可继续。",
                "• 某号触发频控时会自动进入冷却休息，不影响其他账号继续发表。"
            ]
        )
    ]

    init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 520),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "使用指南"
        win.isReleasedWhenClosed = false
        win.backgroundColor = Theme.bg
        super.init(window: win)
        buildContent(in: win)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func buildContent(in win: NSWindow) {
        let root = FlippedView(frame: NSRect(x: 0, y: 0, width: 520, height: 520))
        root.wantsLayer = true
        root.layer?.backgroundColor = Theme.bg.cgColor
        win.contentView = root

        let titleLbl = NSTextField(labelWithString: "使用指南")
        titleLbl.frame = NSRect(x: 18, y: 12, width: 220, height: 24)
        titleLbl.font = Theme.h1
        titleLbl.textColor = Theme.accentDark
        root.addSubview(titleLbl)

        let subLbl = NSTextField(labelWithString: "Q音增评助手 macOS 版操作说明")
        subLbl.frame = NSRect(x: 18, y: 36, width: 280, height: 18)
        subLbl.font = Theme.tiny
        subLbl.textColor = Theme.sub
        root.addSubview(subLbl)

        let closeBtn = PillButton(title: "关闭", bg: Theme.soft, fg: Theme.accentDark, font: Theme.smallBold, radius: 8)
        closeBtn.frame = NSRect(x: 438, y: 16, width: 64, height: 28)
        closeBtn.target = self
        closeBtn.action = #selector(onClose)
        root.addSubview(closeBtn)

        let scroll = NSScrollView(frame: NSRect(x: 14, y: 62, width: 492, height: 444))
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder

        let doc = FlippedView(frame: NSRect(x: 0, y: 0, width: 476, height: 600))
        var y: CGFloat = 4
        for (title, summary, bullets) in sections {
            let card = FlippedView(frame: NSRect(x: 0, y: y, width: 472, height: 100))
            card.wantsLayer = true
            card.layer?.backgroundColor = NSColor.white.cgColor
            card.layer?.cornerRadius = 12
            card.layer?.borderColor = Theme.border.cgColor
            card.layer?.borderWidth = 1

            let bar = NSView(frame: NSRect(x: 12, y: 13, width: 3, height: 14))
            bar.wantsLayer = true
            bar.layer?.backgroundColor = Theme.accent.cgColor
            bar.layer?.cornerRadius = 1.5
            card.addSubview(bar)

            let st = NSTextField(labelWithString: title)
            st.frame = NSRect(x: 22, y: 10, width: 436, height: 20)
            st.font = Theme.bold
            st.textColor = Theme.accentDark
            card.addSubview(st)

            let ss = NSTextField(labelWithString: summary)
            ss.frame = NSRect(x: 22, y: 30, width: 436, height: 16)
            ss.font = Theme.tiny
            ss.textColor = Theme.sub
            card.addSubview(ss)

            var cy: CGFloat = 52
            for b in bullets {
                let lbl = NSTextField(wrappingLabelWithString: b)
                lbl.font = Theme.small
                lbl.textColor = Theme.text
                lbl.frame = NSRect(x: 14, y: cy, width: 444, height: 200)
                lbl.sizeToFit()
                lbl.frame = NSRect(x: 14, y: cy, width: 444, height: max(20, lbl.frame.height + 4))
                card.addSubview(lbl)
                cy += lbl.frame.height + 5
            }
            card.frame.size.height = cy + 8
            doc.addSubview(card)
            y += card.frame.height + 10
        }
        doc.frame.size.height = max(444, y + 8)
        scroll.documentView = doc
        root.addSubview(scroll)
    }

    @objc private func onClose() {
        window?.close()
    }
}
