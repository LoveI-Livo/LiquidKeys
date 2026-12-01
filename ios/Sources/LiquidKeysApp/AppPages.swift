import SwiftUI
import AVFoundation
import Speech
import UIKit

// MARK: - 通用二级页容器（深色）

struct SettingPage<Content: View>: View {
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

/// 深色卡片分组
struct SettingCard<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WX.sub)
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
                    .padding(.bottom, 6)
            }
            content
        }
    }
}

struct SwitchRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var onChange: (() -> Void)? = nil

    var body: some View {
        WXToggleRow(title: title, subtitle: subtitle, isOn: $isOn, onChange: onChange)
    }
}

private func saveNow() {
    SettingsStore.shared.save()
}

// MARK: - 布局和显示

struct LayoutSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showHeight = false

    var body: some View {
        WXPage(title: "布局和显示") {
            // 候选字大小
            WXCard {
                VStack(alignment: .leading, spacing: 12) {
                    WXTitle(text: "候选字大小")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("wei'xin'shu'ru'fa")
                            .font(.system(size: 11))
                            .foregroundStyle(Color(white: 0.52))
                        Text("微信输入法")
                            .font(.system(size: store.config.candidateFontSize, weight: .semibold))
                            .foregroundStyle(WX.green)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    Slider(value: $store.config.candidateFontSize, in: 14...26) { _ in
                        saveNow()
                    }
                    .tint(WX.green)

                    HStack {
                        Text("A").font(.system(size: 12)).foregroundStyle(WX.sub)
                        Spacer()
                        Text("A").font(.system(size: 20)).foregroundStyle(WX.sub)
                    }
                }
            }

            // 数字输入
            WXCard(spacing: 12) {
                WXTitle(text: "全键盘 - 数字输入")
                HStack(spacing: 10) {
                    WXSelectBox(selected: !store.config.numberPadNineStyle) {
                        WXKeyboardArt(kind: .qwertyNumberRow, height: 84)
                    }
                    WXSelectBox(selected: store.config.numberPadNineStyle) {
                        WXKeyboardArt(kind: .numberPad, height: 84)
                    }
                }
                HStack(spacing: 10) {
                    WXRadio(title: "全键盘数字", selected: !store.config.numberPadNineStyle) {
                        store.config.numberPadNineStyle = false
                        store.save()
                    }
                    WXRadio(title: "九宫格数字", selected: store.config.numberPadNineStyle) {
                        store.config.numberPadNineStyle = true
                        store.save()
                    }
                }
            }

            // 表情键
            WXCard(spacing: 12) {
                WXToggleRow(title: "键盘上显示表情键", isOn: $store.config.showEmojiRow) { store.save() }
                WXKeyboardArt(kind: .emojiKey, height: 96)
            }

            // 上滑输入
            WXCard(spacing: 12) {
                WXToggleRow(title: "上滑输入数字和符号", isOn: $store.config.showNumberRow) { store.save() }
                HStack(spacing: 10) {
                    WXRadio(title: "数字和符号", selected: store.config.slideInputBoth) {
                        store.config.slideInputBoth = true
                        store.save()
                    }
                    WXRadio(title: "仅数字", selected: !store.config.slideInputBoth) {
                        store.config.slideInputBoth = false
                        store.save()
                    }
                }
            }

            // 键盘高度
            WXCard(spacing: 12) {
                HStack {
                    WXTitle(text: "键盘高度调节")
                    Spacer()
                    WXPill(text: "设置", filled: false) { showHeight = true }
                }
                WXKeyboardArt(kind: .heightAdjust, height: 96)
            }

            // 九宫格侧边栏
            WXCard(spacing: 12) {
                WXTitle(text: "九宫格键盘 - 侧边栏")
                HStack(spacing: 10) {
                    WXSelectBox(selected: !store.config.nineSidebarNumber) {
                        WXKeyboardArt(kind: .nineSide, height: 88)
                    }
                    WXSelectBox(selected: store.config.nineSidebarNumber) {
                        WXKeyboardArt(kind: .nineNumberSide, height: 88)
                    }
                }
                HStack(spacing: 10) {
                    Button {
                        store.config.nineSidebarNumber = false
                        store.save()
                    } label: {
                        HStack(spacing: 3) {
                            Text("拼音侧边栏").font(.system(size: 13.5))
                                .foregroundStyle(store.config.nineSidebarNumber ? WX.sub : .white)
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color(white: 0.38))
                        }
                    }
                    .buttonStyle(.plain)
                    Button {
                        store.config.nineSidebarNumber = true
                        store.save()
                    } label: {
                        HStack(spacing: 3) {
                            Text("数字侧边栏").font(.system(size: 13.5))
                                .foregroundStyle(store.config.nineSidebarNumber ? .white : WX.sub)
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color(white: 0.38))
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }

            // 分词键
            WXCard(spacing: 12) {
                WXTitle(text: "全键盘 - 拼音分词键")
                HStack(spacing: 10) {
                    WXSelectBox(selected: !store.config.splitKeyMode) {
                        WXKeyboardArt(kind: .wubi, height: 86)
                    }
                    WXSelectBox(selected: store.config.splitKeyMode) {
                        WXKeyboardArt(kind: .splitHead, height: 86)
                    }
                }
                HStack(spacing: 10) {
                    WXRadio(title: "大写键", selected: !store.config.splitKeyMode) {
                        store.config.splitKeyMode = false
                        store.save()
                    }
                    WXRadio(title: "分词键", selected: store.config.splitKeyMode) {
                        store.config.splitKeyMode = true
                        store.save()
                    }
                }
            }

            // 拼音显示
            WXCard(spacing: 12) {
                WXTitle(text: "拼音显示")
                HStack(spacing: 10) {
                    WXSelectBox(selected: store.config.pinyinInField) {
                        pinyinPreview(inField: true)
                    }
                    WXSelectBox(selected: !store.config.pinyinInField) {
                        pinyinPreview(inField: false)
                    }
                }
                HStack(spacing: 10) {
                    WXRadio(title: "显示在输入框", selected: store.config.pinyinInField) {
                        store.config.pinyinInField = true
                        store.save()
                    }
                    WXRadio(title: "显示在候选栏", selected: !store.config.pinyinInField) {
                        store.config.pinyinInField = false
                        store.save()
                    }
                }
            }
        }
        .sheet(isPresented: $showHeight) {
            heightSheet
        }
    }

    private func pinyinPreview(inField: Bool) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 4) {
                if inField {
                    Text("wei xin shu ru fa|")
                        .font(.system(size: 8.5))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 18)
                        .background(Color(white: 0.30), in: RoundedRectangle(cornerRadius: 3))
                } else {
                    Text("wei'xin'shu'ru'fa")
                        .font(.system(size: 7.5))
                        .foregroundStyle(WX.sub)
                        .padding(.horizontal, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 18)
                        .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 3))
                }
            }
            HStack(spacing: 3) {
                Text("微信输入法").font(.system(size: 7.5)).foregroundStyle(WX.green)
                Text("微信").font(.system(size: 7.5)).foregroundStyle(WX.sub)
                Text("唯心").font(.system(size: 7.5)).foregroundStyle(WX.sub)
                Spacer()
            }
            .padding(.horizontal, 4)
            .frame(height: 16)
            .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 3))
            .opacity(inField ? 0.55 : 1)
        }
        .padding(6)
        .frame(height: 86, alignment: .top)
        .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 9))
    }

    private var heightSheet: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 18) {
                Text("拖动滑块调整键盘整体高度，范围 38–58 pt。")
                    .font(.system(size: 13))
                    .foregroundStyle(WX.sub)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("键盘高度").font(.system(size: 15, weight: .medium)).foregroundStyle(.white)
                        Spacer()
                        Text("\(Int(store.config.keyHeight))")
                            .font(.system(size: 14))
                            .foregroundStyle(WX.green)
                    }
                    Slider(value: $store.config.keyHeight, in: 38...58) { _ in saveNow() }
                        .tint(WX.green)
                }
                .padding(16)
                .background(WX.card, in: RoundedRectangle(cornerRadius: 16))
                Spacer()
            }
            .padding(20)
            .background(WX.page.ignoresSafeArea())
            .navigationTitle("键盘高度")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showHeight = false }.foregroundStyle(WX.green)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 按键效果

