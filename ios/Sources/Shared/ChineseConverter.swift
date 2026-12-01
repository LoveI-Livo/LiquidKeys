import Foundation

/// 简体 / 繁体转换，纯本地，基于内置常用字对照表。
enum ChineseConverter {

    static func toTraditional(_ text: String) -> String {
        String(text.map { ChineseTable.s2t[$0] ?? $0 })
    }

    static func toSimplified(_ text: String) -> String {
        String(text.map { ChineseTable.t2s[$0] ?? $0 })
    }

    /// 按开关决定输出
    static func convert(_ text: String, traditional: Bool) -> String {
        traditional ? toTraditional(text) : text
    }
}
