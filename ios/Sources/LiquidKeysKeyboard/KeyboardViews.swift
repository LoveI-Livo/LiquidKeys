import UIKit

// MARK: - 顶部工具条（简洁胶囊样式）
//
// 结构对齐微信输入法：左侧圆形品牌键 · 中间语音输入胶囊 · 右侧中英 / 布局 / 剪贴板三个圆键。
// 去掉了反馈入口，整体只保留高频操作。

final class TopBarView: UIView {
    var onBrand: (() -> Void)?
    var onMic: (() -> Void)?
    var onLanguage: (() -> Void)?
    var onLayout: (() -> Void)?
    var onClipboard: (() -> Void)?

    private let brandButton = UIButton(type: .system)
    private let voiceButton = UIButton(type: .system)
    private let langButton = UIButton(type: .system)
    private let layoutButton = UIButton(type: .system)
    private let clipButton = UIButton(type: .system)

    private var theme: Theme.Config = Theme.Config()
    private var traits: UITraitCollection = UITraitCollection.current

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 46).isActive = true

        let circles = [brandButton, langButton, layoutButton, clipButton]
        for b in circles {
            b.translatesAutoresizingMaskIntoConstraints = false
            b.layer.cornerRadius = 20
            b.layer.cornerCurve = .continuous
            b.widthAnchor.constraint(equalToConstant: 40).isActive = true
            b.heightAnchor.constraint(equalToConstant: 40).isActive = true
            b.imageView?.contentMode = .scaleAspectFit
            b.addTarget(self, action: #selector(touchUp), for: .touchUpInside)
        }
        brandButton.addTarget(self, action: #selector(brandTapped), for: .touchUpInside)
        langButton.addTarget(self, action: #selector(langTapped), for: .touchUpInside)
        layoutButton.addTarget(self, action: #selector(layoutTapped), for: .touchUpInside)
        clipButton.addTarget(self, action: #selector(clipTapped), for: .touchUpInside)

        voiceButton.translatesAutoresizingMaskIntoConstraints = false
        voiceButton.layer.cornerRadius = 19
        voiceButton.layer.cornerCurve = .continuous
        voiceButton.heightAnchor.constraint(equalToConstant: 38).isActive = true
        voiceButton.addTarget(self, action: #selector(micTapped), for: .touchUpInside)
        voiceButton.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let stack = UIStackView(arrangedSubviews: [brandButton, voiceButton, langButton, layoutButton, clipButton])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            voiceButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
        ])
    }

    func configure(theme: Theme.Config, dictating: Bool, english: Bool, traits: UITraitCollection) {
        self.theme = theme
        self.traits = traits
        let dark = traits.userInterfaceStyle == .dark
        let chip = dark ? UIColor(white: 1, alpha: 0.13) : UIColor(white: 1, alpha: 0.92)
        let tint = theme.tint

        for b in [brandButton, langButton, layoutButton, clipButton] {
            b.backgroundColor = chip
        }
        brandButton.backgroundColor = tint.withAlphaComponent(dark ? 0.22 : 0.16)

        let icon = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        brandButton.setImage(UIImage(systemName: "keyboard.fill", withConfiguration: icon), for: .normal)
        brandButton.tintColor = tint

        langButton.setImage(UIImage(systemName: "character.bubble", withConfiguration: icon), for: .normal)
        langButton.tintColor = Theme.primaryText(for: traits)

        layoutButton.setImage(UIImage(systemName: "rectangle.grid.3x2", withConfiguration: icon), for: .normal)
        layoutButton.tintColor = Theme.primaryText(for: traits)

        clipButton.setImage(UIImage(systemName: "doc.on.clipboard", withConfiguration: icon), for: .normal)
        clipButton.tintColor = Theme.primaryText(for: traits)

        // 语音胶囊
        var cfg = UIButton.Configuration.plain()
        cfg.image = UIImage(systemName: dictating ? "stop.fill" : "mic.fill",
                            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium))
        cfg.title = dictating ? "正在聆听…" : "语音输入"
        cfg.imagePadding = 7
        cfg.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        cfg.baseForegroundColor = dictating ? .white : Theme.primaryText(for: traits)
        cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var out = incoming
            out.font = .systemFont(ofSize: 14, weight: .medium)
            return out
        }
        voiceButton.configuration = cfg
        voiceButton.backgroundColor = dictating ? UIColor.systemRed : chip
    }

    @objc private func touchUp() {}
    @objc private func brandTapped() { onBrand?() }
    @objc private func micTapped() { onMic?() }
    @objc private func langTapped() { onLanguage?() }
    @objc private func layoutTapped() { onLayout?() }
    @objc private func clipTapped() { onClipboard?() }
}