struct KeyEffectPage: View {
    @ObservedObject private var store = SettingsStore.shared

    private let hapticLabels = ["无", "弱", "适中", "较强", "强"]

    var body: some View {
        WXPage(title: "按键效果") {
            VStack(alignment: .leading, spacing: 8) {
                WXCard(spacing: 14) {
                    WXToggleRow(title: "声音", isOn: $store.config.keySound) { store.save() }
                    HStack(spacing: 8) {
                        Image(systemName: "speaker.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(WX.sub)
                        Slider(value: $store.config.keyVolume, in: 0...1) { _ in saveNow() }
                            .tint(WX.green)
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(WX.sub)
                    }
                }
                Text("系统处于静音模式，你不会听到按键声音。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(white: 0.42))
                    .padding(.leading, 4)
            }

            WXCard(spacing: 14) {
                WXToggleRow(title: "触感强度", isOn: $store.config.haptic) { store.save() }
                VStack(spacing: 6) {
                    Slider(value: Binding(
                        get: { Double(store.config.hapticLevel) },
                        set: { store.config.hapticLevel = Int($0.rounded()); store.save() }
                    ), in: 0...4, step: 1)
                    .tint(WX.green)
                    HStack {
                        ForEach(Array(hapticLabels.enumerated()), id: \.offset) { idx, t in
                            Text(t)
                                .font(.system(size: 11.5))
                                .foregroundStyle(idx == store.config.hapticLevel ? WX.green : WX.sub)
                            if idx < hapticLabels.count - 1 { Spacer() }
                        }
                    }
                }
            }

            WXCard(spacing: 12) {
                WXToggleRow(title: "全键盘 - 按键气泡", isOn: $store.config.keyBubble) { store.save() }
                WXKeyboardArt(kind: .bubble, height: 100)
            }
        }
    }
}

// MARK: - 定制工具栏

struct ToolbarSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        WXPage(title: "定制工具栏") {
            WXCard(spacing: 16) {
                WXToggleRow(title: "显示悬浮底栏", subtitle: "在键盘底部显示玻璃胶囊工具条",
                            isOn: $store.config.floatingBar) { store.save() }
            }
            WXCard(spacing: 16) {
                WXTitle(text: "底栏按钮")
                row("语音", $store.config.barMic)
                row("表情", $store.config.barEmoji)
                row("剪贴板", $store.config.barClipboard)
                row("收起键盘", $store.config.barCollapse)
                row("设置", $store.config.barSettings)
            }
        }
    }

