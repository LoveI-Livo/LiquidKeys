import UIKit

/// 本地文本处理工具：文字整理、字体滤镜、颜文字、排版成图。
/// 全部离线完成，不产生任何网络请求。
enum TextTools {

    // MARK: - 文字整理

    /// 去除多余空格与空行、统一标点、中英文之间加空格。
    static func normalize(_ input: String) -> String {
        var s = input.replacingOccurrences(of: "\r\n", with: "\n")
        // 全角空格转半角
        s = s.replacingOccurrences(of: "\u{3000}", with: " ")
        // 连续空格压成一个
        while s.contains("  ") { s = s.replacingOccurrences(of: "  ", with: " ") }
        // 连续空行压成一个
        while s.contains("\n\n\n") { s = s.replacingOccurrences(of: "\n\n\n", with: "\n\n") }
        // 行首行尾空白
        s = s.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
        // 中文语境下的英文标点转中文
        s = replaceHalfWidthPunctuation(s)
        // 中英文之间加空格
        s = insertSpaceBetweenCJKAndLatin(s)
        return s
    }

    private static func replaceHalfWidthPunctuation(_ s: String) -> String {
        var out = ""
        let chars = Array(s)
        for (i, c) in chars.enumerated() {
            let prevIsCJK = i > 0 && isCJK(chars[i - 1])
            let nextIsCJK = i + 1 < chars.count && isCJK(chars[i + 1])
            switch c {
            case "," where prevIsCJK || nextIsCJK: out.append("，")
            case "." where prevIsCJK && nextIsCJK: out.append("。")
            case "?" where prevIsCJK || nextIsCJK: out.append("？")
            case "!" where prevIsCJK || nextIsCJK: out.append("！")
            case ":" where prevIsCJK || nextIsCJK: out.append("：")
            case ";" where prevIsCJK || nextIsCJK: out.append("；")
            case "(" where nextIsCJK: out.append("（")
            case ")" where prevIsCJK: out.append("）")
            default: out.append(c)
            }
        }
        return out
    }

    private static func insertSpaceBetweenCJKAndLatin(_ s: String) -> String {
        var out = ""
        let chars = Array(s)
        for (i, c) in chars.enumerated() {
            out.append(c)
            guard i + 1 < chars.count else { continue }
            let n = chars[i + 1]
            if (isCJK(c) && isLatin(n)) || (isLatin(c) && isCJK(n)) {
                out.append(" ")
            }
        }
        return out
    }

    private static func isCJK(_ c: Character) -> Bool {
        guard let v = c.unicodeScalars.first?.value else { return false }
        return (0x4E00...0x9FFF).contains(v) || (0x3400...0x4DBF).contains(v)
    }

    private static func isLatin(_ c: Character) -> Bool {
        guard let v = c.unicodeScalars.first?.value else { return false }
        return (0x41...0x5A).contains(v) || (0x61...0x7A).contains(v) || (0x30...0x39).contains(v)
    }

    // MARK: - 字体滤镜

    enum FontStyle: String, CaseIterable, Identifiable {
        case bold, italic, mono, fullwidth, circle
        var id: String { rawValue }
        var title: String {
            switch self {
            case .bold:      return "粗体"
            case .italic:    return "斜体"
            case .mono:      return "等宽"
            case .fullwidth: return "全角"
            case .circle:    return "圈字"
            }
        }
    }

    static func apply(_ style: FontStyle, to text: String) -> String {
        let (upperBase, lowerBase): (UInt32, UInt32)
        switch style {
        case .bold:      (upperBase, lowerBase) = (0x1D400, 0x1D41A)
        case .italic:    (upperBase, lowerBase) = (0x1D434, 0x1D44E)
        case .mono:      (upperBase, lowerBase) = (0x1D670, 0x1D68A)
        case .fullwidth: (upperBase, lowerBase) = (0xFF21, 0xFF41)
        case .circle:    (upperBase, lowerBase) = (0x24B6, 0x24D0)
        }
        var out = ""
        for c in text {
            guard let v = c.unicodeScalars.first?.value, c.unicodeScalars.count == 1 else {
                out.append(c); continue
            }
            if (0x41...0x5A).contains(v), let u = Unicode.Scalar(upperBase + (v - 0x41)) {
                out.append(Character(u))
            } else if (0x61...0x7A).contains(v), let u = Unicode.Scalar(lowerBase + (v - 0x61)) {
                out.append(Character(u))
            } else if style == .fullwidth, (0x30...0x39).contains(v), let u = Unicode.Scalar(0xFF10 + (v - 0x30)) {
                out.append(Character(u))
            } else {
                out.append(c)
            }
        }
        return out
    }

    // MARK: - 灵动表达

    static let kaomoji: [String] = [
        "(๑•̀ㅂ•́)و✧", "( ˘ ³˘)♥", "(๑>◡<๑)", "(╯°□°）╯︵ ┻━┻", "(´･ω･`)",
        "ヾ(≧▽≦*)o", "(￣▽￣)~*", "(｡･ω･｡)ﾉ♡", "Σ(っ °Д °;)っ", "( ͡° ͜ʖ ͡°)",
        "(ง •̀_•́)ง", "orz", "_(:з」∠)_", "(灬ºωº灬)", "(๑´ㅂ`๑)",
        "ヽ(￣ω￣(￣ω￣〃)ゝ", "(≖ᴗ≖)✧", "(๑•́ ₃ •̀๑)", "( ˘ω˘ )", "ヽ(°〇°)ﾉ"
    ]

    // MARK: - 排版成图

    /// 把文字渲染成一张分享图（1080 宽），样式接近阅读卡片。
    static func renderCard(text: String, tint: UIColor, dark: Bool) -> UIImage? {
        let width: CGFloat = 1080
        let padding: CGFloat = 72
        let font = UIFont.systemFont(ofSize: 44, weight: .regular)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 14
        paragraph.paragraphSpacing = 10
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: dark ? UIColor.white : UIColor(white: 0.1, alpha: 1),
            .paragraphStyle: paragraph
        ]
        let textWidth = width - padding * 2
        let bounding = (text as NSString).boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attrs, context: nil)
        let height = max(600, ceil(bounding.height) + padding * 2 + 150)

        let size = CGSize(width: width, height: height)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let bg = dark ? UIColor(white: 0.08, alpha: 1) : UIColor.white
            bg.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            // 顶部色条
            tint.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 12))

            (text as NSString).draw(
                with: CGRect(x: padding, y: padding, width: textWidth, height: bounding.height),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs, context: nil)

            // 页脚
            let footer: NSString = "LiquidKeys"
            let fAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26, weight: .semibold),
                .foregroundColor: tint
            ]
            let fSize = footer.size(withAttributes: fAttrs)
            footer.draw(at: CGPoint(x: padding, y: height - padding - fSize.height), withAttributes: fAttrs)
        }
    }
}
