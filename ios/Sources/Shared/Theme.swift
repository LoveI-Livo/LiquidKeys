import UIKit

/// 全局主题：以「液态玻璃（Liquid Glass）」为统一视觉语言。
/// iOS 17 没有原生 Liquid Glass 材质，这里用多层毛玻璃 + 渐变描边 + 高光模拟。
/// 所有颜色、圆角、模糊强度都通过 Theme 集中管理，便于设置页实时调节。
enum Theme {

    // MARK: - 可配置项（由设置页持久化到 App Group UserDefaults）

    struct Config {
        // 外观
        var tint: UIColor = .systemGreen         // 强调色（候选词高亮、图标）
        var blurIntensity: CGFloat = 0.86        // 玻璃模糊强度 0...1
        var cornerRadius: CGFloat = 12           // 按键圆角
        var keyLiquid: Bool = true               // 按键是否使用液态玻璃质感
        var flatKeys: Bool = true                // 简洁实心键帽（微信输入法式）
        var backgroundStyle: BackgroundStyle = .mono
        var keyHeight: CGFloat = 46

        // 布局和显示
        var layoutMode: LayoutMode = .qwerty     // 全键盘 / 九宫格 / 双拼
        var showNumberRow: Bool = true           // 数字角标（键帽左上角）
        var candidateFontSize: CGFloat = 19      // 候选字大小
        var floatingBar: Bool = true             // 悬浮底栏
        var showEmojiRow: Bool = true            // 候选栏空闲时显示表情

        // 布局和显示（数字输入 / 上滑 / 侧边栏 / 分词键 / 拼音显示 / 键盘高度）
        var numberPadNineStyle: Bool = true      // 数字键盘：九宫格（false = 全键盘一行）
        var slideInputBoth: Bool = true          // 上滑输入：数字和符号（false = 仅数字）
        var nineSidebarNumber: Bool = false      // 九宫格侧边栏：数字（false = 拼音符号）
        var splitKeyMode: Bool = false           // 全键盘右下：分词键（false = 大写键）
        var pinyinInField: Bool = true           // 拼音显示在输入框（false = 只在候选栏）

        // 按键效果
        var keySound: Bool = true
        var haptic: Bool = true
        var keyBubble: Bool = true               // 按键气泡
        var keyVolume: CGFloat = 0.8             // 按键音量 0...1
        var hapticLevel: Int = 2                 // 触感强度 0 无 / 1 弱 / 2 适中 / 3 较强 / 4 强

        // 定制工具栏（悬浮底栏按钮）
        var barMic: Bool = true
        var barEmoji: Bool = true
        var barClipboard: Bool = true
        var barCollapse: Bool = true
        var barSettings: Bool = true

        // 辅助输入
        var smartSpace: Bool = true              // 智能加空格
        var fuzzyPinyin: Bool = true             // 模糊拼音
        var autoCapitalize: Bool = true          // 英文首字母大写
        var autoPunctuation: Bool = true         // 语音自动标点
        var doubleSpacePeriod: Bool = true       // 双击空格输入句号
        var autoCorrect: Bool = true             // 英文单词自动改正
        var nextWordPredict: Bool = true         // 输入后联想
        var traditional: Bool = false            // 繁体输入
        var oneHand: Int = 0                     // 单手模式 0 关 / 1 左 / 2 右

        // 语音转文字
        var voiceNoJump: Bool = true             // 语音免跳转
        var spaceVoice: Bool = false             // 按住空格语音转文字
        var releaseSend: Bool = false            // 松手直接发送
        var smartClean: Bool = true              // 智能文字整理
        var wechatVoice: Bool = false            // 微信内语音免跳转
        var offlineVoice: Bool = true            // 离线语音

        // 拼写 Plus 各子项
        var smartSpell: Bool = true              // 智能拼写
        var miniProgram: Bool = true             // 小程序
        var stickerPack: Bool = true             // 表情包
        var emojiSuggest: Bool = true            // Emoji
        var kaomoji: Bool = true                 // 颜文字
        var spellCheck: Bool = true              // 拼写检查
        var livelyExpress: Bool = true           // 灵动表达
        var askAI: Bool = true                   // 问 AI
        var textPolish: Bool = true              // 文字整理
        var layoutImage: Bool = true             // 排版成图

