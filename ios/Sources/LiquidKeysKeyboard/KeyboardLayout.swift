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
        case feedback        // 反馈
    }

    var kind: Kind
    var label: String = ""
    var secondaryLabel: String? = nil
    var width: CGFloat = 1.0      // 以单位宽度计
    var isSpecial: Bool { kind != .character }

    static func char(_ s: String, secondary: String? = nil, width: CGFloat = 1.0) -> KeyModel {
        KeyModel(kind: .character, label: s, secondaryLabel: secondary, width: width)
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

    static func letters(shifted: Bool, capsLock: Bool) -> KeyboardPage {
        let up = shifted || capsLock
        func row1() -> [KeyModel] {
            ["q","w","e","r","t","y","u","i","o","p"].map {
                .char(up ? $0.uppercased() : $0)
            }
        }
        func row2() -> [KeyModel] {
            ["a","s","d","f","g","h","j","k","l"].map {
                .char(up ? $0.uppercased() : $0)
            }
        }
        func row3() -> [KeyModel] {
            var r: [KeyModel] = [.special(.shift, label: capsLock ? "⇪" : (shifted ? "⬆" : "⇧"), width: 1.4)]
            ["z","x","c","v","b","n","m"].forEach { r.append(.char(up ? $0.uppercased() : $0)) }
            r.append(.special(.delete, label: "⌫", width: 1.4))
            return r
        }
        func row4() -> [KeyModel] {
            [
                .special(.numbers, label: "123", width: 1.4),
                .special(.emoji, label: "☺", width: 1.0),
                .special(.mic, label: "🎤", width: 1.0),
                .special(.space, label: "空格", width: 3.6),
                .special(.feedback, label: "反馈", width: 1.2),
                .special(.return, label: "换行", width: 1.5),
            ]
        }
        return KeyboardPage(rows: [row1(), row2(), row3(), row4()])
    }

    static func numbers() -> KeyboardPage {
        let rows: [[KeyModel]] = [
            ["1","2","3","4","5","6","7","8","9","0"].map { .char($0) },
            ["-","/",":",";","(",")","¥","&","@","\""].map { .char($0) },
            [.special(.symbols, label: "#+=", width: 1.4),
             .char("."), .char(","), .char("?"), .char("!"), .char("'"),
             .special(.delete, label: "⌫", width: 1.4)],
            [.special(.letters, label: "ABC", width: 1.6),
             .special(.emoji, label: "☺", width: 1.0),
             .special(.mic, label: "🎤", width: 1.0),
             .special(.space, label: "空格", width: 3.0),
             .special(.feedback, label: "反馈", width: 1.2),
             .special(.return, label: "换行", width: 1.6)],
        ]
        return KeyboardPage(rows: rows)
    }

    static func symbols() -> KeyboardPage {
        let rows: [[KeyModel]] = [
            ["[","]","{","}","#","%","^","*","+","="].map { .char($0) },
            ["_","\\","|","~","<",">","€","£","·","•"].map { .char($0) },
            [.special(.numbers, label: "123", width: 1.4),
             .char("."), .char(","), .char("?"), .char("!"), .char("'"),
             .special(.delete, label: "⌫", width: 1.4)],
            [.special(.letters, label: "ABC", width: 1.6),
             .special(.emoji, label: "☺", width: 1.0),
             .special(.mic, label: "🎤", width: 1.0),
             .special(.space, label: "空格", width: 3.0),
             .special(.feedback, label: "反馈", width: 1.2),
             .special(.return, label: "换行", width: 1.6)],
        ]
        return KeyboardPage(rows: rows)
    }

    /// 顶部工具栏右侧的动作按钮
    static let emojiQuickRow: [String] = ["😀","😂","🥰","😍","🤔","😅","👍","🙏","🎉","❤️","🔥","✨"]
}
