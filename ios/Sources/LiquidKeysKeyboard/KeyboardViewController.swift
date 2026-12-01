import AVFoundation
import OSLog
import Speech
import UIKit
import SwiftUI

private let log = Logger(subsystem: "com.liquidkeys.keyboard", category: "keyboard")

/// LiquidKeys 键盘主控制器。
/// 视觉：简洁实心键帽 + 胶囊工具条（对齐微信输入法的克制风格），可切回液态玻璃。
/// 语音：隐形 WKWebView（WebKit 进程采集麦克风）-> 16kHz PCM -> Apple Speech，
///       全程不跳出当前 App（无跳转语音输入）。
final class KeyboardViewController: UIInputViewController {

    // 主题
    private var config = Theme.load()

    // 布局
    private let backgroundView = BackdropView()
    private let topBar = TopBarView()
    private let candidatesView = CandidatesView()
    private let keysContainer = UIView()
    private let floatingBar = FloatingBarView()
    private let mainStack = UIStackView()
    private var panelHost: UIHostingController<AnyView>?
    private var translateHost: UIHostingController<AnyView>?
    private var translateStripHeight: CGFloat = 0
    private var keysHeightConstraint: NSLayoutConstraint?
    private var stackLeading: NSLayoutConstraint?
    private var stackTrailing: NSLayoutConstraint?
    private var stackNarrowWidth: NSLayoutConstraint?

    // 状态
    private var page: KeyboardPage = KeyboardLayout.letters(shifted: false, capsLock: false)
    private var mode: Mode = .letters
    private var shifted = false
    private var capsLock = false
    private var english = false           // 中 / 英
    private var composing = ""            // 当前拼音串
    private var candidateList: [String] = []
    private var associationList: [String] = []   // 输入后联想
    private var lastSpaceAt: TimeInterval = 0
    private var spaceLongFired = false

    enum Mode { case letters, numbers, symbols }