        // AI 服务（OpenAI 兼容，留空则只使用离线能力）
        var aiBaseURL: String = "https://api.openai.com/v1"
        var aiKey: String = ""
        var aiModel: String = "gpt-4o-mini"

        // 隐私 / 其它
        var clipboardHistory: Bool = true        // 剪贴板历史
        var offlineMode: Bool = false            // 单机模式
        var spellPlus: Bool = true               // 拼写 Plus（联想/表情推荐）
    }

    enum LayoutMode: String, CaseIterable {
        case qwerty      // 全键盘
        case nine        // 九宫格
        case shuangpin   // 双拼（小鹤）
        case handwriting // 手写

        var title: String {
            switch self {
            case .qwerty:      return "全键盘"
            case .nine:        return "九宫格"
            case .shuangpin:   return "双拼（小鹤）"
            case .handwriting: return "手写"
            }
        }

        var subtitle: String {
            switch self {
            case .qwerty:      return "26 键，支持全拼与首字母"
            case .nine:        return "T9 九键，单手输入"
            case .shuangpin:   return "两键一音节，输入更快"
            case .handwriting: return "写一写，候选上屏"
            }
        }
    }

    enum BackgroundStyle: String, CaseIterable {
        case aurora      // 极光渐变（默认）
        case dusk        // 暮色
        case mono        // 纯色玻璃
        case custom      // 自定义（读取自定义色）

        var title: String {
            switch self {
            case .aurora: return "极光"
            case .dusk:   return "暮色"
            case .mono:   return "纯色玻璃"
            case .custom: return "自定义"
            }
        }
    }

    // MARK: - 共享存储（App 与键盘扩展通过 App Group 共享）

    static let appGroup = "group.com.liquidkeys.keyboard"
    static let suiteName = appGroup

