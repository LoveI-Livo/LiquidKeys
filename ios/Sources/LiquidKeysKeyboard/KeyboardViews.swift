import UIKit

// MARK: - 顶部工具条（玻璃）

final class TopBarView: UIView {
    var onMic: (() -> Void)?
    var onFeedback: (() -> Void)?
    var onGlobe: (() -> Void)?
    var onSettings: (() -> Void)?

    private let glass = LiquidGlassView()
    private let micButton = UIButton(type: .system)
    private let feedbackButton = UIButton(type: .system)
    private let globeButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let statusLabel = UILabel()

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

        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.tintColor = .secondaryLabel
        globeButton.addTarget(self, action: #selector(globeTapped), for: .touchUpInside)

        micButton.setImage(UIImage(systemName: "mic.fill"), for: .normal)
        micButton.addTarget(self, action: #selector(micTapped), for: .touchUpInside)

        feedbackButton.setImage(UIImage(systemName: "exclamationmark.bubble"), for: .normal)
        feedbackButton.tintColor = .secondaryLabel
        feedbackButton.addTarget(self, action: #selector(feedbackTapped), for: .touchUpInside)

        settingsButton.setImage(UIImage(systemName: "gearshape.fill"), for: .normal)
        settingsButton.tintColor = .secondaryLabel
        settingsButton.addTarget(self, action: #selector(settingsTapped), for: .touchUpInside)

        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.isHidden = true

        let stack = UIStackView(arrangedSubviews: [globeButton, statusLabel, feedbackButton])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            globeButton.widthAnchor.constraint(equalToConstant: 26),
            feedbackButton.widthAnchor.constraint(equalToConstant: 26),
        ])
        heightAnchor.constraint(equalToConstant: 32).isActive = true
    }

    func configure(theme: Theme.Config, dictating: Bool) {
        glass.apply(blurIntensity: 0.55, tint: nil, cornerRadius: 11, traits: traitCollection)
        micButton.tintColor = dictating ? .systemRed : theme.tint
        micButton.setImage(UIImage(systemName: dictating ? "stop.circle.fill" : "mic.fill"), for: .normal)
        feedbackButton.tintColor = theme.tint.withAlphaComponent(0.9)
        globeButton.isHidden = false
    }

    func setMicEnabled(_ enabled: Bool) { micButton.isEnabled = enabled }
    func setDictationStatus(_ text: String?) {
        statusLabel.text = text
        statusLabel.isHidden = (text == nil)
    }

    @objc private func micTapped() { onMic?() }
    @objc private func feedbackTapped() { onFeedback?() }
    @objc private func globeTapped() { onGlobe?() }
    @objc private func settingsTapped() { onSettings?() }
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
            b.setImage(UIImage(systemName: symbol), for: .normal)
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

        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.16
        layer.shadowRadius = 12
        layer.shadowOffset = CGSize(width: 0, height: 4)
    }

    func configure(theme: Theme.Config, dictating: Bool) {
        glass.apply(blurIntensity: 0.62, tint: nil, cornerRadius: 22, traits: traitCollection)
        micButton.isHidden = !theme.barMic
        emojiButton.isHidden = !theme.barEmoji
        clipButton.isHidden = !theme.barClipboard
        collapseButton.isHidden = !theme.barCollapse
        settingsButton.isHidden = !theme.barSettings
        micButton.tintColor = dictating ? .systemRed : theme.tint
        micButton.setImage(UIImage(systemName: dictating ? "stop.circle.fill" : "mic.fill"), for: .normal)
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

// MARK: - 候选栏（玻璃）

final class CandidatesView: UIView {
    var onPick: ((String) -> Void)?
    var onPickPinyin: ((String) -> Void)?

    private let glass = LiquidGlassView()
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private let pinyinLabel = UILabel()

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
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 40),
            pinyinLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            pinyinLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            pinyinLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 90),
            scroll.leadingAnchor.constraint(equalTo: pinyinLabel.trailingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
        ])
    }

    func setPinyin(_ pinyin: String, candidates: [String], theme: Theme.Config, traits: UITraitCollection) {
        glass.apply(blurIntensity: 0.55, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.text = pinyin
        pinyinLabel.isHidden = false
        rebuild(candidates.isEmpty ? ["…"] : candidates, theme: theme, isCandidate: true, fontSize: theme.candidateFontSize)
    }

    func setIdle(emoji: [String], theme: Theme.Config, traits: UITraitCollection, onPick: @escaping (String) -> Void) {
        glass.apply(blurIntensity: 0.55, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.isHidden = true
        self.onPick = onPick
        rebuild(emoji, theme: theme, isCandidate: false, fontSize: theme.candidateFontSize)
    }

    private func rebuild(_ items: [String], theme: Theme.Config, isCandidate: Bool, fontSize: CGFloat) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, item) in items.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: isCandidate ? fontSize : 20)
            b.tintColor = Theme.primaryText(for: traitCollection)
            b.setTitleColor(Theme.primaryText(for: traitCollection), for: .normal)
            if isCandidate && index == 0 {
                b.setTitleColor(theme.tint, for: .normal)
                b.titleLabel?.font = .systemFont(ofSize: fontSize + 1, weight: .semibold)
            }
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

// MARK: - 按键视图（液态玻璃 + 气泡）

final class KeyButton: UIControl {
    let key: KeyModel
    var widthRatio: CGFloat = 1
    var onTap: (() -> Void)?

    private let glass = LiquidGlassView()
    private let label = UILabel()
    private let subLabel = UILabel()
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
        label.textColor = Theme.primaryText(for: traits)

        if let sub = key.secondaryLabel, !sub.isEmpty {
            label.font = .systemFont(ofSize: 20, weight: .regular)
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
                                       : .systemFont(ofSize: 22, weight: .regular)
            if key.kind == .space { label.font = .systemFont(ofSize: 13, weight: .medium) }
            addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: centerXAnchor),
                label.centerYAnchor.constraint(equalTo: centerYAnchor),
                label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
                label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2),
            ])
        }

        glass.apply(blurIntensity: key.isSpecial ? 0.5 : theme.blurIntensity,
                    tint: nil,
                    cornerRadius: key.isSpecial ? theme.cornerRadius + 2 : theme.cornerRadius,
                    traits: traits)

        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        addTarget(self, action: #selector(pressDown), for: .touchDown)
        addTarget(self, action: #selector(pressUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        if key.kind == .delete {
            let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
            lp.minimumPressDuration = 0.35
            addGestureRecognizer(lp)
        }
    }

    @objc private func tapped() { onTap?() }

    @objc private func pressDown() {
        guard theme.keyBubble, key.kind == .character, key.label.count == 1,
              let window = self.window else { return }
        if let old = bubbleView { old.removeFromSuperview() }
        let frame = convert(bounds, to: window)
        let bubble = UIView(frame: CGRect(x: frame.minX - 3,
                                          y: frame.minY - frame.height * 1.05,
                                          width: frame.width + 6,
                                          height: frame.height * 1.02))
        bubble.backgroundColor = traitCollection.userInterfaceStyle == .dark
            ? UIColor(white: 0.30, alpha: 1)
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
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.94, y: 0.94) : .identity
                self.alpha = self.isHighlighted ? 0.85 : 1
            }
        }
    }
}