    // 语音
    private let capture = WebAudioCapture()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var speechRequest: SFSpeechAudioBufferRecognitionRequest?
    private var speechTask: SFSpeechRecognitionTask?
    private let audioFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                            sampleRate: WebAudioCapture.sampleRate,
                                            channels: 1, interleaved: true)!
    private var insertedPartial = ""
    private var isDictating = false

    private var heightConstraint: NSLayoutConstraint?

    /// 当前是否横屏（键盘高度需要压缩，避免遮挡输入区）
    private var isLandscape: Bool {
        view.bounds.width > view.bounds.height
    }

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        config = Theme.load()
        setupHierarchy()
        wireCapture()
        renderAll()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        backgroundView.updateGradient(style: config.backgroundStyle, traits: traitCollection)
        applyOneHand()
        updateHeight()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        config = Theme.load()          // 每次出现重新读取设置，实时生效
        renderAll()
        captureClipboard()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isDictating { stopDictation() }
    }

    // MARK: - 搭建视图

    private func setupHierarchy() {
        view.backgroundColor = .clear

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)

        let stack = mainStack
        [topBar, candidatesView, keysContainer].forEach { stack.addArrangedSubview($0) }
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        let hc = view.heightAnchor.constraint(equalToConstant: 300)
        hc.priority = .defaultHigh
        hc.isActive = true
        heightConstraint = hc

        floatingBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(floatingBar)
        NSLayoutConstraint.activate([
            floatingBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            floatingBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            floatingBar.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            floatingBar.heightAnchor.constraint(equalToConstant: 40),
        ])

        let kh = keysContainer.heightAnchor.constraint(equalToConstant: 200)
        keysHeightConstraint = kh

        let sl = stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3)
        let st = stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3)
        let sn = stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.78)
        stackLeading = sl
        stackTrailing = st
        stackNarrowWidth = sn

        NSLayoutConstraint.activate([
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: floatingBar.topAnchor, constant: -4),
            sl, st,
            kh,
        ])

        topBar.onBrand = { [weak self] in self?.openToolbox() }
        topBar.onMic = { [weak self] in self?.toggleDictation() }
        topBar.onLanguage = { [weak self] in self?.openTranslatePanel() }
        topBar.onLayout = { [weak self] in self?.openKeyboardSwitcher() }
        topBar.onClipboard = { [weak self] in self?.openClipboard() }

        candidatesView.onPick = { [weak self] word in
            guard let self else { return }
            if self.composing.isEmpty {
                if self.isEmojiOnly(word) {
                    self.textDocumentProxy.insertText(word)
                } else {
                    self.commitAssociation(word)
                }
            } else {
                self.commitCandidate(word)
            }
        }

        floatingBar.onMic = { [weak self] in self?.toggleDictation() }
        floatingBar.onEmoji = { [weak self] in self?.showEmoji() }
        floatingBar.onClipboard = { [weak self] in self?.openClipboard() }
        floatingBar.onCollapse = { [weak self] in self?.dismissKeyboard() }
        floatingBar.onSettings = { [weak self] in self?.openQuickSettings() }
    }

    /// 键盘总高度：工具条 + 候选栏 + 键区 + 悬浮栏，键高恒定，候选栏出现时整体抬高
    private func updateHeight() {
        let keyH = CGFloat(config.keyHeight * (isLandscape ? 0.86 : 1))
        let rows: CGFloat = 4
        keysHeightConstraint?.constant = keyH * rows + 24

        let idle = composing.isEmpty && associationList.isEmpty
        let candH: CGFloat = (idle && !config.showEmojiRow) ? 0 : 40
        let bar: CGFloat = config.floatingBar ? (46 + 8) : 8
        let h = 4 + 46 + 6 + candH + 6 + (keyH * rows + 24) + bar + translateStripHeight
        heightConstraint?.constant = h
    }

    private func renderAll() {
        backgroundView.updateGradient(style: config.backgroundStyle, traits: traitCollection)
        topBar.configure(theme: config, dictating: isDictating, english: english, traits: traitCollection)
        floatingBar.configure(theme: config, dictating: isDictating)
        floatingBar.isHidden = !config.floatingBar
        applyOneHand()
        rebuildKeys()
        renderCandidates()
        updateHeight()
    }

    /// 单手模式：键盘收窄到 78% 宽度并靠左 / 靠右
    private func applyOneHand() {
        guard let sl = stackLeading, let st = stackTrailing, let sn = stackNarrowWidth else { return }
        if config.oneHand == 1 || config.oneHand == 2 {
            if st.isActive { st.isActive = false }
            if !sn.isActive { sn.isActive = true }
            sl.constant = config.oneHand == 1 ? 3 : max(3, view.bounds.width * 0.22 - 3)
        } else {
            if sn.isActive { sn.isActive = false }
            if !st.isActive { st.isActive = true }
            sl.constant = 3
        }
    }

    // MARK: - 键盘渲染

    private func rebuildKeys() {
        keysContainer.subviews.forEach { $0.removeFromSuperview() }

        if config.layoutMode == .handwriting {
            let pad = HandwritingPadView()
            pad.translatesAutoresizingMaskIntoConstraints = false
            pad.onPick = { [weak self] text in
                self?.insertConverted(text)
                self?.playFeedback()
            }
            pad.onExit = { [weak self] in
                guard let self else { return }
                self.config.layoutMode = .qwerty
                Theme.save(self.config)
                self.rebuildKeys()
                self.updateHeight()
            }
            keysContainer.addSubview(pad)
            NSLayoutConstraint.activate([
                pad.leadingAnchor.constraint(equalTo: keysContainer.leadingAnchor),
                pad.trailingAnchor.constraint(equalTo: keysContainer.trailingAnchor),
                pad.topAnchor.constraint(equalTo: keysContainer.topAnchor),
                pad.bottomAnchor.constraint(equalTo: keysContainer.bottomAnchor),
            ])
            return
        }

        page = currentPage()

        let rowsStack = UIStackView()
        rowsStack.axis = .vertical
        rowsStack.distribution = .fillEqually
        rowsStack.spacing = 8
        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        keysContainer.addSubview(rowsStack)
        NSLayoutConstraint.activate([
            rowsStack.leadingAnchor.constraint(equalTo: keysContainer.leadingAnchor),
            rowsStack.trailingAnchor.constraint(equalTo: keysContainer.trailingAnchor),
            rowsStack.topAnchor.constraint(equalTo: keysContainer.topAnchor),
            rowsStack.bottomAnchor.constraint(equalTo: keysContainer.bottomAnchor),
        ])

        for row in page.rows {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fill
            rowStack.spacing = 6
            rowStack.translatesAutoresizingMaskIntoConstraints = false
            for key in row {
                let button = KeyButton(key: key, theme: config, traits: traitCollection)
                button.onTap = { [weak self] in self?.handle(key) }
                button.onSwipeUp = { [weak self] text in
                    self?.textDocumentProxy.insertText(text)
                    self?.playFeedback()
                }
                if key.kind == .space && config.spaceVoice {
                    let lp = UILongPressGestureRecognizer(target: self,
                                                          action: #selector(self.spaceLongPressed(_:)))
                    lp.minimumPressDuration = 0.38
                    button.addGestureRecognizer(lp)
                }
                rowStack.addArrangedSubview(button)
            }
            layoutRow(rowStack, row: row)
            rowsStack.addArrangedSubview(rowStack)
        }
    }

    private func layoutRow(_ rowStack: UIStackView, row: [KeyModel]) {
        let total = row.reduce(0) { $0 + $1.width }
        for (i, sub) in rowStack.arrangedSubviews.enumerated() {
            let ratio = row[i].width / total
            let c = sub.widthAnchor.constraint(equalTo: rowStack.widthAnchor,
                                               multiplier: ratio,
                                               constant: -6 * (CGFloat(row.count - 1) / CGFloat(row.count)))
            c.priority = .defaultHigh
            c.isActive = true
        }
    }

    private func currentPage() -> KeyboardPage {
        if config.layoutMode == .handwriting {
            return KeyboardPage(rows: [])
        }
        switch mode {
        case .letters:
            if config.layoutMode == .nine {
                return KeyboardLayout.nine(numberSidebar: config.nineSidebarNumber)
            }
            return KeyboardLayout.letters(shifted: shifted, capsLock: capsLock,
                                          showNumberRow: config.showNumberRow,
                                          splitKey: config.splitKeyMode,
                                          slideSymbols: config.slideInputBoth)
        case .numbers: return KeyboardLayout.numbers(nineStyle: config.numberPadNineStyle)
        case .symbols: return KeyboardLayout.symbols()
        }
    }

    // MARK: - 中英 / 布局

    private func toggleLanguage() {
        english.toggle()
        composing = ""
        candidateList = []
        let wasCaps = shifted
        shifted = english ? wasCaps : false
        topBar.configure(theme: config, dictating: isDictating, english: english, traits: traitCollection)
        rebuildKeys()
        renderCandidates()
        updateHeight()
        playFeedback()
    }

    private func cycleLayout() {
        let all = Theme.LayoutMode.allCases
        let idx = all.firstIndex(of: config.layoutMode) ?? 0
        config.layoutMode = all[(idx + 1) % all.count]
        Theme.save(config)
        composing = ""
        candidateList = []
        rebuildKeys()
        renderCandidates()
        updateHeight()
        playFeedback()
    }

    // MARK: - 按键处理

    private func handle(_ key: KeyModel) {
        switch key.kind {
        case .character:
            playFeedback()
            if mode == .letters && !english {
                composing += key.label.lowercased()
                refreshCandidates()
                if candidateList.isEmpty && composing.count >= 10 {
                    commitRaw(composing)
                }
            } else {
                associationList = []
                textDocumentProxy.insertText(key.label)
            }
            if shifted && !capsLock {
                shifted = false
                if !english { rebuildKeys() }
            }

        case .shift:
            playFeedback()
            if shifted { capsLock.toggle() }
            else { shifted = true }
            rebuildKeys()

        case .delete:
            playFeedback()
            if !composing.isEmpty {
                composing.removeLast()
                refreshCandidates()
            } else {
                textDocumentProxy.deleteBackward()
            }

        case .return:
            playFeedback()
            if !composing.isEmpty {
                if let first = candidateList.first { commitCandidate(first) }
                else { commitRaw(displayComposing) }
            }
            textDocumentProxy.insertText("\n")
            resetComposing()

        case .space:
            playFeedback()
            if spaceLongFired {
                spaceLongFired = false
                return
            }
            if !composing.isEmpty {
                if let first = candidateList.first { commitCandidate(first) }
                else { commitRaw(displayComposing) }
            } else if config.doubleSpacePeriod,
                      Date().timeIntervalSince1970 - lastSpaceAt < 0.55,
                      (textDocumentProxy.documentContextBeforeInput ?? "").hasSuffix(" ") {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText("。")
                lastSpaceAt = 0
            } else {
                autoFixLastWord()
                textDocumentProxy.insertText(" ")
                lastSpaceAt = Date().timeIntervalSince1970
            }

        case .comma:
            playFeedback()
            textDocumentProxy.insertText(english ? "," : "，")

        case .split:
            playFeedback()
            if !composing.isEmpty {
                insertConverted(displayComposing + "'")
                resetComposing()
            } else {
                textDocumentProxy.insertText("'")
            }

        case .language:
            toggleLanguage()

        case .numbers:
            playFeedback(); mode = .numbers; rebuildKeys()
        case .symbols:
            playFeedback(); mode = .symbols; rebuildKeys()
        case .letters:
            playFeedback(); mode = .letters; rebuildKeys()
        case .emoji:
            playFeedback(); showEmoji()
        case .globe:
            advanceToNextInputMode()
        case .mic:
            toggleDictation()
        }
    }

    private func commitCandidate(_ word: String) {
        guard !word.isEmpty else { return }
        insertConverted(word)
        resetComposing()
        playFeedback()
        showAssociations(for: word)
    }

    /// 点击联想项：直接上屏并继续联想
    private func commitAssociation(_ text: String) {
        guard !text.isEmpty else { return }
        insertConverted(text)
        associationList = []
        playFeedback()
        showAssociations(for: text)
    }

    /// 输入后联想（拼写 Plus）
    private func showAssociations(for word: String) {
        guard config.nextWordPredict, config.spellPlus else {
            associationList = []
            return
        }
        let list = Associations.next(for: word, emojiEnabled: config.emojiSuggest)
        guard !list.isEmpty else {
            associationList = []
            renderCandidates()
            return
        }
        associationList = list
        renderCandidates()
    }

    /// 英文单词自动改正：取光标前最后一个词，命中词表则替换
    private func autoFixLastWord() {
        guard english, config.autoCorrect, config.spellCheck else { return }
        guard let ctx = textDocumentProxy.documentContextBeforeInput else { return }
        let tail = ctx.split(whereSeparator: { $0 == " " || $0 == "\n" }).last.map(String.init) ?? ""
        let word = tail.trimmingCharacters(in: CharacterSet.punctuationCharacters)
        guard !word.isEmpty, word.count <= 20,
              let fixed = EnglishFix.fix(word), fixed != word else { return }
        for _ in 0..<word.count { textDocumentProxy.deleteBackward() }
        textDocumentProxy.insertText(fixed)
    }

    private func commitRaw(_ text: String) {
        textDocumentProxy.insertText(ChineseConverter.convert(text, traditional: config.traditional))
        resetComposing()
    }

    private func resetComposing() {
        composing = ""
        candidateList = []
        associationList = []
        if config.pinyinInField {
            textDocumentProxy.setMarkedText("", selectedRange: NSRange(location: 0, length: 0))
        }
        renderCandidates()
    }

    private func renderCandidates() {
        if composing.isEmpty {
            if associationList.isEmpty {
                if config.showEmojiRow {
                    candidatesView.setEmojiRow(Self.quickEmojis, theme: config, traits: traitCollection)
                } else {
                    candidatesView.setCollapsed(true)
                }
            } else {
                candidatesView.setSuggestions(associationList, theme: config, traits: traitCollection)
            }
        } else {
            candidatesView.setPinyin(composing, candidates: candidateList,
                                     theme: config, traits: traitCollection,
                                     hidePinyin: config.pinyinInField)
            candidatesView.setCollapsed(false)
        }
        updateHeight()
    }

    // MARK: - 候选刷新（全拼 / 九宫格 / 双拼共用）

    /// 无可选候选时，实际要输出的内容
    private var displayComposing: String {
        if config.layoutMode == .shuangpin {
            return PinyinEngine.fullPinyin(fromShuangpin: composing) ?? composing
        }
        return composing
    }

    private func refreshCandidates() {
        guard !composing.isEmpty else {
            candidateList = []
            if config.pinyinInField {
                textDocumentProxy.setMarkedText("", selectedRange: NSRange(location: 0, length: 0))
            }
            renderCandidates()
            return
        }
        switch config.layoutMode {
        case .handwriting:
            candidateList = []
        case .nine:
            candidateList = PinyinEngine.shared.candidates(t9: composing)
        case .shuangpin:
            if let full = PinyinEngine.fullPinyin(fromShuangpin: composing) {
                candidateList = PinyinEngine.shared.candidates(for: full, fuzzy: config.fuzzyPinyin)
            } else {
                candidateList = []
            }
        case .qwerty:
            candidateList = PinyinEngine.shared.candidates(for: composing, fuzzy: config.fuzzyPinyin)
            if candidateList.isEmpty && composing.count <= 2 {
                candidateList = PinyinEngine.shared.initialCandidates(for: composing)
            }
        }
        syncMarkedText()
        renderCandidates()
    }

    /// 拼音显示在输入框时，用 marked text 承载（系统会随候选更新）
    private func syncMarkedText() {
        guard config.pinyinInField, !composing.isEmpty else { return }
        textDocumentProxy.setMarkedText(composing,
                                        selectedRange: NSRange(location: composing.count, length: 0))
    }

    // MARK: - 剪贴板

    private func captureClipboard() {
        guard config.clipboardHistory, hasFullAccess else { return }
        if let text = UIPasteboard.general.string {
            ClipboardStore.shared.add(text)
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        captureClipboard()
    }

    private func openClipboard() {
        captureClipboard()
        let root = ClipboardPhrasePanel { [weak self] text in
            guard let self else { return }
            self.insertConverted(text)
            self.dismiss(animated: true)
        } onClose: { [weak self] in
            self?.dismiss(animated: true)
        } onSettings: { [weak self] in
            guard let self else { return }
            self.dismiss(animated: true) { self.openQuickSettings() }
        }
        let host = UIHostingController(rootView: root)
        host.modalPresentationStyle = .pageSheet
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(host, animated: true)
    }

    // MARK: - 触感

    private func playFeedback() {
        if config.keySound && config.keyVolume > 0.01 {
            UIDevice.current.playInputClick()
        }
        guard config.haptic, config.hapticLevel > 0 else { return }
        let style: UIImpactFeedbackGenerator.FeedbackStyle
        switch config.hapticLevel {
        case 1:  style = .light
        case 2:  style = .medium
        case 3:  style = .heavy
        default: style = .rigid
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    // MARK: - Emoji

    private func showEmoji() {
        let sheet = EmojiPickerViewController()
        sheet.onPick = { [weak self] e in
            self?.textDocumentProxy.insertText(e)
        }
        present(sheet, animated: true)
    }

    // MARK: - 键盘内设置（不依赖 App Group）

    /// 工具箱（三页图标面板），直接替换键区显示，动作完成或收起后回到键盘
    private func openToolbox() {
        let root = ToolboxView(config: config, onSelect: { [weak self] action in
            guard let self else { return }
            self.hidePanel(completion: { self.perform(action) })
        }, onClose: { [weak self] in
            self?.hidePanel()
        }, onSettings: { [weak self] in
            guard let self else { return }
            self.hidePanel(completion: { self.openQuickSettings() })
        }, onAirDrop: { [weak self] in
            guard let self else { return }
            self.hidePanel(completion: { self.shareCurrentText() })
        })
        showPanel(root)
    }

    /// 在键区上覆盖一层 SwiftUI 面板（工具箱 / 边写边译），不弹 sheet
    private func showPanel<Content: View>(_ content: Content) {
        hidePanel()
        let host = UIHostingController(rootView: AnyView(content))
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
        panelHost = host
        mainStack.isHidden = true
        floatingBar.isHidden = true
    }

    private func hidePanel(completion: (() -> Void)? = nil) {
        guard let host = panelHost else {
            completion?()
            return
        }
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
        panelHost = nil
        mainStack.isHidden = false
        floatingBar.isHidden = !config.floatingBar
        completion?()
    }

    /// 隔空传送：把输入框内容或剪贴板文字交给系统分享面板
    private func shareCurrentText() {
        let text = contextBefore.isEmpty ? (UIPasteboard.general.string ?? "") : contextBefore
        let payload = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !payload.isEmpty else {
            toast("输入框和剪贴板都是空的，先输入或复制一段文字")
            return
        }
        let vc = UIActivityViewController(activityItems: [payload], applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = view
        vc.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX,
                                                             y: view.bounds.maxY - 60,
                                                             width: 1, height: 1)
        present(vc, animated: true)
    }

    /// 边写边译：在键盘顶部插入一条翻译栏，键区保留，可以边打字边看译文
    private func openTranslatePanel() {
        if translateHost != nil {
            closeTranslatePanel()
            return
        }
        let seed = contextBefore
        let root = TranslatePanel(sourceText: seed, onInsert: { [weak self] text in
            guard let self else { return }
            self.insertConverted(text)
        }, onClose: { [weak self] in
            self?.closeTranslatePanel()
        })
        let host = UIHostingController(rootView: AnyView(root))
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear
        addChild(host)
        mainStack.insertArrangedSubview(host.view, at: 0)
        host.view.heightAnchor.constraint(equalToConstant: 156).isActive = true
        host.didMove(toParent: self)
        translateHost = host
        mainStack.setCustomSpacing(0, after: host.view)
        translateStripHeight = 156
        updateHeight()
    }

    private func closeTranslatePanel() {
        guard let host = translateHost else { return }
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
        translateHost = nil
        translateStripHeight = 0
        updateHeight()
    }

    private func perform(_ action: ToolboxAction) {
        switch action {
        case .voice:
            toggleDictation()

        case .emoji:
            showEmoji()

        case .layout:
            openKeyboardSwitcher()

        case .toolbar:
            openQuickSettings()

        case .clipboard:
            openClipboard()

        case .phrases:
            presentSheet(PhrasesView { [weak self] text in
                self?.insertConverted(text)
            })

        case .handwriting:
            presentSheet(HandwritingView { [weak self] text in
                self?.insertConverted(text)
            })

        case .recorder:
            toggleDictation()
            toast("AI 录音笔：说话内容直接上屏，再点一次麦克风结束")

        case .translate:
            openTranslatePanel()

        case .poster:
            presentSheet(PosterView(initialText: contextBefore))

        case .fontFilter:
            presentSheet(FontFilterView(initialText: contextBefore) { [weak self] text in
                self?.insertConverted(text)
            })

        case .adjust:
            presentSheet(KeyboardAdjustView { [weak self] updated in
                self?.config = updated
                self?.renderAll()
            })

        case .clean:
            presentSheet(TextCleanView(initialText: contextBefore) { [weak self] text in
                self?.insertConverted(text)
            })

        case .expressive:
            presentSheet(ExpressiveView { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            })

        case .askAI:
            presentSheet(AskAIView { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            }, height: 520)

        case .traditional:
            config.traditional.toggle()
            Theme.save(config)
            toast(config.traditional ? "已切换为繁体输出" : "已切换为简体输出")

        case .oneHand:
            config.oneHand = (config.oneHand + 1) % 3
            Theme.save(config)
            applyOneHand()
            let name = config.oneHand == 1 ? "左手" : (config.oneHand == 2 ? "右手" : "关闭")
            toast("单手模式：\(name)")

        case .miniProgram:
            toast("小程序需要微信客户端联动，键盘里可用「剪贴板」跨 App 粘贴")
        }
    }

    /// 键盘切换面板（工具条键盘图标）
    private func openKeyboardSwitcher() {
        let root = KeyboardSwitcherView(
            onSelect: { [weak self] m in
                guard let self else { return }
                self.config.layoutMode = m
                Theme.save(self.config)
                self.composing = ""
                self.associationList = []
                self.rebuildKeys()
                self.renderCandidates()
                self.updateHeight()
            },
            onManage: { [weak self] in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    self?.openQuickSettings()
                }
            },
            onUnavailable: { [weak self] msg in
                self?.toast(msg)
            }
        )
        let host = UIHostingController(rootView: root)
        host.modalPresentationStyle = .pageSheet
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium()]
            sheet.prefersGrabberVisible = true
        }
        present(host, animated: true)
    }

    private func chooseLayout() {
        let sheet = UIAlertController(title: "键盘选择", message: nil, preferredStyle: .actionSheet)
        for m in Theme.LayoutMode.allCases {
            sheet.addAction(UIAlertAction(title: m.title, style: .default) { [weak self] _ in
                guard let self else { return }
                self.config.layoutMode = m
                Theme.save(self.config)
                self.rebuildKeys()
                self.renderCandidates()
                self.updateHeight()
            })
        }
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: 40, width: 1, height: 1)
        }
        present(sheet, animated: true)
    }

    private func presentSheet<V: View>(_ content: V, height: CGFloat? = nil) {
        let host = UIHostingController(rootView: content)
        host.modalPresentationStyle = .pageSheet
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(host, animated: true)
    }

    /// 输入框里已有的前文（工具页的默认文本）
    private var contextBefore: String {
        textDocumentProxy.documentContextBeforeInput ?? ""
    }

    /// 按「繁体输入」开关转换后插入
    private func insertConverted(_ text: String) {
        let converted = ChineseConverter.convert(text, traditional: config.traditional)
        textDocumentProxy.insertText((needsSpaceBefore(converted) ? " " : "") + converted)
    }

    /// 智能加空格：前面是英文/数字、这次上屏中文时补一个空格
    private func needsSpaceBefore(_ text: String) -> Bool {
        guard config.smartSpace, let first = text.first else { return false }
        guard let before = textDocumentProxy.documentContextBeforeInput, let last = before.last else { return false }
        let lastIsASCII = last.isASCII && (last.isLetter || last.isNumber)
        let firstIsCJK = first.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
        return lastIsASCII && firstIsCJK
    }

    private func isEmojiOnly(_ text: String) -> Bool {
        !text.isEmpty && text.allSatisfy { !$0.isLetter && !$0.isNumber && !$0.isWhitespace }
    }

    private static let quickEmojis = ["😀", "😂", "🥰", "👍", "👏", "🎉", "❤️", "😭"]

    private func toast(_ text: String) { setDictationHint(text) }

    private func openQuickSettings() {
        let root = QuickSettingsView(config: config) { [weak self] updated in
            guard let self else { return }
            self.config = updated
            self.renderAll()
        }
        let host = UIHostingController(rootView: root)
        host.modalPresentationStyle = .pageSheet
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(host, animated: true)
    }

    // MARK: - 无跳转语音

    private func wireCapture() {
        capture.onReady = { }
        capture.onStarted = { [weak self] in self?.setDictationHint("正在聆听…") }
        capture.onAudio = { [weak self] data, _ in self?.appendAudio(data) }
        capture.onEnded = { [weak self] reason in self?.captureEnded(reason) }
        capture.attach(to: view)
    }

    /// 麦克风是否已授权。
    /// iOS 17 起键盘扩展内可用 `AVAudioApplication` 查询；iOS 16 及更早没有扩展可用的查询接口，
    /// 这里乐观放行，由 WebKit 采集时真正触发系统权限流程。
    private var micPermissionGranted: Bool {
        if #available(iOS 17.0, *) {
            return AVAudioApplication.shared.recordPermission == .granted
        }
        return true
    }

    private func toggleDictation() {
        isDictating ? stopDictation() : startDictation()
    }

    private func startDictation() {
        guard hasFullAccess else {
            setDictationHint("请开启「允许完全访问」")
            return
        }
        guard micPermissionGranted else {
            setDictationHint("请先在 App 内授权麦克风")
            return
        }
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            setDictationHint("请先在 App 内授权语音识别")
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            setDictationHint("语音识别暂不可用")
            return
        }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = config.autoPunctuation
        speechRequest = req
        insertedPartial = ""
        speechTask = recognizer.recognitionTask(with: req) { [weak self] result, error in
            DispatchQueue.main.async { self?.handleSpeech(result, error) }
        }
        capture.start()
        isDictating = true
        topBar.configure(theme: config, dictating: true, english: english, traits: traitCollection)
        playFeedback()
    }

    private func stopDictation() {
        isDictating = false
        capture.stop()
        topBar.configure(theme: config, dictating: false, english: english, traits: traitCollection)
    }

    /// 语音状态没有独立文案位，这里用轻提示（不遮键盘）
    private func setDictationHint(_ text: String) {
        let toast = UILabel()
        toast.text = text
        toast.font = .systemFont(ofSize: 12, weight: .medium)
        toast.textColor = .white
        toast.textAlignment = .center
        toast.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        toast.layer.cornerRadius = 12
        toast.layer.cornerCurve = .continuous
        toast.clipsToBounds = true
        toast.alpha = 0
        toast.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toast)
        NSLayoutConstraint.activate([
            toast.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toast.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            toast.heightAnchor.constraint(equalToConstant: 30),
            toast.widthAnchor.constraint(greaterThanOrEqualToConstant: 140),
        ])
        UIView.animate(withDuration: 0.2) { toast.alpha = 1 }
        UIView.animate(withDuration: 0.3, delay: 1.6) {
            toast.alpha = 0
        } completion: { _ in
            toast.removeFromSuperview()
        }
    }

    private func captureEnded(_ reason: String) {
        speechRequest?.endAudio()
        isDictating = false
        topBar.configure(theme: config, dictating: false, english: english, traits: traitCollection)
        if reason != "stopped" && reason != "ended" { setDictationHint(reason) }
        if config.releaseSend && !insertedPartial.isEmpty {
            textDocumentProxy.insertText("\n")
            insertedPartial = ""
        }
    }

    /// 长按空格：按住说话，松手结束（可在设置中开启）
    @objc private func spaceLongPressed(_ g: UILongPressGestureRecognizer) {
        switch g.state {
        case .began:
            spaceLongFired = true
            if !isDictating { startDictation() }
        case .ended, .cancelled:
            if isDictating { stopDictation() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.spaceLongFired = false
            }
        default:
            break
        }
    }

    private func appendAudio(_ data: Data) {
        let frames = AVAudioFrameCount(data.count / 2)
        guard frames > 0, let req = speechRequest,
              let buffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frames) else { return }
        buffer.frameLength = frames
        data.withUnsafeBytes { raw in
            buffer.int16ChannelData![0].update(from: raw.bindMemory(to: Int16.self).baseAddress!, count: Int(frames))
        }
        req.append(buffer)
    }

    private func handleSpeech(_ result: SFSpeechRecognitionResult?, _ error: Error?) {
        if let result {
            replacePartial(result.bestTranscription.formattedString)
        } else if let error {
            log.error("speech: \(error.localizedDescription)")
        }
    }

    /// 流式结果只替换变化的后缀，减少输入框闪烁
    private func replacePartial(_ text: String) {
        guard text != insertedPartial else { return }
        let common = zip(insertedPartial, text).prefix { $0 == $1 }.count
        for _ in 0..<(insertedPartial.count - common) { textDocumentProxy.deleteBackward() }
        textDocumentProxy.insertText(String(text.dropFirst(common)))
        insertedPartial = text
    }
}

// MARK: - 背景渐变视图

final class BackdropView: UIView {
    private let gradient = CAGradientLayer()
    private let blurGlass = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradient)
        blurGlass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(blurGlass)
        NSLayoutConstraint.activate([
            blurGlass.leadingAnchor.constraint(equalTo: leadingAnchor),
            blurGlass.trailingAnchor.constraint(equalTo: trailingAnchor),
            blurGlass.topAnchor.constraint(equalTo: topAnchor),
            blurGlass.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        alpha = 0.98
    }
    required init?(coder: NSCoder) { fatalError() }

    func updateGradient(style: Theme.BackgroundStyle, traits: UITraitCollection) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        gradient.colors = Theme.backdrop(for: style, traits: traits)
        gradient.frame = bounds
        CATransaction.commit()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        gradient.frame = bounds
        CATransaction.commit()
    }
}
