import SwiftUI

/// 键盘工具箱里的动作
enum ToolboxAction: String, Identifiable {
    case voice, emoji, layout, toolbar, clipboard, phrases, handwriting, recorder
    case translate, poster, fontFilter, adjust, clean, expressive, askAI, traditional
    case oneHand, miniProgram

    var id: String { rawValue }

    var title: String {
        switch self {
        case .voice:       return "语音转文字"
        case .emoji:       return "表情"
        case .layout:      return "键盘选择"
        case .toolbar:     return "定制工具栏"
        case .clipboard:   return "剪贴板"
        case .phrases:     return "常用语"
        case .handwriting: return "手写找字"
        case .recorder:    return "AI 录音笔"
        case .translate:   return "边写边译"
        case .poster:      return "排版成图"
        case .fontFilter:  return "字体滤镜"
        case .adjust:      return "键盘调节"
        case .clean:       return "文字整理"
        case .expressive:  return "灵动表达"
        case .askAI:       return "问 AI"
        case .traditional: return "繁体输入"
        case .oneHand:     return "单手模式"
        case .miniProgram: return "小程序"
        }
    }

    var icon: String {
        switch self {
        case .voice:       return "mic"
        case .emoji:       return "face.smiling"
        case .layout:      return "keyboard"
        case .toolbar:     return "slider.horizontal.3"
        case .clipboard:   return "doc.on.clipboard"
        case .phrases:     return "text.bubble"
        case .handwriting: return "pencil.tip.crop.circle"
        case .recorder:    return "waveform"
        case .translate:   return "character.book.closed"
        case .poster:      return "photo.on.rectangle.angled"
        case .fontFilter:  return "textformat"
        case .adjust:      return "arrow.up.and.down.and.arrow.left.and.right"
        case .clean:       return "wand.and.stars"
        case .expressive:  return "sparkles"
        case .askAI:       return "cpu"
        case .traditional: return "textformat.abc"
        case .oneHand:     return "hand.point.up.left"
        case .miniProgram: return "square.grid.2x2"
        }
    }

    static let pages: [[ToolboxAction]] = [
        [.voice, .emoji, .layout, .toolbar, .clipboard, .phrases, .handwriting, .recorder],
        [.translate, .poster, .fontFilter, .adjust, .clean, .expressive, .askAI, .traditional],
        [.oneHand, .miniProgram]
    ]
}

/// 键盘内工具箱：三页图标网格，对齐微信输入法的「定制工具栏」面板。
struct ToolboxView: View {
    var onSelect: (ToolboxAction) -> Void
    var onClose: () -> Void
    var onSettings: () -> Void

    @State private var page = 0
    private let tint = Theme.load().tint

    var body: some View {
        VStack(spacing: 0) {
            header

            TabView(selection: $page) {
                ForEach(Array(ToolboxAction.pages.enumerated()), id: \.offset) { idx, items in
                    grid(items).tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageDots
                .padding(.bottom, 10)
        }
        .background(Color(.systemBackground))
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button(action: onClose) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .background(Color(.secondarySystemBackground), in: Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                onSelect(.translate)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "paperplane")
                    Text("隔空传送")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(Color(.secondarySystemBackground), in: Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .background(Color(.secondarySystemBackground), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private func grid(_ items: [ToolboxAction]) -> some View {
        let cols = [GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)]
        return ScrollView {
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(items) { item in
                    Button {
                        onSelect(item)
                    } label: {
                        VStack(spacing: 7) {
                            Image(systemName: item.icon)
                                .font(.system(size: 19, weight: .regular))
                                .foregroundStyle(.primary)
                                .frame(width: 54, height: 54)
                                .background(Color(.secondarySystemBackground),
                                            in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                            Text(item.title)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
        }
    }

    private var pageDots: some View {
        HStack(spacing: 7) {
            ForEach(0..<ToolboxAction.pages.count, id: \.self) { i in
                Circle()
                    .fill(i == page ? Color(uiColor: tint) : Color.secondary.opacity(0.28))
                    .frame(width: 6, height: 6)
                    .onTapGesture { page = i }
            }
        }
    }
}
