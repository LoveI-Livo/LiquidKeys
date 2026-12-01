import SwiftUI
import UIKit
import CoreImage.CIFilterBuiltins

/// 微信输入法式设置页组件库：纯黑底 + 深灰卡片 + 绿色强调。
enum WX {
    static let green  = Color(red: 0.06, green: 0.77, blue: 0.40)   // #0FC466
    static let greenDeep = Color(red: 0.05, green: 0.71, blue: 0.36)
    static let card   = Color(white: 0.115)                          // #1D1D1D
    static let page   = Color.black
    static let cap    = Color(white: 0.235)
    static let capDim = Color(white: 0.175)
    static let sub    = Color(white: 0.55)
    static let line   = Color(white: 0.22)
}

// MARK: - 页面容器

struct WXPage<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                content
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 44)
        }
        .background(WX.page.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
    }
}

// MARK: - 卡片

struct WXCard<Content: View>: View {
    var padding: CGFloat = 16
    var spacing: CGFloat = 0
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WX.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// 卡片标题（15pt 半粗白字）
struct WXTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 15.5, weight: .semibold))
            .foregroundStyle(.white)
    }
}

// MARK: - 开关行

struct WXToggleRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @Binding var isOn: Bool
    var onChange: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(WX.sub)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(WX.green)
                .onChange(of: isOn) { _ in onChange?() }
        }
        .frame(minHeight: 30)
    }
}

// MARK: - 右侧带值的行（可点）