    private func row(_ t: String, _ b: Binding<Bool>) -> some View {
        WXToggleRow(title: t, isOn: b) { store.save() }
    }
}

// MARK: - 辅助输入

struct AssistInputPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showFuzzy = false

    var body: some View {
        WXPage(title: "辅助输入") {
            // 模糊拼音
            WXCard(spacing: 12) {
                HStack {
                    WXTitle(text: "模糊拼音")
                    Spacer()
                    WXPill(text: "设置", filled: false) { showFuzzy = true }
                }
                HStack(spacing: 8) {
                    Text("z   c   s")
                        .font(.system(size: 17, weight: .light))
                        .foregroundStyle(Color(white: 0.62))
                        .frame(maxWidth: .infinity)
                        .frame(height: 62)
                        .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 8))
                    Text("=")
                        .font(.system(size: 15, weight: .light))
                        .foregroundStyle(WX.sub)
                    Text("zh  ch  sh")
                        .font(.system(size: 17, weight: .light))
                        .foregroundStyle(Color(white: 0.62))
                        .frame(maxWidth: .infinity)
                        .frame(height: 62)
                        .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 8))
                }
            }

            // 首字母大写
            WXCard(spacing: 12) {
                WXToggleRow(title: "英文键盘 - 首字母自动大写", isOn: $store.config.autoCapitalize) { store.save() }
                VStack(alignment: .leading, spacing: 5) {
                    Text("Weboard")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 26)
                        .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 5))
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(white: 0.42))
                            .frame(width: 30, height: 26)
                            .overlay(Image(systemName: "shift.fill").font(.system(size: 11)).foregroundStyle(.white))
                        ForEach(0..<7, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4).fill(WX.cap).frame(height: 26)
                        }
                    }
                }
                .padding(8)
                .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 9))
            }

            // 双击空格
            WXCard(spacing: 12) {
                WXToggleRow(title: "双击空格输入句号", isOn: $store.config.doubleSpacePeriod) { store.save() }
                VStack(alignment: .leading, spacing: 5) {
                    Text("。")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 26)
                        .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 5))
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4).fill(WX.capDim).frame(width: 26, height: 20)
                        }
                        RoundedRectangle(cornerRadius: 4)
                            .fill(WX.cap)
                            .frame(height: 26)
                            .overlay(
                                Image(systemName: "hand.point.up.left.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(WX.green)
                            )
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4).fill(WX.capDim).frame(width: 26, height: 20)
                        }
                    }
                }
                .padding(8)
                .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 9))
            }

            // 自动改正
            WXCard(spacing: 12) {
                WXToggleRow(title: "英文键盘 - 单词自动改正", isOn: $store.config.autoCorrect) { store.save() }
                VStack(alignment: .leading, spacing: 5) {
                    Text("Hellp")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 26)
                        .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 5))
                    HStack(spacing: 6) {
                        Text("Hello")
                            .font(.system(size: 12))
                            .foregroundStyle(WX.green)
                            .padding(.horizontal, 7)
                            .frame(height: 24)
                            .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 4))
                        Text("Hellp")
                            .font(.system(size: 12))
                            .foregroundStyle(WX.sub)
                        Spacer()
                    }
                    HStack(spacing: 4) {
                        ForEach(0..<8, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4).fill(WX.cap).frame(height: 22)
                        }
                    }
                }
                .padding(8)
                .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 9))
            }

            // 输入后联想
            WXCard(spacing: 12) {
                WXToggleRow(title: "输入后联想", isOn: $store.config.nextWordPredict) { store.save() }
                VStack(alignment: .leading, spacing: 5) {
                    Text("生日快乐")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 26)
                        .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 5))
                    HStack(spacing: 8) {
                        Text("🎂 天天开心").font(.system(size: 11.5)).foregroundStyle(WX.sub)
                        Text("🎂 生日祝福语").font(.system(size: 11.5)).foregroundStyle(WX.sub)
                        Spacer()
                        Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(Color(white: 0.35))
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 4))
                    HStack(spacing: 4) {
                        ForEach(0..<8, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4).fill(WX.cap).frame(height: 22)
                        }
                    }
                }
                .padding(8)
                .background(Color(white: 0.155), in: RoundedRectangle(cornerRadius: 9))
            }
        }
        .sheet(isPresented: $showFuzzy) {
            FuzzyPinyinSheet()
        }
    }
}

// MARK: - 模糊拼音设置

struct FuzzyPinyinSheet: View {
    @ObservedObject private var store = SettingsStore.shared
    @Environment(\.presentationMode) private var presentation

