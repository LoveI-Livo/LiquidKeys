import UIKit

/// 单个按键模型
struct KeyModel {
    enum Kind {
        case character       // 字母/符号
        case shift
        case delete
        case `return`
        case space
        case globe
        case numbers         // 123
        case symbols         // #+=
        case letters         // ABC 返回
        case emoji
        case mic             // 语音
        case language        // 中 / 英
        case comma           // 中英文逗号
        case split           // 分词（拼音音节分隔）
    }

    var kind: Kind
    var label: String = ""
    var secondaryLabel: String? = nil
    /// 键帽左上角小字，如 Q 键上的 1
    var cornerLabel: String? = nil
    var width: CGFloat = 1.0      // 以单位宽度计
    var isSpecial: Bool { kind != .character }

    static func char(_ s: String, secondary: String? = nil, corner: String? = nil, width: CGFloat = 1.0) -> KeyModel {
        KeyModel(kind: .character, label: s, secondaryLabel: secondary, cornerLabel: corner, width: width)
    }
    static func special(_ k: Kind, label: String, width: CGFloat = 1.5, secondary: String? = nil) -> KeyModel {
        KeyModel(kind: k, label: label, secondaryLabel: secondary, width: width)
    }
}

/// 键盘页面：行 -> 键
struct KeyboardPage {
    var rows: [[KeyModel]]
}

/// 布局生成器：字母、数字、符号三种页面，支持 shift / caps。
enum KeyboardLayout {

    /// 全键盘。
    /// `showNumberRow` 为真时数字不再单独占一行，而是像微信输入法那样做成键帽左上角小标，
    /// 上滑字母键即可输入对应数字。
    static func letters(shifted: Bool, capsLock: Bool, showNumberRow: Bool = true,
                        splitKey: Bool = false, slideSymbols: Bool = false) -> KeyboardPage {
        let up = shifted || capsLock
        let digits = ["1","2","3","4","5","6","7","8","9","0"]
        let symbols2 = ["-","/",":",";","(",")","~","\"","\""]
        let symbols3 = ["@",".","#","`","?","!","…"]
        func row1() -> [KeyModel] {
            ["q","w","e","r","t","y","u","i","o","p"].enumerated().map { i, ch in
                .char(up ? ch.uppercased() : ch,
                      corner: showNumberRow ? digits[i] : nil)
            }
        }
        func row2() -> [KeyModel] {
            ["a","s","d","f","g","h","j","k","l"].enumerated().map { i, ch in
                .char(up ? ch.uppercased() : ch,
                      corner: slideSymbols ? symbols2[i] : nil)
            }
        }
        func row3() -> [KeyModel] {
            var r: [KeyModel] = [
                splitKey
                ? .special(.split, label: "词", width: 1.35)
                : .special(.shift, label: capsLock ? "⇪" : (shifted ? "⬆" : "⇧"), width: 1.35)
            ]
            ["z","x","c","v","b","n","m"].enumerated().forEach { i, ch in
                r.append(.char(up ? ch.uppercased() : ch,
                               corner: slideSymbols ? symbols3[i] : nil))
            }
            r.append(.special(.delete, label: "⌫", width: 1.35))
            return r
        }
        func row4() -> [KeyModel] {
            [
                .special(.numbers, label: "123", width: 1.3),
                .special(.emoji, label: "☺", width: 0.95),
                .special(.comma, label: "，", width: 0.95),
                .special(.space, label: "🎤", width: 3.6),
                .special(.language, label: "中", width: 1.1),
                .special(.return, label: "完成", width: 1.35),
            ]
        }
        return KeyboardPage(rows: [row1(), row2(), row3(), row4()])
    }

    /// 九宫格（T9）：2-9 字母组，0 为空格，底部功能键。
    static func nine(numberSidebar: Bool = false) -> KeyboardPage {
        func digit(_ n: String, _ letters: String) -> KeyModel {
            KeyModel(kind: .character, label: n, secondaryLabel: letters.isEmpty ? nil : letters, width: 1)
        }
        // 左侧竖栏（拼音符号 / 数字），宽度较窄，逐行排列
        let pinyinSide = ["，", "。", "？", "！"]
        let numberSide = ["@", "%", "-", "+"]
        let side = numberSidebar ? numberSide : pinyinSide

        func withSide(_ row: [KeyModel], _ index: Int) -> [KeyModel] {
            var r = row
            r.insert(.char(side[index], width: 0.62), at: 0)
            return r
        }

        let r1 = withSide([digit("1", ""), digit("2", "ABC"), digit("3", "DEF")], 0)
        let r2 = withSide([digit("4", "GHI"), digit("5", "JKL"), digit("6", "MNO")], 1)
        let r3 = withSide([digit("7", "PQRS"), digit("8", "TUV"), digit("9", "WXYZ")], 2)
        var r4: [KeyModel] = [
            .char(side[3], width: 0.62),
            .special(.numbers, label: "123", width: 1.05),
            digit("0", "空格"),
            .special(.language, label: "中", width: 0.95),
            .special(.delete, label: "⌫", width: 1.05),
            .special(.return, label: "换行", width: 1.15),
        ]
        r4 = r4
        return KeyboardPage(rows: [r1, r2, r3, r4])
    }

    static func numbers(nineStyle: Bool = false) -> KeyboardPage {
        if nineStyle {
            let rows: [[KeyModel]] = [
                [.char("1"), .char("2"), .char("3")],
                [.char("4"), .char("5"), .char("6")],
                [.char("7"), .char("8"), .char("9")],
                [.special(.letters, label: "ABC", width: 1),
                 .char("0"),
                 .special(.delete, label: "⌫", width: 1)],
            ]
            return KeyboardPage(rows: rows)
        }
        let rows: [[KeyModel]] = [
            ["1","2","3","4","5","6","7","8","9","0"].map { .char($0) },
            ["-","/",":",";","(",")","¥","&","@","\""].map { .char($0) },
            [.special(.symbols, label: "#+=", width: 1.35),
             .char("."), .char(","), .char("?"), .char("!"), .char("'"),
             .special(.delete, label: "⌫", width: 1.35)],
            [.special(.letters, label: "ABC", width: 1.4),
             .special(.emoji, label: "☺", width: 0.95),
             .special(.comma, label: "，", width: 0.95),
             .special(.space, label: "🎤", width: 3.2),
             .special(.return, label: "完成", width: 1.4)],
        ]
        return KeyboardPage(rows: rows)
    }

    static func symbols() -> KeyboardPage {
        let rows: [[KeyModel]] = [
            ["[","]","{","}","#","%","^","*","+","="].map { .char($0) },
            ["_","\\","|","~","<",">","€","£","·","•"].map { .char($0) },
            [.special(.numbers, label: "123", width: 1.35),
             .char("."), .char(","), .char("?"), .char("!"), .char("'"),
             .special(.delete, label: "⌫", width: 1.35)],
            [.special(.letters, label: "ABC", width: 1.4),
             .special(.emoji, label: "☺", width: 0.95),
             .special(.comma, label: "，", width: 0.95),
             .special(.space, label: "🎤", width: 3.2),
             .special(.return, label: "完成", width: 1.4)],
        ]
        return KeyboardPage(rows: rows)
    }

    /// 顶部工具栏右侧的动作按钮
    static let emojiQuickRow: [String] = ["😀","😂","🥰","😍","🤔","😅","👍","🙏","🎉","❤️","🔥","✨"]
}