    /// App Group 是否真的可用。
    /// 只有签名时带上了 `com.apple.security.application-groups` 授权，容器才会存在；
    /// 免费证书 / 通配符企业证书通常会把这条授权剥掉，此时 App 与键盘只能各存各的。
    static var sharedAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil
    }

    static var store: UserDefaults {
        if sharedAvailable, let d = UserDefaults(suiteName: suiteName) { return d }
        return .standard
    }

    /// 配置里用到的全部键，导出 / 导入时按这张表走。
    static let allKeys: [String] = [
        "tint", "blurIntensity", "cornerRadius", "keyLiquid", "flatKeys", "backgroundStyle",
        "keySound", "haptic", "showEmojiRow", "keyHeight", "layoutMode", "showNumberRow",
        "candidateFontSize", "floatingBar", "keyBubble", "barMic", "barEmoji", "barClipboard",
        "barCollapse", "barSettings", "smartSpace", "fuzzyPinyin", "autoCapitalize",
        "autoPunctuation", "numberPadNineStyle", "slideInputBoth", "nineSidebarNumber",
        "splitKeyMode", "pinyinInField", "keyVolume", "hapticLevel", "doubleSpacePeriod",
        "autoCorrect", "nextWordPredict", "voiceNoJump", "spaceVoice", "releaseSend",
        "smartClean", "wechatVoice", "offlineVoice", "smartSpell", "miniProgram", "stickerPack",
        "emojiSuggest", "kaomoji", "spellCheck", "livelyExpress", "askAI", "textPolish",
        "layoutImage", "clipboardHistory", "offlineMode", "spellPlus", "traditional",
        "oneHand", "aiBaseURL", "aiKey", "aiModel"
    ]

    /// 把当前配置打成一个可直接粘贴的字符串（binary plist + Base64）。
    /// 给「App Group 被签名工具剥掉」的情况兜底：App 复制 → 键盘设置里导入。
    static func exportPackage() -> String? {
        let d = store
        var dict: [String: Any] = [:]
        for key in allKeys {
            if let v = d.object(forKey: key) { dict[key] = v }
        }
        dict["configUpdatedAt"] = Date().timeIntervalSince1970
        guard let data = try? PropertyListSerialization.data(fromPropertyList: dict,
                                                             format: .binary,
                                                             options: 0) else { return nil }
        return data.base64EncodedString()
    }

    @discardableResult
    static func importPackage(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = Data(base64Encoded: trimmed, options: .ignoreUnknownCharacters),
              let obj = try? PropertyListSerialization.propertyList(from: data,
                                                                    options: [],
                                                                    format: nil),
              let dict = obj as? [String: Any]
        else { return false }
        let d = store
        var count = 0
        for key in allKeys where dict[key] != nil {
            d.set(dict[key], forKey: key)
            count += 1
        }
        d.set(Date().timeIntervalSince1970, forKey: "configUpdatedAt")
        d.synchronize()
        return count > 0
    }

    static func load() -> Config {
        let d = store
        var c = Config()
        if let tintData = d.data(forKey: "tint"), let color = try? NSKeyedUnarchiver.unarchivedObject(ofClass: UIColor.self, from: tintData) {
            c.tint = color
        }
        if d.object(forKey: "blurIntensity") != nil { c.blurIntensity = CGFloat(d.double(forKey: "blurIntensity")) }
        if d.object(forKey: "cornerRadius") != nil { c.cornerRadius = CGFloat(d.double(forKey: "cornerRadius")) }
        if d.object(forKey: "keyLiquid") != nil { c.keyLiquid = d.bool(forKey: "keyLiquid") }
        if d.object(forKey: "flatKeys") != nil { c.flatKeys = d.bool(forKey: "flatKeys") }
        if let raw = d.string(forKey: "backgroundStyle"), let style = BackgroundStyle(rawValue: raw) { c.backgroundStyle = style }
        if d.object(forKey: "keySound") != nil { c.keySound = d.bool(forKey: "keySound") }
        if d.object(forKey: "haptic") != nil { c.haptic = d.bool(forKey: "haptic") }
        if d.object(forKey: "showEmojiRow") != nil { c.showEmojiRow = d.bool(forKey: "showEmojiRow") }
        if d.object(forKey: "keyHeight") != nil { c.keyHeight = CGFloat(d.double(forKey: "keyHeight")) }

        if let raw = d.string(forKey: "layoutMode"), let m = LayoutMode(rawValue: raw) { c.layoutMode = m }
        if d.object(forKey: "showNumberRow") != nil { c.showNumberRow = d.bool(forKey: "showNumberRow") }
        if d.object(forKey: "candidateFontSize") != nil { c.candidateFontSize = CGFloat(d.double(forKey: "candidateFontSize")) }
        if d.object(forKey: "floatingBar") != nil { c.floatingBar = d.bool(forKey: "floatingBar") }
        if d.object(forKey: "keyBubble") != nil { c.keyBubble = d.bool(forKey: "keyBubble") }
        if d.object(forKey: "barMic") != nil { c.barMic = d.bool(forKey: "barMic") }
        if d.object(forKey: "barEmoji") != nil { c.barEmoji = d.bool(forKey: "barEmoji") }
        if d.object(forKey: "barClipboard") != nil { c.barClipboard = d.bool(forKey: "barClipboard") }
        if d.object(forKey: "barCollapse") != nil { c.barCollapse = d.bool(forKey: "barCollapse") }
        if d.object(forKey: "barSettings") != nil { c.barSettings = d.bool(forKey: "barSettings") }
        if d.object(forKey: "smartSpace") != nil { c.smartSpace = d.bool(forKey: "smartSpace") }
        if d.object(forKey: "fuzzyPinyin") != nil { c.fuzzyPinyin = d.bool(forKey: "fuzzyPinyin") }
        if d.object(forKey: "autoCapitalize") != nil { c.autoCapitalize = d.bool(forKey: "autoCapitalize") }
        if d.object(forKey: "autoPunctuation") != nil { c.autoPunctuation = d.bool(forKey: "autoPunctuation") }
        if d.object(forKey: "numberPadNineStyle") != nil { c.numberPadNineStyle = d.bool(forKey: "numberPadNineStyle") }
        if d.object(forKey: "slideInputBoth") != nil { c.slideInputBoth = d.bool(forKey: "slideInputBoth") }
        if d.object(forKey: "nineSidebarNumber") != nil { c.nineSidebarNumber = d.bool(forKey: "nineSidebarNumber") }
        if d.object(forKey: "splitKeyMode") != nil { c.splitKeyMode = d.bool(forKey: "splitKeyMode") }
        if d.object(forKey: "pinyinInField") != nil { c.pinyinInField = d.bool(forKey: "pinyinInField") }
        if d.object(forKey: "keyVolume") != nil { c.keyVolume = CGFloat(d.double(forKey: "keyVolume")) }
        if d.object(forKey: "hapticLevel") != nil { c.hapticLevel = d.integer(forKey: "hapticLevel") }
        if d.object(forKey: "doubleSpacePeriod") != nil { c.doubleSpacePeriod = d.bool(forKey: "doubleSpacePeriod") }
        if d.object(forKey: "autoCorrect") != nil { c.autoCorrect = d.bool(forKey: "autoCorrect") }
        if d.object(forKey: "nextWordPredict") != nil { c.nextWordPredict = d.bool(forKey: "nextWordPredict") }
        if d.object(forKey: "voiceNoJump") != nil { c.voiceNoJump = d.bool(forKey: "voiceNoJump") }
        if d.object(forKey: "spaceVoice") != nil { c.spaceVoice = d.bool(forKey: "spaceVoice") }
        if d.object(forKey: "releaseSend") != nil { c.releaseSend = d.bool(forKey: "releaseSend") }
        if d.object(forKey: "smartClean") != nil { c.smartClean = d.bool(forKey: "smartClean") }
        if d.object(forKey: "wechatVoice") != nil { c.wechatVoice = d.bool(forKey: "wechatVoice") }
        if d.object(forKey: "offlineVoice") != nil { c.offlineVoice = d.bool(forKey: "offlineVoice") }
        if d.object(forKey: "smartSpell") != nil { c.smartSpell = d.bool(forKey: "smartSpell") }
        if d.object(forKey: "miniProgram") != nil { c.miniProgram = d.bool(forKey: "miniProgram") }
        if d.object(forKey: "stickerPack") != nil { c.stickerPack = d.bool(forKey: "stickerPack") }
        if d.object(forKey: "emojiSuggest") != nil { c.emojiSuggest = d.bool(forKey: "emojiSuggest") }
        if d.object(forKey: "kaomoji") != nil { c.kaomoji = d.bool(forKey: "kaomoji") }
        if d.object(forKey: "spellCheck") != nil { c.spellCheck = d.bool(forKey: "spellCheck") }
        if d.object(forKey: "livelyExpress") != nil { c.livelyExpress = d.bool(forKey: "livelyExpress") }
        if d.object(forKey: "askAI") != nil { c.askAI = d.bool(forKey: "askAI") }
        if d.object(forKey: "textPolish") != nil { c.textPolish = d.bool(forKey: "textPolish") }
        if d.object(forKey: "layoutImage") != nil { c.layoutImage = d.bool(forKey: "layoutImage") }
        if d.object(forKey: "clipboardHistory") != nil { c.clipboardHistory = d.bool(forKey: "clipboardHistory") }
        if d.object(forKey: "offlineMode") != nil { c.offlineMode = d.bool(forKey: "offlineMode") }
        if d.object(forKey: "spellPlus") != nil { c.spellPlus = d.bool(forKey: "spellPlus") }
        if d.object(forKey: "traditional") != nil { c.traditional = d.bool(forKey: "traditional") }
        if d.object(forKey: "oneHand") != nil { c.oneHand = d.integer(forKey: "oneHand") }
        if let v = d.string(forKey: "aiBaseURL"), !v.isEmpty { c.aiBaseURL = v }
        if let v = d.string(forKey: "aiKey") { c.aiKey = v }
        if let v = d.string(forKey: "aiModel"), !v.isEmpty { c.aiModel = v }
        return c
    }

    static func save(_ c: Config) {
        let d = store
        if let tintData = try? NSKeyedArchiver.archivedData(withRootObject: c.tint, requiringSecureCoding: false) {
            d.set(tintData, forKey: "tint")
        }
        d.set(Double(c.blurIntensity), forKey: "blurIntensity")
        d.set(Double(c.cornerRadius), forKey: "cornerRadius")
        d.set(c.keyLiquid, forKey: "keyLiquid")
        d.set(c.flatKeys, forKey: "flatKeys")
        d.set(c.backgroundStyle.rawValue, forKey: "backgroundStyle")
        d.set(c.keySound, forKey: "keySound")
        d.set(c.haptic, forKey: "haptic")
        d.set(c.showEmojiRow, forKey: "showEmojiRow")
        d.set(Double(c.keyHeight), forKey: "keyHeight")

        d.set(c.layoutMode.rawValue, forKey: "layoutMode")
        d.set(c.showNumberRow, forKey: "showNumberRow")
        d.set(Double(c.candidateFontSize), forKey: "candidateFontSize")
        d.set(c.floatingBar, forKey: "floatingBar")
        d.set(c.keyBubble, forKey: "keyBubble")
        d.set(c.barMic, forKey: "barMic")
        d.set(c.barEmoji, forKey: "barEmoji")
        d.set(c.barClipboard, forKey: "barClipboard")
        d.set(c.barCollapse, forKey: "barCollapse")
        d.set(c.barSettings, forKey: "barSettings")
        d.set(c.smartSpace, forKey: "smartSpace")
        d.set(c.fuzzyPinyin, forKey: "fuzzyPinyin")
        d.set(c.autoCapitalize, forKey: "autoCapitalize")
        d.set(c.autoPunctuation, forKey: "autoPunctuation")
        d.set(c.numberPadNineStyle, forKey: "numberPadNineStyle")
        d.set(c.slideInputBoth, forKey: "slideInputBoth")
        d.set(c.nineSidebarNumber, forKey: "nineSidebarNumber")
        d.set(c.splitKeyMode, forKey: "splitKeyMode")
        d.set(c.pinyinInField, forKey: "pinyinInField")
        d.set(Double(c.keyVolume), forKey: "keyVolume")
        d.set(c.hapticLevel, forKey: "hapticLevel")
        d.set(c.doubleSpacePeriod, forKey: "doubleSpacePeriod")
        d.set(c.autoCorrect, forKey: "autoCorrect")
        d.set(c.nextWordPredict, forKey: "nextWordPredict")
        d.set(c.voiceNoJump, forKey: "voiceNoJump")
        d.set(c.spaceVoice, forKey: "spaceVoice")
        d.set(c.releaseSend, forKey: "releaseSend")
        d.set(c.smartClean, forKey: "smartClean")
        d.set(c.wechatVoice, forKey: "wechatVoice")
        d.set(c.offlineVoice, forKey: "offlineVoice")
        d.set(c.smartSpell, forKey: "smartSpell")
        d.set(c.miniProgram, forKey: "miniProgram")
        d.set(c.stickerPack, forKey: "stickerPack")
        d.set(c.emojiSuggest, forKey: "emojiSuggest")
        d.set(c.kaomoji, forKey: "kaomoji")
        d.set(c.spellCheck, forKey: "spellCheck")
        d.set(c.livelyExpress, forKey: "livelyExpress")
        d.set(c.askAI, forKey: "askAI")
        d.set(c.textPolish, forKey: "textPolish")
        d.set(c.layoutImage, forKey: "layoutImage")
        d.set(c.clipboardHistory, forKey: "clipboardHistory")
        d.set(c.offlineMode, forKey: "offlineMode")
        d.set(c.spellPlus, forKey: "spellPlus")
        d.set(c.traditional, forKey: "traditional")
        d.set(c.oneHand, forKey: "oneHand")
        d.set(c.aiBaseURL, forKey: "aiBaseURL")
        d.set(c.aiKey, forKey: "aiKey")
        d.set(c.aiModel, forKey: "aiModel")
        d.set(Date().timeIntervalSince1970, forKey: "configUpdatedAt")
        // 跨进程（App ↔ 键盘扩展）立即可见
        d.synchronize()
    }

    // MARK: - 颜色

    /// 键盘背景的底层渐变（玻璃后面透出的颜色）
    static func backdrop(for style: BackgroundStyle, traits: UITraitCollection) -> [CGColor] {
        let dark = traits.userInterfaceStyle == .dark
        switch style {
        case .aurora:
            return dark
                ? [UIColor(red: 0.06, green: 0.09, blue: 0.18, alpha: 1).cgColor,
                   UIColor(red: 0.10, green: 0.16, blue: 0.28, alpha: 1).cgColor,
                   UIColor(red: 0.16, green: 0.12, blue: 0.30, alpha: 1).cgColor]
                : [UIColor(red: 0.86, green: 0.92, blue: 1.00, alpha: 1).cgColor,
                   UIColor(red: 0.92, green: 0.88, blue: 1.00, alpha: 1).cgColor,
                   UIColor(red: 0.85, green: 0.96, blue: 1.00, alpha: 1).cgColor]
        case .dusk:
            return dark
                ? [UIColor(red: 0.12, green: 0.07, blue: 0.14, alpha: 1).cgColor,
                   UIColor(red: 0.24, green: 0.10, blue: 0.18, alpha: 1).cgColor]
                : [UIColor(red: 1.00, green: 0.90, blue: 0.88, alpha: 1).cgColor,
                   UIColor(red: 0.90, green: 0.86, blue: 0.98, alpha: 1).cgColor]
        case .mono:
            return dark
                ? [UIColor(white: 0.11, alpha: 1).cgColor, UIColor(white: 0.14, alpha: 1).cgColor]
                : [UIColor(white: 0.97, alpha: 1).cgColor, UIColor(white: 0.93, alpha: 1).cgColor]
        case .custom:
            let hex = store.string(forKey: "customColorHex") ?? "#5AC8FA"
            let c = UIColor(hex: hex)
            return [c.withAlphaComponent(0.35).cgColor, c.withAlphaComponent(0.15).cgColor]
        }
    }

    /// 按键玻璃前景色
    static func keyFill(for traits: UITraitCollection, liquid: Bool) -> UIColor {
        let dark = traits.userInterfaceStyle == .dark
        if dark {
            return liquid ? UIColor(white: 1.0, alpha: 0.10) : UIColor(white: 0.22, alpha: 1)
        } else {
            return liquid ? UIColor(white: 1.0, alpha: 0.62) : UIColor(white: 0.99, alpha: 1)
        }
    }

    /// 特殊键（功能键）稍深一点
    static func specialKeyFill(for traits: UITraitCollection) -> UIColor {
        let dark = traits.userInterfaceStyle == .dark
        return dark ? UIColor(white: 1.0, alpha: 0.06) : UIColor(white: 0.90, alpha: 0.72)
    }

    /// 简洁实心键帽
    static func flatKeyFill(for traits: UITraitCollection) -> UIColor {
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.29, alpha: 1) : .white
    }

    /// 简洁实心功能键（123 / 换行 / ⌫）
    static func flatSpecialFill(for traits: UITraitCollection) -> UIColor {
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.20, alpha: 1) : UIColor(white: 0.93, alpha: 1)
    }

    /// 顶部圆形/胶囊按钮底色
    static func chipFill(for traits: UITraitCollection) -> UIColor {
        traits.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.13) : UIColor(white: 1, alpha: 0.92)
    }

    /// 主文字色
    static func primaryText(for traits: UITraitCollection) -> UIColor {
        traits.userInterfaceStyle == .dark ? .white : UIColor(white: 0.08, alpha: 1)
    }
}

