import SwiftUI

/// 工具箱图标的两种形态：SF Symbol 或文字（如「繁」「AI」）。
enum ToolboxGlyph {
    case symbol(String)
    case text(String)
}

/// 键盘工具箱里的动作
enum ToolboxAction: String, Identifiable {
    case oneHand, miniProgram
    case translate, poster, fontFilter, adjust, clean, expressive, askAI, traditional
    case voice, emoji, layout, toolbar, clipboard, phrases, handwriting, recorder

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

    var glyph: ToolboxGlyph {
        switch self {
        case .voice:       return .symbol("mic")
        case .emoji:       return .symbol("face.smiling")
        case .layout:      return .symbol("keyboard")
        case .toolbar:     return .symbol("arrow.up.left.and.arrow.down.right")
        case .clipboard:   return .symbol("doc.on.clipboard")
        case .phrases:     return .symbol("shippingbox")
        case .handwriting: return .symbol("scribble")
        case .recorder:    return .symbol("waveform")
        case .translate:   return .symbol("character.bubble")
        case .poster:      return .symbol("photo")
        case .fontFilter:  return .symbol("textformat.italic")
        case .adjust:      return .symbol("arrow.up.and.down.and.arrow.left.and.right")
        case .clean:       return .symbol("wand.and.stars")
        case .expressive:  return .symbol("sparkles")
        case .askAI:       return .text("AI")
        case .traditional: return .text("繁")
        case .oneHand:     return .symbol("hand.point.up.left")
        case .miniProgram: return .symbol("cube")
        }
    }

    /// 三页顺序与截图一致：第一页两个高频开关，第二页创作类，第三页输入类。
    /// 拼写 Plus 里关掉的子项会从面板上消失，开关立刻看得见效果。
    static func pages(for c: Theme.Config) -> [[ToolboxAction]] {
        var first: [ToolboxAction] = [.oneHand]
        if c.miniProgram { first.append(.miniProgram) }

        var second: [ToolboxAction] = [.translate]
        if c.spellPlus {
            if c.layoutImage { second.append(.poster) }
            second.append(.fontFilter)
            second.append(.adjust)
            if c.textPolish { second.append(.clean) }
            if c.livelyExpress || c.kaomoji { second.append(.expressive) }
            if c.askAI { second.append(.askAI) }
        } else {
            second += [.fontFilter, .adjust]
        }
        second.append(.traditional)

        var third: [ToolboxAction] = [.voice]
        if c.stickerPack { third.append(.emoji) }
        third += [.layout, .toolbar, .clipboard, .phrases, .handwriting, .recorder]

        return [first, second, third]
    }
}

/// 键盘内工具箱：三页图标网格，对齐微信输入法的「定制工具栏」面板。
struct ToolboxView: View {
    var config: Theme.Config
    var onSelect: (ToolboxAction) -> Void
    var onClose: () -> Void
    var onSettings: () -> Void
    var onAirDrop: () -> Void = {}

    @State private var page = 0

    private var pages: [[ToolboxAction]] { ToolboxAction.pages(for: config) }

    private let cardBG = Color(white: 0.215)
    private let ink = Color.white.opacity(0.9)
    private let sub = Color.white.opacity(0.55)

    var body: some View {
        VStack(spacing: 0) {
            header

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { idx, items in
                    grid(items).tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageDots
                .padding(.bottom, 12)
        }
        .background(Color(white: 0.11).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button(action: onClose) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ink)
                    .frame(width: 34, height: 34)
                    .background(Color(white: 0.2), in: Circle())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            Button(action: onAirDrop) {
                HStack(spacing: 5) {
                    Image(systemName: "paperplane")
                        .font(.system(size: 11, weight: .regular))
                    Text("隔空传送")
                        .font(.system(size: 12))
                }
                .foregroundStyle(sub)
                .padding(.horizontal, 13)
                .frame(height: 32)
                .background(Color(white: 0.18), in: Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(sub)
                    .frame(width: 34, height: 34)
                    .background(Color(white: 0.18), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }

    private func grid(_ items: [ToolboxAction]) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)
        return ScrollView(showsIndicators: false) {
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(items) { item in
                    Button {
                        onSelect(item)
                    } label: {
                        VStack(spacing: 9) {
                            glyphView(item.glyph)
                                .frame(height: 24)
                            Text(item.title)
                                .font(.system(size: 11))
                                .foregroundStyle(ink.opacity(0.85))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 82)
                        .background(cardBG, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
        }
    }

    @ViewBuilder
    private func glyphView(_ glyph: ToolboxGlyph) -> some View {
        switch glyph {
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: 21, weight: .regular))
                .foregroundStyle(ink)
        case .text(let t):
            Text(t)
                .font(.system(size: t.count > 1 ? 16 : 19, weight: .medium))
                .foregroundStyle(ink)
        }
    }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<pages.count, id: \.self) { i in
                Circle()
                    .fill(Color.white.opacity(i == page ? 0.9 : 0.22))
                    .frame(width: 5, height: 5)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(.easeInOut(duration: 0.18)) { page = i } }
            }
        }
    }
}