struct WXNavRow: View {
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var icon: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 12) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 26)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 11.5))
                            .foregroundStyle(WX.sub)
                    }
                }
                Spacer(minLength: 8)
                if let value {
                    Text(value)
                        .font(.system(size: 13))
                        .foregroundStyle(WX.sub)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(white: 0.36))
            }
            .frame(minHeight: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 单选

struct WXRadio: View {
    let title: String
    let selected: Bool
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(selected ? WX.green : Color(white: 0.34))
                Text(title)
                    .font(.system(size: 14.5, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? WX.green : Color(white: 0.62))
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 绿色主按钮

struct WXGreenButton: View {
    let title: String
    var subtitle: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .opacity(0.85)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: subtitle == nil ? 52 : 58)
            .background(
                LinearGradient(colors: [WX.green, WX.greenDeep],
                               startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }
}

/// 小号绿色胶囊（如「设置」「已启用」）
struct WXPill: View {
    let text: String
    var filled: Bool = true
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(filled ? .white : WX.green)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(filled ? WX.green : WX.green.opacity(0.18),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
    }
}

// MARK: - 键盘缩略图

/// 用少量圆角矩形画出键盘示意图，用于设置页里的选择预览。
struct WXKeyboardArt: View {
    enum Kind: Equatable {
        case qwerty            // 全键盘（数字角标）
        case qwertyNumberRow   // 全键盘 + 顶部数字行
        case numberPad         // 3x4 数字键盘
        case nineSide          // 九宫格 + 左侧符号栏
        case nineNumberSide    // 九宫格 + 左侧数字栏
        case handwrite         // 手写板
        case wubi              // 五笔
        case splitHead         // 拼音分词键（右下「词」）
        case emojiKey          // 底部带表情键
        case bubble            // 按键气泡
        case heightAdjust      // 高度调节
        case switchKey         // 键盘切换键示意
    }

    let kind: Kind
    var height: CGFloat = 86

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color(white: 0.155))

            switch kind {
            case .qwerty:
                keyboard(rows: 4, showNumbers: false)
            case .qwertyNumberRow:
                numberRow()
            case .numberPad:
                numberPad()
            case .nineSide:
                nine(side: .symbol)
            case .nineNumberSide:
                nine(side: .number)
            case .handwrite:
                handwrite()
            case .wubi, .splitHead:
                keyboard(rows: 4, showNumbers: false, trailingKey: kind == .splitHead ? "词" : nil)
            case .emojiKey:
                keyboard(rows: 4, showNumbers: false, emojiKey: true)
            case .bubble:
                keyboard(rows: 4, showNumbers: false, bubble: "V")
            case .heightAdjust:
                heightArt()
            case .switchKey:
                switchArt()
            }
        }
        .frame(height: height)
    }

    // MARK: 子图

    private func keyboard(rows: Int, showNumbers: Bool, trailingKey: String? = nil,
                          emojiKey: Bool = false, bubble: String? = nil) -> some View {
        VStack(spacing: 3) {
            if showNumbers { numberStrip() }
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 3) {
                    ForEach(0..<(r == rows - 1 ? 5 : 10), id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(WX.cap)
                            .frame(height: 12)
                    }
                }
            }
            if emojiKey {
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in capCell(width: 16) }
                    RoundedRectangle(cornerRadius: 3).fill(Color(white: 0.34))
                        .frame(width: 20, height: 14)
                        .overlay(Image(systemName: "face.smiling").font(.system(size: 8)).foregroundStyle(.white))
                    ForEach(0..<3, id: \.self) { _ in capCell(width: 16) }
                }
            }
            if let trailingKey {
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 3).fill(Color(white: 0.34))
                        .frame(width: 20, height: 12)
                        .overlay(Text(trailingKey).font(.system(size: 7, weight: .semibold)).foregroundStyle(.white))
                }
            }
            if let bubble {
                HStack {
                    Spacer()
                    Text(bubble)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 26)
                        .background(Color(white: 0.42), in: RoundedRectangle(cornerRadius: 5))
                    Spacer()
                }
                .offset(y: -2)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
    }

    private func capCell(width: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(WX.cap)
            .frame(width: width, height: 13)
    }

    private func numberStrip() -> some View {
        HStack(spacing: 2) {
            ForEach(0..<10, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2.5)
                    .fill(Color(white: 0.30))
                    .frame(height: 11)
                    .overlay(Text("\(i)").font(.system(size: 6)).foregroundStyle(.white.opacity(0.75)))
            }
        }
    }

    private func numberRow() -> some View {
        VStack(spacing: 3) {
            numberStrip()
            ForEach(0..<4, id: \.self) { r in
                HStack(spacing: 3) {
                    ForEach(0..<(r == 3 ? 5 : 10), id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3).fill(WX.cap).frame(height: 11)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
    }

    private func numberPad() -> some View {
        VStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { r in
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { c in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(WX.cap)
                            .frame(height: 12)
                            .overlay(
                                Text(["1","2","3","4","5","6","7","8","9","","0",""][r * 3 + c])
                                    .font(.system(size: 6))
                                    .foregroundStyle(.white.opacity(0.7))
                            )
                    }
                }
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 7)
    }

    private enum SideKind { case symbol, number }
    private func nine(side: SideKind) -> some View {
        HStack(spacing: 4) {
            VStack(spacing: 0) {
                Text(side == .symbol ? ",\n。\n!\n?" : "@\n%\n-\n+")
                    .font(.system(size: 5.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .frame(width: 18)
                    .frame(maxHeight: .infinity)
                    .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 4))
            }
            VStack(spacing: 3) {
                ForEach(0..<4, id: \.self) { r in
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 3).fill(WX.cap).frame(height: 13)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
    }

    private func handwrite() -> some View {
        VStack(spacing: 3) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(white: 0.20))
                .overlay(Text("你好").font(.system(size: 15, weight: .light)).foregroundStyle(.white.opacity(0.8)))
                .frame(height: 22)
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) {
                    ForEach(0..<6, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 2.5).fill(WX.capDim).frame(height: 10)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func heightArt() -> some View {
        VStack(spacing: 4) {
            Capsule().fill(Color(white: 0.42)).frame(width: 26, height: 3)
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) {
                    ForEach(0..<9, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3).fill(WX.cap).frame(height: 12)
                    }
                }
            }
            Capsule().fill(Color(white: 0.42)).frame(width: 26, height: 3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func switchArt() -> some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) {
                    ForEach(0..<9, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3).fill(WX.capDim).frame(height: 11)
                    }
                }
            }
            HStack(spacing: 2) {
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 3).fill(WX.capDim).frame(height: 14)
                }
            }
        }
        .opacity(0.45)
        .overlay(
            HStack(spacing: 0) {
                switchCell("英", "英文")
                switchCell("中", "全键盘")
                switchCell("⚙", "设置")
            }
            .padding(2)
            .background(Color(white: 0.28), in: RoundedRectangle(cornerRadius: 8))
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func switchCell(_ t: String, _ s: String) -> some View {
        VStack(spacing: 1) {
            Text(t).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
            Text(s).font(.system(size: 5.5)).foregroundStyle(.white.opacity(0.7))
        }
        .frame(width: 30, height: 26)
    }
}

/// 选中态包裹：绿框 + 圆角
struct WXSelectBox<Content: View>: View {
    let selected: Bool
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(3)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? WX.green : Color.clear, lineWidth: 1.6)
            )
    }
}

// MARK: - 二维码

enum QRCode {
    static func image(from text: String, scale: CGFloat = 10) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let transformed = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cg = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