    private let pairs: [(String, String)] = [
        ("zh", "z"), ("ch", "c"), ("sh", "s"),
        ("ang", "an"), ("eng", "en"), ("ing", "in"),
        ("ian", "iang"), ("uan", "uang")
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    WXCard(spacing: 16) {
                        WXToggleRow(title: "启用模糊拼音",
                                    subtitle: "开启后 zh/z、ch/c、sh/s 等不再区分",
                                    isOn: $store.config.fuzzyPinyin) { store.save() }
                    }
                    WXCard(spacing: 14) {
                        WXTitle(text: "支持的模糊对")
                        ForEach(Array(pairs.enumerated()), id: \.offset) { _, p in
                            HStack {
                                Text(p.0).font(.system(size: 14, design: .monospaced)).foregroundStyle(.white)
                                Text("=").foregroundStyle(WX.sub)
                                Text(p.1).font(.system(size: 14, design: .monospaced)).foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(WX.green)
                                    .opacity(store.config.fuzzyPinyin ? 1 : 0.25)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(WX.page.ignoresSafeArea())
            .navigationTitle("模糊拼音")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { presentation.wrappedValue.dismiss() }
                        .foregroundStyle(WX.green)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 键盘管理

struct KeyboardManagePage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var editing = false
    @State private var hidden: Set<String> = {
        let raw = Theme.store.string(forKey: "hiddenKeyboards") ?? ""
        return Set(raw.split(separator: ",").map(String.init))
    }()

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        WXPage(title: "键盘管理") {
            WXCard(spacing: 16) {
                HStack {
                    WXTitle(text: "主键盘")
                    Spacer()
                    Button(editing ? "完成" : "编辑") {
                        withAnimation(.easeInOut(duration: 0.2)) { editing.toggle() }
                    }
                    .font(.system(size: 13.5))
                    .foregroundStyle(WX.green)
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    keyCell("九宫格拼音", mode: .nine, kind: .nineSide, id: "nine")
                    keyCell("全键盘拼音", mode: .qwerty, kind: .qwerty, id: "qwerty")
                    unavailableCell("笔画键盘", kind: .wubi, id: "stroke")
                    unavailableCell("手写键盘", kind: .handwrite, id: "hand", mode: .handwriting)
                    unavailableCell("五笔键盘", kind: .wubi, id: "wubi", chevron: true)
                    unavailableCell("双拼键盘", kind: .qwerty, id: "shuangpin", chevron: true, mode: .shuangpin)
                }
            }

            WXCard(spacing: 14) {
                HStack {
                    WXTitle(text: "键盘切换键")
                    Spacer()
                    WXPill(text: "设置", filled: false) { editing.toggle() }
                }
                WXKeyboardArt(kind: .switchKey, height: 118)
            }

            Text("长按地球键可在已启用的键盘之间切换。手写可在键盘工具箱「手写找字」中使用，笔画与五笔暂未开放。")
                .font(.system(size: 11.5))
                .foregroundStyle(Color(white: 0.42))
                .padding(.horizontal, 4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func isHidden(_ id: String) -> Bool { hidden.contains(id) }

    private func keyCell(_ title: String, mode: Theme.LayoutMode, kind: WXKeyboardArt.Kind, id: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                WXSelectBox(selected: store.config.layoutMode == mode && !isHidden(id)) {
                    WXKeyboardArt(kind: kind, height: 82)
                }
                .opacity(isHidden(id) ? 0.35 : 1)
                if editing {
                    Button {
                        toggleHidden(id)
                    } label: {
                        Image(systemName: isHidden(id) ? "plus.circle.fill" : "minus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(isHidden(id) ? WX.green : Color(white: 0.55))
                            .background(Circle().fill(Color(white: 0.12)).padding(1))
                    }
                    .buttonStyle(.plain)
                    .offset(x: 4, y: -4)
                }
            }
            WXRadio(title: title, selected: store.config.layoutMode == mode && !isHidden(id)) {
                store.config.layoutMode = mode
                store.save()
                if isHidden(id) { toggleHidden(id) }
            }
        }
    }

    private func unavailableCell(_ title: String, kind: WXKeyboardArt.Kind, id: String,
                                 chevron: Bool = false, mode: Theme.LayoutMode? = nil) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                WXSelectBox(selected: mode != nil && store.config.layoutMode == mode! && !isHidden(id)) {
                    WXKeyboardArt(kind: kind, height: 82)
                }
                .opacity(isHidden(id) ? 0.35 : 1)
                if editing {
                    Button {
                        toggleHidden(id)
                    } label: {
                        Image(systemName: isHidden(id) ? "plus.circle.fill" : "minus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(isHidden(id) ? WX.green : Color(white: 0.55))
                            .background(Circle().fill(Color(white: 0.12)).padding(1))
                    }
                    .buttonStyle(.plain)
                    .offset(x: 4, y: -4)
                }
            }
            if let mode {
                WXRadio(title: title, selected: store.config.layoutMode == mode && !isHidden(id)) {
                    store.config.layoutMode = mode
                    store.save()
                }
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "circle")
                        .font(.system(size: 16))
                        .foregroundStyle(Color(white: 0.34))
                    Text(title)
                        .font(.system(size: 14.5))
                        .foregroundStyle(Color(white: 0.62))
                    if chevron {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Color(white: 0.36))
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func toggleHidden(_ id: String) {
        if hidden.contains(id) { hidden.remove(id) } else { hidden.insert(id) }
        Theme.store.set(hidden.joined(separator: ","), forKey: "hiddenKeyboards")
    }
}

// MARK: - 语音转文字

struct VoiceSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showPunctuation = false
    @State private var showShortcut = false

    var body: some View {
        WXPage(title: "语音转文字") {
            // 顶部说明卡
            WXCard(spacing: 0) {
                VStack(spacing: 10) {
                    ZStack {
                        HStack(spacing: 3) {
                            ForEach(0..<11, id: \.self) { i in
                                Capsule()
                                    .fill(Color(white: 0.42))
                                    .frame(width: 2, height: CGFloat(6 + (i % 4) * 4))
                            }
                        }
                        .opacity(0.7)
                        Circle()
                            .fill(Color(white: 0.25))
                            .frame(width: 54, height: 54)
                            .overlay(
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 21))
                                    .foregroundStyle(.white.opacity(0.9))
                            )
                    }
                    .frame(height: 70)

                    HStack(spacing: 8) {
                        Text("Hello").font(.system(size: 13)).foregroundStyle(Color(white: 0.45))
                        Text("你好").font(.system(size: 13)).foregroundStyle(WX.green)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
                .padding(.bottom, 18)

                VStack(alignment: .leading, spacing: 17) {
                    feature("globe", "支持中文、英文及多种方言自由说", info: true)
                    feature("clock", "连续输入不限时长，超长会议轻松记")
                    feature("bubble.left.and.bubble.right", "微信内可免跳转使用语音输入")
                    feature("chart.bar.fill", "下载离线语音，网络不好也能用")
                }
                .padding(.bottom, 4)
            }

            // 免跳转
            WXCard {
                WXNavRow(title: "语音免跳转",
                         subtitle: "快捷唤起或通知栏待机时可免跳转",
                         value: "快捷唤起模式") { showShortcut = true }
            }

            // 标点设置
            WXCard {
                WXNavRow(title: "标点设置", value: "智能添加标点") { showPunctuation = true }
            }

            // 空格语音
            WXCard(spacing: 18) {
                WXToggleRow(title: "按住空格语音转文字",
                            subtitle: "开启后，长按空格键可语音转文字",
                            isOn: $store.config.spaceVoice) { store.save() }
                WXToggleRow(title: "松手直接发送",
                            subtitle: "松手后，将直接发送语音转文字内容",
                            isOn: $store.config.releaseSend) { store.save() }
            }

            // 智能整理
            WXCard {
                WXToggleRow(title: "智能文字整理",
                            subtitle: "自动分段分点、理顺逻辑、去口水词",
                            isOn: $store.config.smartClean) { store.save() }
            }

            // 微信内
            WXCard {
                WXToggleRow(title: "微信内语音免跳转",
                            subtitle: "微信内可直接语音输入，无需跳转 App",
                            isOn: $store.config.wechatVoice) { store.save() }
            }

            // 离线语音
            WXCard {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("离线语音")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                        Text("网络不好也能正常语音转文字")
                            .font(.system(size: 11.5))
                            .foregroundStyle(WX.sub)
                    }
                    Spacer()
                    WXPill(text: store.config.offlineVoice ? "已启用" : "未启用", filled: store.config.offlineVoice) {
                        store.config.offlineVoice.toggle()
                        Theme.save(store.config)
                    }
                }
            }
        }
        .sheet(isPresented: $showPunctuation) { punctuationSheet }
        .sheet(isPresented: $showShortcut) { shortcutSheet }
    }

    private func feature(_ icon: String, _ text: String, info: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.88))
                .frame(width: 24)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
            if info {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(white: 0.4))
            }
            Spacer(minLength: 0)
        }
    }

    private var punctuationSheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    WXCard {
                        WXToggleRow(title: "智能添加标点",
                                    subtitle: "根据停顿与语气自动补全逗号、句号、问号",
                                    isOn: $store.config.autoPunctuation) { store.save() }
                    }
                    WXCard(spacing: 14) {
                        WXTitle(text: "标点偏好")
                        Text("示例：今天下午三点开会 记得带上方案 → 今天下午三点开会，记得带上方案。")
                            .font(.system(size: 12.5))
                            .foregroundStyle(WX.sub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
            }
            .background(WX.page.ignoresSafeArea())
            .navigationTitle("标点设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showPunctuation = false }.foregroundStyle(WX.green)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var shortcutSheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    WXCard {
                        WXToggleRow(title: "语音免跳转",
                                    subtitle: "从快捷指令、通知栏直接唤起键盘语音，不离开当前 App",
                                    isOn: $store.config.voiceNoJump) { store.save() }
                    }
                    WXCard(spacing: 12) {
                        WXTitle(text: "如何开启")
                        Text("1. 打开「设置 → 通用 → 键盘 → LiquidKeys → 允许完全访问」\n2. 键盘内点工具条麦克风即可直接录音，全过程不跳出当前 App\n3. 需要麦克风与语音识别权限，首次使用时在 App 内授权")
                            .font(.system(size: 12.5))
                            .foregroundStyle(WX.sub)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
            }
            .background(WX.page.ignoresSafeArea())
            .navigationTitle("快捷唤起模式")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showShortcut = false }.foregroundStyle(WX.green)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 拼写 Plus