// MARK: - 悬浮底栏（液态玻璃胶囊）

final class FloatingBarView: UIView {
    var onMic: (() -> Void)?
    var onEmoji: (() -> Void)?
    var onClipboard: (() -> Void)?
    var onCollapse: (() -> Void)?
    var onSettings: (() -> Void)?

    private let glass = LiquidGlassView()
    private let stack = UIStackView()
    private let micButton = UIButton(type: .system)
    private let emojiButton = UIButton(type: .system)
    private let clipButton = UIButton(type: .system)
    private let collapseButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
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

        let buttons: [(UIButton, String, Selector)] = [
            (micButton, "mic.fill", #selector(micTapped)),
            (emojiButton, "face.smiling", #selector(emojiTapped)),
            (clipButton, "doc.on.clipboard", #selector(clipTapped)),
            (collapseButton, "keyboard.chevron.compact.down", #selector(collapseTapped)),
            (settingsButton, "slider.horizontal.3", #selector(settingsTapped)),
        ]
        for (b, symbol, sel) in buttons {
            b.setImage(UIImage(systemName: symbol,
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)),
                       for: .normal)
            b.tintColor = .secondaryLabel
            b.addTarget(self, action: sel, for: .touchUpInside)
            b.widthAnchor.constraint(equalToConstant: 30).isActive = true
            b.heightAnchor.constraint(equalToConstant: 30).isActive = true
            stack.addArrangedSubview(b)
        }

        stack.axis = .horizontal
        stack.distribution = .equalCentering
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    func configure(theme: Theme.Config, dictating: Bool) {
        glass.apply(blurIntensity: 0.58, tint: nil, cornerRadius: 20, traits: traitCollection)
        micButton.isHidden = !theme.barMic
        emojiButton.isHidden = !theme.barEmoji
        clipButton.isHidden = !theme.barClipboard
        collapseButton.isHidden = !theme.barCollapse
        settingsButton.isHidden = !theme.barSettings
        micButton.tintColor = dictating ? .systemRed : theme.tint
        micButton.setImage(UIImage(systemName: dictating ? "stop.circle.fill" : "mic.fill",
                                   withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)),
                           for: .normal)
        settingsButton.tintColor = theme.tint.withAlphaComponent(0.9)
        emojiButton.tintColor = theme.tint.withAlphaComponent(0.9)
        clipButton.tintColor = theme.tint.withAlphaComponent(0.9)
    }

    @objc private func micTapped() { onMic?() }
    @objc private func emojiTapped() { onEmoji?() }
    @objc private func clipTapped() { onClipboard?() }
    @objc private func collapseTapped() { onCollapse?() }
    @objc private func settingsTapped() { onSettings?() }
}

// MARK: - 候选栏（玻璃，仅在输入拼音时出现）

final class CandidatesView: UIView {
    var onPick: ((String) -> Void)?

    private let glass = LiquidGlassView()
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private let pinyinLabel = UILabel()
    private var heightConstraint: NSLayoutConstraint?

    /// 无候选时高度归零，键盘整体更简洁
    func setCollapsed(_ collapsed: Bool) {
        heightConstraint?.constant = collapsed ? 0 : 40
        isHidden = collapsed
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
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

        pinyinLabel.font = .systemFont(ofSize: 13, weight: .medium)
        pinyinLabel.textColor = .secondaryLabel
        pinyinLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pinyinLabel)

        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)

        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        let hc = heightAnchor.constraint(equalToConstant: 40)
        heightConstraint = hc

        NSLayoutConstraint.activate([
            hc,
            pinyinLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            pinyinLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            pinyinLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 90),
            scroll.leadingAnchor.constraint(equalTo: pinyinLabel.trailingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
        ])
        isHidden = true
    }

    func setPinyin(_ pinyin: String, candidates: [String], theme: Theme.Config,
                   traits: UITraitCollection, hidePinyin: Bool = false) {
        glass.apply(blurIntensity: 0.5, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.text = hidePinyin ? "" : pinyin
        pinyinLabel.isHidden = hidePinyin
        rebuild(candidates.isEmpty ? ["…"] : candidates, theme: theme, fontSize: theme.candidateFontSize)
        setCollapsed(false)
    }

    /// 输入后联想：只显示候选，不显示拼音串
    func setSuggestions(_ items: [String], theme: Theme.Config, traits: UITraitCollection) {
        glass.apply(blurIntensity: 0.5, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.text = ""
        pinyinLabel.isHidden = true
        rebuild(items, theme: theme, fontSize: theme.candidateFontSize)
        setCollapsed(false)
    }

    /// 候选栏空闲时的表情快捷条（对应「表情键」开关）
    func setEmojiRow(_ items: [String], theme: Theme.Config, traits: UITraitCollection) {
        glass.apply(blurIntensity: 0.5, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.text = ""
        pinyinLabel.isHidden = true
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in items {
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 19)
            b.addAction(UIAction { [weak self] _ in self?.onPick?(item) }, for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        setCollapsed(false)
    }

    private func rebuild(_ items: [String], theme: Theme.Config, fontSize: CGFloat) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, item) in items.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: index == 0 ? fontSize + 1 : fontSize,
                                             weight: index == 0 ? .semibold : .regular)
            b.setTitleColor(index == 0 ? theme.tint : Theme.primaryText(for: traitCollection), for: .normal)
            let text = item
            b.addAction(UIAction { [weak self] _ in
                self?.onPick?(text)
            }, for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
    }
}

// MARK: - Emoji 选择面板

final class EmojiPickerViewController: UIViewController {
    var onPick: ((String) -> Void)?
    private let emojis: [String] = {
        var arr = ["😀","😃","😄","😁","😆","😅","😂","🤣","😊","😇","🙂","🙃","😉","😌","😍","🥰","😘","😗","😙","😚","😋","😛","😝","😜","🤪","🤨","🧐","🤓","😎","🥳","😏","😒","😞","😔","😟","😕","🙁","😣","😖","😫","😩","🥺","😢","😭","😤","😠","😡","🤬","🤯","😳","🥵","🥶","😱","😨","😰","😥","😓","🤗","🤔","🤭","🤫","🤥","😶","😐","😑","😬","🙄","😯","😦","😧","😮","😲","🥱","😴","🤤","😪","😵","🤐","🥴","🤢","🤮","🤧","😷","🤒","🤕","🤑","🤠","😈","👿","👹","👺","🤡","💩","👻","💀","☠️","👽","🤖","🎃","😺","😸","😹","😻","😼","😽","🙀","😿","😾"]
        arr += ["👍","👎","👌","✌️","🤞","🤟","🤘","🤙","👈","👉","👆","👇","☝️","✋","🤚","🖐","🖖","👋","🤝","🙏","💪","🦾","🤳","💅","👏","🙌","👐","🤲"]
        arr += ["❤️","🧡","💛","💚","💙","💜","🖤","🤍","🤎","💔","❣️","💕","💞","💓","💗","💖","💘","💝","💟","✨","⭐️","🌟","💫","⚡️","🔥","💥","🎉","🎊","🎁","🎈","🎂","🍰","☕️","🍺","🍻","🍷"]
        return arr
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 42, height: 42)
        layout.minimumInteritemSpacing = 4
        layout.minimumLineSpacing = 8
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.backgroundColor = .clear
        cv.register(EmojiCell.self, forCellWithReuseIdentifier: "e")
        cv.dataSource = self
        cv.delegate = self
        cv.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cv)
        NSLayoutConstraint.activate([
            cv.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            cv.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            cv.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            cv.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}

extension EmojiPickerViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ cv: UICollectionView, numberOfItemsInSection s: Int) -> Int { emojis.count }
    func collectionView(_ cv: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: "e", for: ip) as! EmojiCell
        cell.label.text = emojis[ip.item]
        return cell
    }
    func collectionView(_ cv: UICollectionView, didSelectItemAt ip: IndexPath) {
        onPick?(emojis[ip.item])
        dismiss(animated: true)
    }
}

final class EmojiCell: UICollectionViewCell {
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = .systemFont(ofSize: 30)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - 按键视图（简洁实心键帽 / 可选液态玻璃 + 气泡 + 上滑数字）

final class KeyButton: UIControl {
    let key: KeyModel
    var widthRatio: CGFloat = 1
    var onTap: (() -> Void)?
    /// 上滑输入键帽左上角数字 / 字母组
    var onSwipeUp: ((String) -> Void)?

