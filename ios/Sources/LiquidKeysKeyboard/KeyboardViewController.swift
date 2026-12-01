import AVFoundation
import OSLog
import Speech
import UIKit
import SwiftUI

private let log = Logger(subsystem: "com.liquidkeys.keyboard", category: "keyboard")

/// LiquidKeys 键盘主控制器。
/// 视觉：全套液态玻璃（背景渐变 + 玻璃键 + 玻璃候选栏 + 玻璃反馈面板）。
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
    private var barHeightConstraint: NSLayoutConstraint?
    private var stackBottomToBar: NSLayoutConstraint?
    private var stackBottomToView: NSLayoutConstraint?

    // 状态
    private var page: KeyboardPage = KeyboardLayout.letters(shifted: false, capsLock: false)
    private var mode: Mode = .letters
    private var shifted = false
    private var capsLock = false
    private var composing = ""            // 当前拼音串
    private var candidateList: [String] = []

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

    private var keyHeightConstraint: NSLayoutConstraint?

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
        let rows = 4 + (config.layoutMode == .qwerty && config.showNumberRow ? 1 : 0)
        let keyH = CGFloat(config.keyHeight * (isLandscape ? 0.86 : 1))
        let barH: CGFloat = config.floatingBar ? 48 : 0
        let h = keyH * CGFloat(rows) + CGFloat(rows - 1) * 8 + 32 + 40 + barH + 26
        keyHeightConstraint?.constant = max(216, h)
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

        let stack = UIStackView(arrangedSubviews: [topBar, candidatesView, keysContainer])
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        let hc = view.heightAnchor.constraint(equalToConstant: 260)
        hc.priority = .defaultHigh
        hc.isActive = true
        keyHeightConstraint = hc

        floatingBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(floatingBar)
        let bh = floatingBar.heightAnchor.constraint(equalToConstant: 46)
        barHeightConstraint = bh
        NSLayoutConstraint.activate([
            floatingBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            floatingBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            floatingBar.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            bh,
        ])

        NSLayoutConstraint.activate([
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: floatingBar.topAnchor, constant: -6),
        ])

        topBar.onMic = { [weak self] in self?.toggleDictation() }
        topBar.onFeedback = { [weak self] in self?.openFeedback() }
        topBar.onGlobe = { [weak self] in self?.advanceToNextInputMode() }
        topBar.onSettings = { [weak self] in self?.openQuickSettings() }
        candidatesView.onPick = { [weak self] word in self?.commitCandidate(word) }
        candidatesView.onPickPinyin = { [weak self] text in self?.commitRaw(text) }

        floatingBar.onMic = { [weak self] in self?.toggleDictation() }
        floatingBar.onEmoji = { [weak self] in self?.showEmoji() }
        floatingBar.onClipboard = { [weak self] in self?.openClipboard() }
        floatingBar.onCollapse = { [weak self] in self?.dismissKeyboard() }
        floatingBar.onSettings = { [weak self] in self?.openQuickSettings() }
    }

    private func renderAll() {
        backgroundView.updateGradient(style: config.backgroundStyle, traits: traitCollection)
        topBar.configure(theme: config, dictating: isDictating)
        floatingBar.configure(theme: config, dictating: isDictating)
        floatingBar.isHidden = !config.floatingBar
        barHeightConstraint?.constant = config.floatingBar ? 46 : 0
        rebuildKeys()
        renderCandidates()
    }

    // MARK: - 键盘渲染

    private func rebuildKeys() {
        keysContainer.subviews.forEach { $0.removeFromSuperview() }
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
            let total = row.reduce(0) { $0 + $1.width }
            var prev: UIView?
            for key in row {
                let button = KeyButton(key: key, theme: config, traits: traitCollection)
                button.onTap = { [weak self] in self?.handle(key) }
                rowStack.addArrangedSubview(button)
                let w = button.widthAnchor.constraint(equalTo: rowStack.widthAnchor,
                                                      multiplier: key.width / max(total, 0.001))
                // 用宽度比例约束
                let ratio = key.width / total
                w.isActive = false
                button.widthRatio = ratio
                _ = prev
                prev = button
                rowStack.setCustomSpacing(6, after: button)
            }
            // 重新用比例约束
            layoutRow(rowStack, row: row)
            rowsStack.addArrangedSubview(rowStack)
        }
    }

    private func layoutRow(_ rowStack: UIStackView, row: [KeyModel]) {
        let total = row.reduce(0) { $0 + $1.width }
        for (i, sub) in rowStack.arrangedSubviews.enumerated() {
            let ratio = row[i].width / total
            let c = sub.widthAnchor.constraint(equalTo: rowStack.widthAnchor,
                                               multiplier: ratio, constant: -6*(CGFloat(row.count-1)/CGFloat(row.count)))
            c.priority = .defaultHigh
            c.isActive = true
        }
    }

    private func currentPage() -> KeyboardPage {
        switch mode {
        case .letters:
            if config.layoutMode == .nine {
                return KeyboardLayout.nine()
            }
            return KeyboardLayout.letters(shifted: shifted, capsLock: capsLock, showNumberRow: config.showNumberRow)
        case .numbers: return KeyboardLayout.numbers()
        case .symbols: return KeyboardLayout.symbols()
        }
    }

    // MARK: - 按键处理

    private func handle(_ key: KeyModel) {
        switch key.kind {
        case .character:
            playFeedback()
            if mode == .letters {
                composing += key.label.lowercased()
                refreshCandidates()
                if candidateList.isEmpty && composing.count >= 10 {
                    commitRaw(composing)
                }
            } else {
                textDocumentProxy.insertText(key.label)
            }
            if shifted && !capsLock { shifted = false; rebuildKeys() }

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
            if !composing.isEmpty {
                if let first = candidateList.first { commitCandidate(first) }
                else { commitRaw(displayComposing) }
            } else {
                textDocumentProxy.insertText(" ")
            }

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
        case .feedback:
            openFeedback()
        }
    }

    private func commitCandidate(_ word: String) {
        guard !word.isEmpty else { return }
        textDocumentProxy.insertText(word)
        resetComposing()
        playFeedback()
    }

    private func commitRaw(_ text: String) {
        textDocumentProxy.insertText(text)
        resetComposing()
    }

    private func resetComposing() {
        composing = ""
        candidateList = []
        renderCandidates()
    }

    private func renderCandidates() {
        if !composing.isEmpty {
            candidatesView.setPinyin(composing, candidates: candidateList, theme: config, traits: traitCollection)
        } else {
            candidatesView.setIdle(emoji: KeyboardLayout.emojiQuickRow, theme: config, traits: traitCollection) { [weak self] e in
                self?.textDocumentProxy.insertText(e)
                self?.playFeedback()
            }
        }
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
            renderCandidates()
            return
        }
        switch config.layoutMode {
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
        renderCandidates()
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
        let root = ClipboardView { [weak self] text in
            self?.textDocumentProxy.insertText(text)
        }
        let host = UIHostingController(rootView: root)
        host.modalPresentationStyle = .pageSheet
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(host, animated: true)
    }

    // MARK: - 反馈 / 触感

    private func playFeedback() {
        UIDevice.current.playInputClick()
        if config.haptic {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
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

    // MARK: - 反馈面板

    private func openFeedback() {
        let vc = FeedbackViewController(theme: config)
        vc.modalPresentationStyle = .pageSheet
        if let sheet = vc.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        present(vc, animated: true)
    }

    // MARK: - 无跳转语音

    private func wireCapture() {
        capture.onReady = { [weak self] in self?.topBar.setMicEnabled(true) }
        capture.onStarted = { [weak self] in self?.topBar.setDictationStatus("正在聆听…") }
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
            topBar.setDictationStatus("请在设置中开启「允许完全访问」")
            return
        }
        guard micPermissionGranted else {
            topBar.setDictationStatus("请先在主 App 授权麦克风")
            return
        }
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            topBar.setDictationStatus("请先在主 App 授权语音识别")
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            topBar.setDictationStatus("语音识别暂不可用")
            return
        }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = true
        speechRequest = req
        insertedPartial = ""
        speechTask = recognizer.recognitionTask(with: req) { [weak self] result, error in
            DispatchQueue.main.async { self?.handleSpeech(result, error) }
        }
        capture.start()
        isDictating = true
        topBar.configure(theme: config, dictating: true)
        topBar.setDictationStatus("启动麦克风…")
        playFeedback()
    }

    private func stopDictation() {
        isDictating = false
        capture.stop()
        topBar.configure(theme: config, dictating: false)
        topBar.setDictationStatus(nil)
    }

    private func captureEnded(_ reason: String) {
        speechRequest?.endAudio()
        isDictating = false
        topBar.configure(theme: config, dictating: false)
        if reason != "stopped" { topBar.setDictationStatus(reason) }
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
            if !isDictating { topBar.setDictationStatus("完成") }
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

// MARK: - 按键视图（液态玻璃）

final class KeyButton: UIControl {
    let key: KeyModel
    var widthRatio: CGFloat = 1
    var onTap: (() -> Void)?
    private let glass = LiquidGlassView()
    private let label = UILabel()
    private var theme: Theme.Config
    private var traits: UITraitCollection

    init(key: KeyModel, theme: Theme.Config, traits: UITraitCollection) {
        self.key = key
        self.theme = theme
        self.traits = traits
        super.init(frame: .zero)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        glass.translatesAutoresizingMaskIntoConstraints = false
        glass.isUserInteractionEnabled = false
        addSubview(glass)
        NSLayoutConstraint.activate([
            glass.leadingAnchor.constraint(equalTo: leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .center
        label.isUserInteractionEnabled = false
        label.text = key.label
        label.font = key.isSpecial ? .systemFont(ofSize: 15, weight: .medium)
                                   : .systemFont(ofSize: 22, weight: .regular)
        label.textColor = Theme.primaryText(for: traits)
        if key.kind == .space { label.font = .systemFont(ofSize: 13, weight: .medium) }
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2),
        ])

        glass.apply(blurIntensity: key.isSpecial ? 0.5 : theme.blurIntensity,
                    tint: key.isSpecial ? nil : nil,
                    cornerRadius: key.isSpecial ? theme.cornerRadius + 2 : theme.cornerRadius,
                    traits: traits)

        addTarget(self, action: #selector(tapped), for: .touchUpInside)

        // 长按删除连发
        if key.kind == .delete {
            let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
            lp.minimumPressDuration = 0.35
            addGestureRecognizer(lp)
        }
    }

    @objc private func tapped() {
        onTap?()
    }

    @objc private func deleteLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        onTap?()   // 触发一次删除；持续删除由控制器侧的定时处理可选扩展
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.08) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.94, y: 0.94) : .identity
                self.alpha = self.isHighlighted ? 0.85 : 1
            }
        }
    }
}