struct SpellPlusPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        WXPage(title: "拼写 Plus") {
            WXCard(spacing: 0) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(LinearGradient(colors: [WX.green, WX.greenDeep],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 26, height: 26)
                        .overlay(Text("P").font(.system(size: 15, weight: .bold)).foregroundStyle(.white))
                    Text("拼写 Plus · 高效输入")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Toggle("", isOn: $store.config.spellPlus)
                        .labelsHidden()
                        .tint(WX.green)
                        .onChange(of: store.config.spellPlus) { on in
                            store.save()
                            if on { enableAll(true) }
                        }
                }
                .padding(.bottom, 4)

                Divider().overlay(WX.line).padding(.vertical, 12)

                VStack(spacing: 17) {
                    item("character.book.closed", "智能拼写", "精准匹配候选词，打字更高效", $store.config.smartSpell)
                    item("square.stack.3d.up", "小程序", "快捷分享书影音、小程序等内容", $store.config.miniProgram)
                    item("face.smiling.inverse", "表情包", "推荐动态表情，聊天氛围拉满", $store.config.stickerPack)
                    item("face.smiling", "Emoji", "无需翻找，打字即可发送 Emoji", $store.config.emojiSuggest)
                    item("textformat.abc.dottedunderline", "颜文字", "智能搭配颜文字，让表达生动有趣", $store.config.kaomoji)
                    item("character.cursor.ibeam", "拼写检查", "及时发现错别字，一键精准改错", $store.config.spellCheck)
                    item("sparkles", "灵动表达", "一键润色或扩写内容", $store.config.livelyExpress)
                    item("text.bubble", "问 AI", "智能回答你输入的问题", $store.config.askAI, info: true)
                    item("wand.and.stars", "文字整理", "将输入的内容整理为更清晰的表达", $store.config.textPolish)
                    item("photo.on.rectangle.angled", "排版成图", "一键排版，轻松出图", $store.config.layoutImage)
                }
            }
        }
    }

    private func item(_ icon: String, _ title: String, _ detail: String,
                      _ binding: Binding<Bool>, info: Bool = false) -> some View {
        WXToggleRow(title: title, subtitle: detail, icon: icon, isOn: binding,
                    onChange: { store.save() })
    }

    private func enableAll(_ on: Bool) {
        store.config.smartSpell = on
        store.config.miniProgram = on
        store.config.stickerPack = on
        store.config.emojiSuggest = on
        store.config.kaomoji = on
        store.config.spellCheck = on
        store.config.livelyExpress = on
        store.config.askAI = on
        store.config.textPolish = on
        store.config.layoutImage = on
        store.save()
    }
}

