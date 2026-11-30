import UIKit

// MARK: - 顶部工具栏（玻璃）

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

        let stack = UIStackView(arrangedSubviews: [globeButton, statusLabel, micButton, settingsButton, feedbackButton])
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
            micButton.widthAnchor.constraint(equalToConstant: 26),
            settingsButton.widthAnchor.constraint(equalToConstant: 26),
            feedbackButton.widthAnchor.constraint(equalToConstant: 26),
        ])
        heightAnchor.constraint(equalToConstant: 34).isActive = true
    }

    func configure(theme: Theme.Config, dictating: Bool) {
        glass.apply(blurIntensity: 0.55, tint: nil, cornerRadius: 11, traits: traitCollection)
        micButton.tintColor = dictating ? .systemRed : theme.tint
        micButton.setImage(UIImage(systemName: dictating ? "stop.circle.fill" : "mic.fill"), for: .normal)
        feedbackButton.tintColor = theme.tint.withAlphaComponent(0.9)
        globeButton.isHidden = false
        settingsButton.tintColor = theme.tint.withAlphaComponent(0.9)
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
            heightAnchor.constraint(equalToConstant: 38),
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
        rebuild(candidates.isEmpty ? ["…"] : candidates, theme: theme, isCandidate: true)
    }

    func setIdle(emoji: [String], theme: Theme.Config, traits: UITraitCollection, onPick: @escaping (String) -> Void) {
        glass.apply(blurIntensity: 0.55, tint: nil, cornerRadius: 10, traits: traits)
        pinyinLabel.isHidden = true
        self.onPick = onPick
        rebuild(emoji, theme: theme, isCandidate: false)
    }

    private func rebuild(_ items: [String], theme: Theme.Config, isCandidate: Bool) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in items {
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: isCandidate ? 18 : 20, weight: isCandidate ? .regular : .regular)
            b.tintColor = Theme.primaryText(for: traitCollection)
            b.setTitleColor(Theme.primaryText(for: traitCollection), for: .normal)
            if isCandidate && item == items.first {
                b.setTitleColor(theme.tint, for: .normal)
                b.titleLabel?.font = .systemFont(ofSize: 19, weight: .semibold)
            }
            let text = item
            b.addAction(UIAction { [weak self] _ in
                if isCandidate { self?.onPick?(text) } else { self?.onPick?(text) }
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