    private let glass = LiquidGlassView()
    private let label = UILabel()
    private let subLabel = UILabel()
    private let cornerLabel = UILabel()
    private var theme: Theme.Config
    private var traits: UITraitCollection
    private weak var bubbleView: UIView?

    init(key: KeyModel, theme: Theme.Config, traits: UITraitCollection) {
        self.key = key
        self.theme = theme
        self.traits = traits
        super.init(frame: .zero)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        layer.cornerCurve = .continuous

        glass.translatesAutoresizingMaskIntoConstraints = false
        glass.isUserInteractionEnabled = false
        glass.isHidden = theme.flatKeys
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
        label.textColor = Theme.primaryText(for: traits)

        cornerLabel.translatesAutoresizingMaskIntoConstraints = false
        cornerLabel.textAlignment = .left
        cornerLabel.isUserInteractionEnabled = false
        cornerLabel.font = .systemFont(ofSize: 10, weight: .regular)
        cornerLabel.textColor = UIColor.secondaryLabel
        cornerLabel.text = key.cornerLabel
        cornerLabel.isHidden = (key.cornerLabel == nil)
        addSubview(cornerLabel)

        if let sub = key.secondaryLabel, !sub.isEmpty {
            label.font = .systemFont(ofSize: 21, weight: .regular)
            subLabel.translatesAutoresizingMaskIntoConstraints = false
            subLabel.text = sub
            subLabel.textAlignment = .center
            subLabel.font = .systemFont(ofSize: 9, weight: .semibold)
            subLabel.textColor = UIColor.secondaryLabel
            subLabel.isUserInteractionEnabled = false
            addSubview(label)
            addSubview(subLabel)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: centerXAnchor),
                label.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -7),
                subLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
                subLabel.topAnchor.constraint(equalTo: label.bottomAnchor, constant: -2),
            ])
        } else {
            label.font = key.isSpecial ? .systemFont(ofSize: 15, weight: .medium)
                                       : .systemFont(ofSize: 23, weight: .regular)
            if key.kind == .space { label.font = .systemFont(ofSize: 13, weight: .medium) }
            addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: centerXAnchor),
                label.centerYAnchor.constraint(equalTo: centerYAnchor),
                label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
                label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2),
            ])
        }

        NSLayoutConstraint.activate([
            cornerLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 7),
            cornerLabel.topAnchor.constraint(equalTo: topAnchor, constant: 5),
        ])

        if !theme.flatKeys {
            glass.apply(blurIntensity: key.isSpecial ? 0.5 : theme.blurIntensity,
                        tint: nil,
                        cornerRadius: key.isSpecial ? theme.cornerRadius + 2 : theme.cornerRadius,
                        traits: traits)
        }

        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        addTarget(self, action: #selector(pressDown), for: .touchDown)
        addTarget(self, action: #selector(pressUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        if key.kind == .delete {
            let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
            lp.minimumPressDuration = 0.35
            addGestureRecognizer(lp)
        }
        if key.cornerLabel != nil || (key.secondaryLabel?.count ?? 0) > 1 {
            let up = UISwipeGestureRecognizer(target: self, action: #selector(swipedUp))
            up.direction = .up
            addGestureRecognizer(up)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let r = key.isSpecial ? theme.cornerRadius + 2 : theme.cornerRadius
        layer.cornerRadius = r
        if theme.flatKeys {
            layer.backgroundColor = (key.isSpecial
                ? Theme.flatSpecialFill(for: traits)
                : Theme.flatKeyFill(for: traits)).cgColor
        }
    }

    @objc private func tapped() { onTap?() }

    @objc private func swipedUp() {
        if let c = key.cornerLabel { onSwipeUp?(c) }
        else if let s = key.secondaryLabel { onSwipeUp?(s) }
    }

    @objc private func pressDown() {
        guard theme.keyBubble, key.kind == .character, !key.label.isEmpty, let window = self.window else { return }
        if let old = bubbleView { old.removeFromSuperview() }
        let frame = convert(bounds, to: window)
        let bubble = UIView(frame: CGRect(x: frame.minX - 3,
                                          y: frame.minY - frame.height * 1.05,
                                          width: frame.width + 6,
                                          height: frame.height * 1.02))
        bubble.backgroundColor = traitCollection.userInterfaceStyle == .dark
            ? UIColor(white: 0.36, alpha: 1)
            : UIColor(white: 1.0, alpha: 0.98)
        bubble.layer.cornerRadius = 10
        bubble.layer.cornerCurve = .continuous
        bubble.layer.shadowColor = UIColor.black.cgColor
        bubble.layer.shadowOpacity = 0.18
        bubble.layer.shadowRadius = 6
        bubble.layer.shadowOffset = CGSize(width: 0, height: 2)
        bubble.isUserInteractionEnabled = false

        let l = UILabel(frame: bubble.bounds)
        l.text = key.label
        l.textAlignment = .center
        l.font = .systemFont(ofSize: 28, weight: .regular)
        l.textColor = Theme.primaryText(for: traitCollection)
        bubble.addSubview(l)

        window.addSubview(bubble)
        bubbleView = bubble
    }

    @objc private func pressUp() {
        bubbleView?.removeFromSuperview()
        bubbleView = nil
    }

    @objc private func deleteLongPress(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        onTap?()
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.08) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
                self.alpha = self.isHighlighted ? 0.82 : 1
            }
        }
    }
}