// MARK: - 单机模式

struct OfflinePage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        WXPage(title: "单机模式") {
            WXCard(spacing: 0) {
                phoneArt
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 22)

                VStack(alignment: .leading, spacing: 18) {
                    bullet("airplane", "无需联网，单机离线使用")
                    bullet("doc.plaintext", "确保高效输入，打字效率不降低")
                    bullet("wifi.slash", "不支持语音输入、跨设备等联网功能")
                }
                .padding(.bottom, 4)
            }

            WXGreenButton(title: store.config.offlineMode ? "关闭单机模式" : "开启单机模式",
                          subtitle: store.config.offlineMode
                            ? "关闭后将恢复语音与跨设备能力"
                            : "启用单机模式需额外下载词库到本地") {
                store.config.offlineMode.toggle()
                store.save()
            }
            .padding(.top, 2)

            Text("单机模式下，键盘只使用随安装包内置的 4200 条词库与本地学习记录，不发起任何网络请求。")
                .font(.system(size: 11.5))
                .foregroundStyle(Color(white: 0.42))
                .padding(.horizontal, 4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var phoneArt: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(white: 0.42), lineWidth: 1)
                .frame(width: 74, height: 116)

            VStack(spacing: 4) {
                Image(systemName: "airplane")
                    .font(.system(size: 19))
                    .foregroundStyle(Color(white: 0.72))
                    .offset(x: 6)
                VStack(spacing: 2.5) {
                    ForEach(0..<3, id: \.self) { r in
                        HStack(spacing: 2.5) {
                            ForEach(0..<(r == 2 ? 4 : 6), id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(Color(white: 0.42))
                                    .frame(width: 7, height: 7)
                            }
                        }
                    }
                }
                .padding(.top, 6)
            }
        }
    }

    private func bullet(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.88))
                .frame(width: 24)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.92))
            Spacer(minLength: 0)
        }
    }
}

// MARK: - 换机助手（二维码同步）