// MARK: - 玻璃质感视图

/// 液态玻璃面板：模糊 + 渐变描边 + 内高光，模拟 iOS 26 Liquid Glass 的层次。
final class LiquidGlassView: UIView {

    private let blur = UIVisualEffectView(effect: nil)
    private let highlight = CAGradientLayer()
    private let border = CAGradientLayer()
    private let borderMask = CAShapeLayer()
    private let tintLayer = UIView()

    var cornerRadius: CGFloat = 13 { didSet { setNeedsLayout() } }
    var blurIntensity: CGFloat = 0.86
    var tintColorOverride: UIColor?

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        backgroundColor = .clear
        isUserInteractionEnabled = true

        blur.translatesAutoresizingMaskIntoConstraints = false
        addSubview(blur)
        NSLayoutConstraint.activate([
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        tintLayer.translatesAutoresizingMaskIntoConstraints = false
        tintLayer.isUserInteractionEnabled = false
        addSubview(tintLayer)
        NSLayoutConstraint.activate([
            tintLayer.leadingAnchor.constraint(equalTo: leadingAnchor),
            tintLayer.trailingAnchor.constraint(equalTo: trailingAnchor),
            tintLayer.topAnchor.constraint(equalTo: topAnchor),
            tintLayer.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        // 顶部内高光，制造玻璃厚度感
        highlight.startPoint = CGPoint(x: 0.5, y: 0)
        highlight.endPoint = CGPoint(x: 0.5, y: 0.6)
        highlight.colors = [UIColor(white: 1, alpha: 0.35).cgColor,
                            UIColor(white: 1, alpha: 0.0).cgColor]
        layer.addSublayer(highlight)

        // 渐变描边
        border.startPoint = CGPoint(x: 0, y: 0)
        border.endPoint = CGPoint(x: 1, y: 1)
        border.colors = [UIColor(white: 1, alpha: 0.55).cgColor,
                         UIColor(white: 1, alpha: 0.08).cgColor,
                         UIColor(white: 1, alpha: 0.30).cgColor]
        border.mask = borderMask
        layer.addSublayer(border)
    }

    func apply(blurIntensity: CGFloat, tint: UIColor?, cornerRadius: CGFloat, traits: UITraitCollection) {
        self.cornerRadius = cornerRadius
        self.blurIntensity = blurIntensity
        self.tintColorOverride = tint
        let style: UIBlurEffect.Style = traits.userInterfaceStyle == .dark ? .systemUltraThinMaterialDark : .systemUltraThinMaterialLight
        blur.effect = UIBlurEffect(style: style)
        tintLayer.backgroundColor = Theme.keyFill(for: traits, liquid: true).withAlphaComponent(blurIntensity)
        if let t = tint { tintLayer.backgroundColor = t.withAlphaComponent(0.28) }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let r = cornerRadius
        layer.cornerRadius = r
        layer.cornerCurve = .continuous
        blur.layer.cornerRadius = r
        blur.layer.cornerCurve = .continuous
        blur.clipsToBounds = true
        tintLayer.layer.cornerRadius = r
        tintLayer.layer.cornerCurve = .continuous
        tintLayer.clipsToBounds = true

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let inset: CGFloat = 0.6
        highlight.frame = CGRect(x: inset, y: inset, width: bounds.width - inset*2, height: bounds.height*0.55)
        highlight.cornerRadius = r
        border.frame = bounds
        let path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: r)
        borderMask.path = path.cgPath
        borderMask.frame = bounds
        borderMask.fillColor = UIColor.clear.cgColor
        borderMask.strokeColor = UIColor.black.cgColor
        borderMask.lineWidth = 1
        CATransaction.commit()
    }
}

// MARK: - UIColor 扩展

extension UIColor {
    convenience init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 6 { s += "FF" }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = CGFloat((v & 0xFF000000) >> 24) / 255
        let g = CGFloat((v & 0x00FF0000) >> 16) / 255
        let b = CGFloat((v & 0x0000FF00) >> 8) / 255
        let a = CGFloat(v & 0x000000FF) / 255
        self.init(red: r, green: g, blue: b, alpha: a)
    }
}
