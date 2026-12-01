import SwiftUI
import UIKit
import Vision

/// 手写找字：手写一两个字，用系统视觉框架识别后作为候选插入。
struct HandwritingView: View {
    var onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var results: [String] = []
    @State private var busy = false
    @State private var canvasKey = UUID()

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ZStack(alignment: .topLeading) {
                    CanvasView(key: canvasKey)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                        )
                        .frame(height: 240)

                    if results.isEmpty && !busy {
                        Text("在这里手写")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                            .padding(14)
                            .allowsHitTesting(false)
                    }
                }

                HStack(spacing: 12) {
                    Button("清空") {
                        CanvasRegistry.shared.current?.clear()
                        results = []
                    }
                    .buttonStyle(.bordered)

                    Button {
                        recognize()
                    } label: {
                        Text(busy ? "识别中…" : "识别").frame(minWidth: 70)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy)

                    Spacer()
                    Button("关闭") { dismiss() }
                        .buttonStyle(.bordered)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(results, id: \.self) { r in
                            Button {
                                onPick(r)
                                dismiss()
                            } label: {
                                Text(r)
                                    .font(.system(size: 26))
                                    .frame(width: 54, height: 54)
                                    .background(Color(.secondarySystemBackground),
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .frame(height: 66)

                Spacer()
            }
            .padding(16)
            .navigationTitle("手写找字")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func recognize() {
        guard let canvas = CanvasRegistry.shared.current else { return }
        guard let img = canvas.snapshot() else { return }
        busy = true
        results = []

        DispatchQueue.global(qos: .userInitiated).async {
            var found: [String] = []
            if let cg = img.cgImage {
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
                            if !t.isEmpty { found.append(t) }
                        }
                    }
                }
            }
            DispatchQueue.main.async {
                results = found
                busy = false
            }
        }
    }
}

// MARK: - 画板

final class CanvasRegistry {
    static let shared = CanvasRegistry()
    weak var current: DrawCanvas?
}

final class DrawCanvas: UIView {
    /// 一笔写完时的回调（键盘内手写板用于自动识别）
    var onStrokeEnd: (() -> Void)?

    private var strokes: [[CGPoint]] = []
    private var currentStroke: [CGPoint] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        isMultipleTouchEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        currentStroke = [p]
        strokes.append(currentStroke)
        setNeedsDisplay()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        currentStroke.append(p)
        if !strokes.isEmpty { strokes[strokes.count - 1] = currentStroke }
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        currentStroke = []
        setNeedsDisplay()
        onStrokeEnd?()
    }

    override func draw(_ rect: CGRect) {
        UIColor.black.setStroke()
        for stroke in strokes {
            guard let first = stroke.first else { continue }
            let path = UIBezierPath()
            path.lineWidth = 7
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.move(to: first)
            for p in stroke.dropFirst() { path.addLine(to: p) }
            if stroke.count == 1 { path.addLine(to: CGPoint(x: first.x + 0.5, y: first.y + 0.5)) }
            path.stroke()
        }
    }

    func snapshot() -> UIImage? {
        guard bounds.width > 0 else { return nil }
        let renderer = UIGraphicsImageRenderer(bounds: bounds)
        return renderer.image { _ in
            drawHierarchy(in: bounds, afterScreenUpdates: true)
        }
    }

    func clear() {
        strokes.removeAll()
        currentStroke = []
        setNeedsDisplay()
    }

    /// 撤销最后一笔（手写板上的删除键）
    func removeLastStroke() {
        if !strokes.isEmpty { strokes.removeLast() }
        currentStroke = []
        setNeedsDisplay()
    }
}

struct CanvasView: UIViewRepresentable {
    let key: UUID

    func makeUIView(context: Context) -> DrawCanvas {
        let v = DrawCanvas()
        CanvasRegistry.shared.current = v
        return v
    }

    func updateUIView(_ uiView: DrawCanvas, context: Context) {
        CanvasRegistry.shared.current = uiView
    }
}