struct SyncPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showScanner = false
    @State private var showDone = false
    @State private var resultText = ""
    @State private var payload: String = ""

    var body: some View {
        WXPage(title: "换机助手") {
            WXCard(spacing: 0) {
                VStack(spacing: 14) {
                    if let img = QRCode.image(from: payload, scale: 12) {
                        Image(uiImage: img)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 208, height: 208)
                            .padding(12)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 6))
                    }
                    VStack(spacing: 5) {
                        Text("打开另一台设备")
                        Text("扫描以上二维码进行同步")
                    }
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                    Text("在另外一台设备中的「最新版本 LiquidKeys App → 换机助手 → 扫一扫」扫描该二维码")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WX.sub)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }

            WXGreenButton(title: "扫一扫") {
                showScanner = true
            }

            WXCard {
                Text("本次将同步两部设备的个人词库、基础设置、常用语、功能使用记录、关联的跨设备等")
                    .font(.system(size: 12))
                    .foregroundStyle(WX.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { payload = Backups.makePayload() }
        .sheet(isPresented: $showScanner) {
            QRScannerSheet { code in
                showScanner = false
                let ok = Backups.apply(payload: code)
                resultText = ok ? "同步完成，已导入设置与常用语" : "二维码无法识别，请确认来自 LiquidKeys"
                showDone = true
                if ok {
                    store.reload()
                    payload = Backups.makePayload()
                }
            }
        }
        .alert(isPresented: $showDone) {
            Alert(title: Text("换机助手"), message: Text(resultText),
                  dismissButton: .default(Text("好")))
        }
    }
}

// MARK: - 扫码

struct QRScannerSheet: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    @Environment(\.presentationMode) private var presentation

    func makeUIViewController(context: Context) -> QRScannerController {
        let vc = QRScannerController()
        vc.onCode = { code in
            onCode(code)
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: QRScannerController, context: Context) {}
}

final class QRScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var handled = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        title = "扫一扫"

        let close = UIButton(type: .system)
        close.setTitle("关闭", for: .normal)
        close.setTitleColor(.white, for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(close)
        NSLayoutConstraint.activate([
            close.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            close.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
        ])

        let label = UILabel()
        label.text = "将二维码放入框内，即可自动同步"
        label.textColor = UIColor(white: 0.8, alpha: 1)
        label.font = .systemFont(ofSize: 13)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
        ])

        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    private func configureSession() {
        guard let device = AVCaptureDevice.default(for: .video) else { return }
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            guard granted, let self else { return }
            DispatchQueue.main.async { self.setup(device: device) }
        }
    }

    private func setup(device: AVCaptureDevice) {
        guard let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        if session.canAddInput(input) { session.addInput(input) }
        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
        }
        session.commitConfiguration()

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard !handled,
              let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = obj.stringValue else { return }
        handled = true
        session.stopRunning()
        onCode?(value)
    }

    @objc private func closeTapped() {
        session.stopRunning()
        dismiss(animated: true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning { session.stopRunning() }
    }
}

// MARK: - 换机备份

enum Backups {
    private static let keys = [
        "layoutMode", "showNumberRow", "candidateFontSize", "floatingBar", "showEmojiRow",
        "numberPadNineStyle", "slideInputBoth", "nineSidebarNumber", "splitKeyMode", "pinyinInField",
        "keySound", "haptic", "keyBubble", "keyVolume", "hapticLevel",
        "smartSpace", "fuzzyPinyin", "autoCapitalize", "autoPunctuation",
        "doubleSpacePeriod", "autoCorrect", "nextWordPredict", "traditional",
        "voiceNoJump", "spaceVoice", "releaseSend", "smartClean", "wechatVoice", "offlineVoice",
        "spellPlus", "smartSpell", "miniProgram", "stickerPack", "emojiSuggest", "kaomoji",
        "spellCheck", "livelyExpress", "askAI", "textPolish", "layoutImage",
        "clipboardHistory", "offlineMode", "oneHand", "backgroundStyle", "keyHeight"
    ]

    static func makePayload() -> String {
        let d = Theme.store
        var settings: [String: Any] = [:]
        for k in keys {
            if let v = d.object(forKey: k) { settings[k] = v }
        }
        let phrases = PhraseStore.shared.items
        let clip = Array(ClipboardStore.shared.items.prefix(10))
        var obj: [String: Any] = ["v": 1, "s": settings, "p": phrases, "c": clip]
        var data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data()
        if data.count > 1800 {
            obj["p"] = Array(phrases.prefix(10))
            obj["c"] = Array(clip.prefix(3))
            data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data()
        }
        return "LK1:" + data.base64EncodedString()
    }

    @discardableResult
    static func apply(payload: String) -> Bool {
        guard payload.hasPrefix("LK1:") else { return false }
        let b64 = String(payload.dropFirst(4))
        guard let data = Data(base64Encoded: b64),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        if let settings = obj["s"] as? [String: Any] {
            for (k, v) in settings where keys.contains(k) {
                Theme.store.set(v, forKey: k)
            }
        }
        if let p = obj["p"] as? [String] { PhraseStore.shared.replaceAll(p) }
        if let c = obj["c"] as? [String] { ClipboardStore.shared.replaceAll(c) }
        return true
    }
}

// MARK: - AI 服务配置

