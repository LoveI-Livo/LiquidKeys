import Foundation

// MARK: - 反馈持久化（App Group 共享模型）

struct FeedbackItem: Codable {
    var rating: Int
    var type: String
    var text: String
    var date: Date
}

enum FeedbackStore {
    private static let key = "feedback_queue"

    static func enqueue(_ item: FeedbackItem) {
        var arr = load()
        arr.append(item)
        if let data = try? JSONEncoder().encode(arr) {
            Theme.store.set(data, forKey: key)
        }
    }

    static func load() -> [FeedbackItem] {
        guard let data = Theme.store.data(forKey: key),
              let arr = try? JSONDecoder().decode([FeedbackItem].self, from: data) else { return [] }
        return arr
    }

    static func clear() {
        Theme.store.removeObject(forKey: key)
    }
}
