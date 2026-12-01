import UIKit
import Vision

/// 键盘内手写输入板：写完后自动识别，点候选上屏。
final class HandwritingPadView: UIView {

    var onPick: ((String) -> Void)?
    var onExit: (() -> Void)?

    private let canvas = DrawCanvas()
    private let candidateScroll = UIScrollView()
    private let candidateStack = UIStackView()
    private let hintLabel = UILabel()
    private let sideBar = UIStackView()

    private var pendingWork: DispatchWorkItem?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        backgroundColor = .clear

        // 候选条
        candidateScroll.showsHorizontalScrollIndicator = false
        candidateScroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(candidateScroll)

        candidateStack.axis = .horizontal
        candidateStack.spacing = 18
        candidateStack.alignment = .center
        candidateStack.translatesAutoresizingMaskIntoConstraints = false
        candidateScroll.addSubview(candidateStack)

        hintLabel.text = "在此手写"
        hintLabel.font = .systemFont(ofSize: 13)
        hintLabel.textColor = UIColor.secondaryLabel
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hintLabel)

        // 画布
        canvas.translatesAutoresizingMaskIntoConstraints = false
        canvas.layer.cornerRadius = 10
        canvas.layer.cornerCurve = .continuous
        canvas.clipsToBounds = true
        canvas.onStrokeEnd = { [weak self] in self?.scheduleRecognize() }
        addSubview(canvas)

        // 右侧按钮列
        sideBar.axis = .vertical
        sideBar.spacing = 6
        sideBar.distribution = .fillEqually
        sideBar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(sideBar)

        for (symbol, sel) in [("delete.left", #selector(backspaceTapped)),
                              ("arrow.counterclockwise", #selector(clearTapped)),
                              ("keyboard", #selector(exitTapped))] {
            let b = UIButton(type: .system)
            b.setImage(UIImage(systemName: symbol,
                               withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)),
                       for: .normal)
            b.tintColor = .secondaryLabel
            b.backgroundColor = UIColor(white: 1, alpha: 0.10)
            b.layer.cornerRadius = 8
            b.layer.cornerCurve = .continuous
            b.addTarget(self, action: sel, for: .touchUpInside)
            sideBar.addArrangedSubview(b)
        }

        NSLayoutConstraint.activate([
            candidateScroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            candidateScroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            candidateScroll.topAnchor.constraint(equalTo: topAnchor),
            candidateScroll.heightAnchor.constraint(equalToConstant: 34),

            candidateStack.leadingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.leadingAnchor, constant: 6),
            candidateStack.trailingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.trailingAnchor),
            candidateStack.topAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.topAnchor),
            candidateStack.bottomAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.bottomAnchor),
            candidateStack.heightAnchor.constraint(equalTo: candidateScroll.frameLayoutGuide.heightAnchor),

            hintLabel.centerXAnchor.constraint(equalTo: canvas.centerXAnchor),
            hintLabel.centerYAnchor.constraint(equalTo: canvas.centerYAnchor),

            canvas.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            canvas.topAnchor.constraint(equalTo: candidateScroll.bottomAnchor, constant: 4),
            canvas.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            canvas.trailingAnchor.constraint(equalTo: sideBar.leadingAnchor, constant: -6),

            sideBar.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            sideBar.topAnchor.constraint(equalTo: canvas.topAnchor),
            sideBar.bottomAnchor.constraint(equalTo: canvas.bottomAnchor),
            sideBar.widthAnchor.constraint(equalToConstant: 46),
        ])
    }

    // MARK: 识别

    private func scheduleRecognize() {
        pendingWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.recognize() }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
    }

    private func recognize() {
        guard let image = canvas.snapshot(), let cg = image.cgImage else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var found: [String] = []
            let req = VNRecognizeTextRequest()
            req.recognitionLevel = .accurate
            req.recognitionLanguages = ["zh-Hans", "en-US"]
            req.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            try? handler.perform([req])
            if let obs = req.results {
                for o in obs {
                    if let top = o.topCandidates(1).first {
                        let t = top.string.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !t.isEmpty, !found.contains(t) { found.append(t) }
                    }
                }
            }
            DispatchQueue.main.async {
                self?.render(found)
            }
        }
    }

    private func render(_ items: [String]) {
        candidateStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        hintLabel.isHidden = !items.isEmpty
        for (i, item) in items.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(item, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: i == 0 ? 22 : 20, weight: i == 0 ? .semibold : .regular)
            b.setTitleColor(i == 0 ? .systemGreen : .label, for: .normal)
            b.addAction(UIAction { [weak self] _ in
                self?.onPick?(item)
                self?.canvas.clear()
                self?.render([])
            }, for: .touchUpInside)
            candidateStack.addArrangedSubview(b)
        }
    }

    // MARK: 按钮

    @objc private func backspaceTapped() {
        canvas.removeLastStroke()
        scheduleRecognize()
    }

    @objc private func clearTapped() {
        canvas.clear()
        render([])
    }

    @objc private func exitTapped() {
        onExit?()
    }
}