struct AISettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showKey = false

    var body: some View {
        WXPage(title: "AI 服务") {
            WXCard(spacing: 14) {
                WXTitle(text: "接口（OpenAI 兼容）")
                field("接口地址", text: $store.config.aiBaseURL, placeholder: "https://api.openai.com/v1")
                field("模型", text: $store.config.aiModel, placeholder: "gpt-4o-mini")
                VStack(alignment: .leading, spacing: 5) {
                    Text("密钥").font(.system(size: 12)).foregroundStyle(WX.sub)
                    HStack {
                        Group {
                            if showKey {
                                TextField("sk-...", text: $store.config.aiKey)
                            } else {
                                SecureField("sk-...", text: $store.config.aiKey)
                            }
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(size: 13))
                        .foregroundStyle(.white)

                        Button(showKey ? "隐藏" : "显示") { showKey.toggle() }
                            .font(.system(size: 12))
                            .foregroundStyle(WX.green)
                    }
                    .padding(10)
                    .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 9))
                }
                WXGreenButton(title: "保存") { store.save() }
            }

            WXCard(spacing: 10) {
                Text("「边写边译」「问 AI」「文字整理」使用这里的配置；未填写密钥时，翻译会尝试免密钥的公共接口，可能不可用。")
                    .font(.system(size: 12))
                    .foregroundStyle(WX.sub)
                    .fixedSize(horizontal: false, vertical: true)
                Text("密钥只保存在本机，不会上传。所有请求直接发往你填写的接口地址。")
                    .font(.system(size: 12))
                    .foregroundStyle(WX.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 12)).foregroundStyle(WX.sub)
            TextField(placeholder, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .padding(10)
                .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 9))
        }
    }
}

// MARK: - AI 录音笔

final class SpeechRecorder: ObservableObject {
    @Published var text = ""
    @Published var isRecording = false
    @Published var error: String?

    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func start() {
        error = nil
        text = ""
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    self.error = "未授权语音识别"
                    return
                }
                self.begin()
            }
        }
    }

    private func begin() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            req.addsPunctuation = true
            request = req

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                req.append(buffer)
            }
            engine.prepare()
            try engine.start()

            task = recognizer?.recognitionTask(with: req) { [weak self] result, err in
                guard let self else { return }
                DispatchQueue.main.async {
                    if let result {
                        self.text = result.bestTranscription.formattedString
                    }
                    if err != nil { self.stop() }
                }
            }
            isRecording = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isRecording = false
    }
}

struct RecorderPage: View {
    @StateObject private var recorder = SpeechRecorder()

    var body: some View {
        WXPage(title: "AI 录音笔") {
            WXCard(spacing: 14) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(recorder.isRecording ? Color.red : Color(white: 0.3))
                        .frame(width: 8, height: 8)
                    Text(recorder.isRecording ? "正在录音…" : "待机")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        recorder.isRecording ? recorder.stop() : recorder.start()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                            Text(recorder.isRecording ? "停止" : "开始")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 34)
                        .background(recorder.isRecording ? Color.red : WX.green, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                ScrollView {
                    Text(recorder.text.isEmpty ? "识别出的文字会显示在这里，可随时复制或分享。" : recorder.text)
                        .font(.system(size: 14))
                        .foregroundStyle(recorder.text.isEmpty ? WX.sub : .white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(minHeight: 170)

                if let e = recorder.error {
                    Text(e).font(.system(size: 11)).foregroundStyle(.red)
                }

                HStack(spacing: 12) {
                    Button("复制") { UIPasteboard.general.string = recorder.text }
                        .buttonStyle(.bordered)
                        .tint(WX.green)
                        .disabled(recorder.text.isEmpty)

                    ShareLink(item: recorder.text) {
                        Label("分享", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                    .tint(WX.green)
                    .disabled(recorder.text.isEmpty)
                    Spacer()
                }
            }

            Text("录音在本机完成转写，不保存音频文件；识别结果可直接复制或分享。")
                .font(.system(size: 11.5))
                .foregroundStyle(Color(white: 0.42))
                .padding(.horizontal, 4)
        }
    }
}

// MARK: - 隔空传送

struct AirDropPage: View {
    var body: some View {
        WXPage(title: "隔空传送") {
            WXCard {
                HStack(spacing: 14) {
                    Image(systemName: "rectangle.connected.to.line.below")
                        .font(.system(size: 26))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("关联其他设备")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                        Text("关联后即可互传文件")
                            .font(.system(size: 11.5))
                            .foregroundStyle(WX.sub)
                    }
                    Spacer()
                    WXPill(text: "去关联") {}
                }
            }

            WXCard {
                NavigationLink {
                    AirDropSendPage()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "paperplane")
                            .font(.system(size: 26))
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(width: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("传给其他人")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                            Text("无需流量，快速收发照片、视频和文件")
                                .font(.system(size: 11.5))
                                .foregroundStyle(WX.sub)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(white: 0.36))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Text("使用系统分享面板（隔空投送 / 信息 / 邮件）发送，文件不经过任何服务器。")
                .font(.system(size: 11.5))
                .foregroundStyle(Color(white: 0.42))
                .padding(.horizontal, 4)
        }
    }
}

struct AirDropSendPage: View {
    @State private var draft = ""

    var body: some View {
        WXPage(title: "传给其他人") {
            WXCard(spacing: 14) {
                TextEditor(text: $draft)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .scrollContentBackground(.hidden)
                    .frame(height: 130)
                    .padding(8)
                    .background(Color(white: 0.175), in: RoundedRectangle(cornerRadius: 9))

                ShareLink(item: draft) {
                    Text("通过隔空投送 / 其他 App 发送")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(WX.green, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(draft.isEmpty)
                .opacity(draft.isEmpty ? 0.45 : 1)
            }
        }
    }
}
