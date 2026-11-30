import UIKit

/// 反馈面板：玻璃卡片 + 星级评分 + 反馈类型 + 文本输入 + 提交。
/// 反馈内容写入 App Group 的 feedback 队列，主 App 打开时可查看/发送。
final class FeedbackViewController: UIViewController {

    private let theme: Theme.Config
    private var rating: Int = 5
    private var selectedType: String = "体验建议"
    private let types = ["体验建议", "功能缺失", "Bug 反馈", "界面问题", "其他"]

    private let scroll = UIScrollView()
    private let content = UIStackView()
    private let textView = UITextView()
    private let placeholder = UILabel()
    private let submitButton = UIButton(type: .system)
    private let ratingStack = UIStackView()
    private var typeButtons: [UIButton] = []

    init(theme: Theme.Config) {
        self.theme = theme
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        // 玻璃背景
        let glass = LiquidGlassView()
        glass.translatesAutoresizingMaskIntoConstraints = false
        glass.apply(blurIntensity: 0.9, tint: nil, cornerRadius: 0, traits: traitCollection)
        view.addSubview(glass)
        NSLayoutConstraint.activate([
            glass.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            glass.topAnchor.constraint(equalTo: view.topAnchor),
            glass.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
        ])

        content.axis = .vertical
        content.spacing = 16
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])

        buildContent()
    }

    private func sectionTitle(_ t: String) -> UILabel {
        let l = UILabel()
        l.text = t
        l.font = .systemFont(ofSize: 15, weight: .semibold)
        l.textColor = Theme.primaryText(for: traitCollection)
        return l
    }

    private func buildContent() {
        // 标题
        let title = UILabel()
        title.text = "意见反馈"
        title.font = .systemFont(ofSize: 24, weight: .bold)
        title.textColor = Theme.primaryText(for: traitCollection)
        content.addArrangedSubview(title)

        let sub = UILabel()
        sub.text = "你的反馈会帮助我们做得更好 ❤️"
        sub.font = .systemFont(ofSize: 13)
        sub.textColor = .secondaryLabel
        content.addArrangedSubview(sub)

        // 评分
        content.addArrangedSubview(sectionTitle("你有多喜欢 LiquidKeys？"))
        ratingStack.axis = .horizontal
        ratingStack.spacing = 10
        for i in 1...5 {
            let b = UIButton(type: .system)
            b.setImage(UIImage(systemName: i <= rating ? "star.fill" : "star"), for: .normal)
            b.tintColor = i <= rating ? .systemYellow : .tertiaryLabel
            b.tag = i
            b.addTarget(self, action: #selector(rateTapped(_:)), for: .touchUpInside)
            ratingStack.addArrangedSubview(b)
        }
        content.addArrangedSubview(ratingStack)

        // 类型
        content.addArrangedSubview(sectionTitle("反馈类型"))
        let typeWrap = UIStackView()
        typeWrap.axis = .vertical
        typeWrap.spacing = 8
        var currentRow: UIStackView!
        for (idx, t) in types.enumerated() {
            if idx % 2 == 0 {
                currentRow = UIStackView()
                currentRow.axis = .horizontal
                currentRow.spacing = 10
                currentRow.distribution = .fillEqually
                typeWrap.addArrangedSubview(currentRow)
            }
            let b = makeTypeButton(t)
            typeButtons.append(b)
            currentRow.addArrangedSubview(b)
            if idx == types.count - 1 && types.count % 2 == 1 {
                let spacer = UIView()
                currentRow.addArrangedSubview(spacer)
            }
        }
        content.addArrangedSubview(typeWrap)
        updateTypeButtons()

        // 文本
        content.addArrangedSubview(sectionTitle("详细描述"))
        let tvWrap = UIView()
        tvWrap.backgroundColor = UIColor(white: 1, alpha: 0.5)
        tvWrap.layer.cornerRadius = 12
        tvWrap.layer.cornerCurve = .continuous
        tvWrap.translatesAutoresizingMaskIntoConstraints = false
        tvWrap.heightAnchor.constraint(equalToConstant: 130).isActive = true
        textView.backgroundColor = .clear
        textView.font = .systemFont(ofSize: 15)
        textView.textColor = Theme.primaryText(for: traitCollection)
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.delegate = self
        tvWrap.addSubview(textView)
        NSLayoutConstraint.activate([
            textView.leadingAnchor.constraint(equalTo: tvWrap.leadingAnchor, constant: 10),
            textView.trailingAnchor.constraint(equalTo: tvWrap.trailingAnchor, constant: -10),
            textView.topAnchor.constraint(equalTo: tvWrap.topAnchor, constant: 8),
            textView.bottomAnchor.constraint(equalTo: tvWrap.bottomAnchor, constant: -8),
        ])
        placeholder.text = "请输入你的建议或遇到的问题…"
        placeholder.font = .systemFont(ofSize: 15)
        placeholder.textColor = .placeholderText
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        tvWrap.addSubview(placeholder)
        NSLayoutConstraint.activate([
            placeholder.leadingAnchor.constraint(equalTo: tvWrap.leadingAnchor, constant: 14),
            placeholder.topAnchor.constraint(equalTo: tvWrap.topAnchor, constant: 12),
        ])
        content.addArrangedSubview(tvWrap)

        // 提交
        submitButton.setTitle("提交反馈", for: .normal)
        submitButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        submitButton.setTitleColor(.white, for: .normal)
        submitButton.backgroundColor = theme.tint
        submitButton.layer.cornerRadius = 14
        submitButton.layer.cornerCurve = .continuous
        submitButton.translatesAutoresizingMaskIntoConstraints = false
        submitButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        submitButton.addTarget(self, action: #selector(submit), for: .touchUpInside)
        content.addArrangedSubview(submitButton)
    }

    private func makeTypeButton(_ t: String) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(t, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        b.layer.cornerRadius = 10
        b.layer.cornerCurve = .continuous
        b.heightAnchor.constraint(equalToConstant: 40).isActive = true
        b.addAction(UIAction { [weak self] _ in
            self?.selectedType = t
            self?.updateTypeButtons()
        }, for: .touchUpInside)
        return b
    }

    private func updateTypeButtons() {
        for b in typeButtons {
            let selected = b.title(for: .normal) == selectedType
            b.backgroundColor = selected ? theme.tint.withAlphaComponent(0.9) : UIColor(white: 1, alpha: 0.45)
            b.setTitleColor(selected ? .white : Theme.primaryText(for: traitCollection), for: .normal)
        }
    }

    @objc private func rateTapped(_ sender: UIButton) {
        rating = sender.tag
        for b in ratingStack.arrangedSubviews.compactMap({ $0 as? UIButton }) {
            b.setImage(UIImage(systemName: b.tag <= rating ? "star.fill" : "star"), for: .normal)
            b.tintColor = b.tag <= rating ? .systemYellow : .tertiaryLabel
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @objc private func submit() {
        let text = textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            shake(textView.superview)
            return
        }
        FeedbackStore.enqueue(.init(rating: rating, type: selectedType, text: text, date: Date()))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        submitButton.setTitle("已提交，感谢！✓", for: .normal)
        submitButton.isEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.dismiss(animated: true)
        }
    }

    private func shake(_ v: UIView?) {
        guard let v else { return }
        let anim = CAKeyframeAnimation(keyPath: "transform.translation.x")
        anim.values = [-8, 8, -6, 6, -3, 3, 0]
        anim.duration = 0.4
        v.layer.add(anim, forKey: "shake")
    }
}

extension FeedbackViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        placeholder.isHidden = !textView.text.isEmpty
    }
}

// MARK: - 反馈持久化（App Group）

struct FeedbackItem: Codable {
    var rating: Int
    var type: String
    var text: String
    var date: Date
}

enum FeedbackStore {
    private static let key = "feedback_queue"

    static func enqueue(_ item: FeedbackItem) {
        var arr = load()
        arr.append(item)
        if let data = try? JSONEncoder().encode(arr) {
            Theme.store.set(data, forKey: key)
        }
    }

    static func load() -> [FeedbackItem] {
        guard let data = Theme.store.data(forKey: key),
              let arr = try? JSONDecoder().decode([FeedbackItem].self, from: data) else { return [] }
        return arr
    }

    static func clear() {
        Theme.store.removeObject(forKey: key)
    }
}
