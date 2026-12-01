import UIKit

/// 剪贴板历史（最多 30 条，本地存储，不上传）。
/// 读取系统剪贴板需要「允许完全访问」，未开启时这里仍可展示已保存的内容。
final class ClipboardStore {

    static let shared = ClipboardStore()

    private let storageKey = "lq.clipboard.items"
    private let limit = 30
    private var cache: [String] = []

    private init() {
        cache = (UserDefaults.standard.array(forKey: storageKey) as? [String]) ?? []
    }

    var items: [String] { cache }

    func add(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count <= 2000 else { return }
        guard cache.first != t else { return }
        cache.removeAll { $0 == t }
        cache.insert(t, at: 0)
        if cache.count > limit { cache.removeLast(cache.count - limit) }
        persist()
    }

    func remove(_ text: String) {
        cache.removeAll { $0 == text }
        persist()
    }

    func clear() {
        cache.removeAll()
        persist()
    }

    /// 换机助手指定的整组覆盖
    func replaceAll(_ list: [String]) {
        cache = Array(list.prefix(limit))
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(cache, forKey: storageKey)
    }
}
