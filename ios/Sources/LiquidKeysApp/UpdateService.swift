import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - 语义化版本

struct ReleaseVersion: Comparable, Hashable, CustomStringConvertible {
    let major: Int
    let minor: Int
    let patch: Int

    init(_ major: Int, _ minor: Int, _ patch: Int) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    /// 解析 "v1.0.0" / "1.0" / "1.2.3-beta" 等写法，无法解析返回 nil。
    static func parse(_ raw: String) -> ReleaseVersion? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("v") || text.hasPrefix("V") { text.removeFirst() }
        // 去掉预发布后缀与构建号
        if let cut = text.firstIndex(where: { $0 == "-" || $0 == "+" }) {
            text = String(text[text.startIndex..<cut])
        }
        let parts = text.split(separator: ".").map(String.init)
        guard let first = parts.first, let major = Int(first) else { return nil }
        let minor = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
        let patch: Int
        if parts.count > 2 {
            let digits = parts[2].prefix(while: { $0.isNumber })
            patch = Int(digits) ?? 0
        } else {
            patch = 0
        }
        return ReleaseVersion(major, minor, patch)
    }

    var description: String { "\(major).\(minor).\(patch)" }

    static func < (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        return lhs.patch < rhs.patch
    }

    static func == (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        lhs.major == rhs.major && lhs.minor == rhs.minor && lhs.patch == rhs.patch
    }
}

// MARK: - 远端发布

struct RemoteAsset: Identifiable, Hashable {
    let name: String
    let url: URL
    let size: Int
    var id: String { name }
}

struct RemoteRelease: Identifiable, Hashable {
    let tag: String
    let version: ReleaseVersion
    let title: String
    let notes: String
    let page: URL
    let assets: [RemoteAsset]

    var id: String { tag }

    /// 面向 iOS 的可用资产（本项目为未签名构建，仅作源码/验证用途）
    var preferredAsset: RemoteAsset? {
        assets.first { $0.name.lowercased().hasSuffix(".ipa") }
            ?? assets.first { $0.name.lowercased().contains("ios") }
    }
}

// MARK: - 检测更新

final class UpdateService: ObservableObject {

    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available(String)      // 新版本号
        case failed(String)         // 失败原因
    }

    static let shared = UpdateService()

    @Published private(set) var status: Status = .idle
    @Published private(set) var latest: RemoteRelease?
    @Published private(set) var lastChecked: Date?

    private let repository = "LoveI-Livo/LiquidKeys"
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let autoCheck = "update_auto_check"
        static let lastSeen = "update_last_seen_version"
        static let lastChecked = "update_last_checked_at"
    }

    private init() {
        lastChecked = defaults.object(forKey: Keys.lastChecked) as? Date
    }

    /// 自动检查开关，默认开启（每次打开应用检查一次，安装动作始终由用户确认）
    var autoCheck: Bool {
        get {
            if defaults.object(forKey: Keys.autoCheck) == nil { return true }
            return defaults.bool(forKey: Keys.autoCheck)
        }
        set { defaults.set(newValue, forKey: Keys.autoCheck) }
    }

    /// 当前安装版本
    var installedVersion: ReleaseVersion? {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? ReleaseHistory.current.version
        return ReleaseVersion.parse(short)
    }

    /// 检查更新。已是最新时 status = .upToDate，有新版本时 status = .available(版本号)
    @MainActor
    func check() async {
        guard status != .checking else { return }
        status = .checking
        do {
            var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(repository)/releases?per_page=20")!)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("LiquidKeys-iOS", forHTTPHeaderField: "User-Agent")
            request.timeoutInterval = 20

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw UpdateError.message("网络返回异常")
            }
            guard (200..<300).contains(http.statusCode) else {
                throw UpdateError.message("更新服务返回 \(http.statusCode)")
            }

            let releases = Self.decodeReleases(from: data)
            guard let newest = releases.first else {
                throw UpdateError.message("暂未发布可用版本")
            }

            latest = newest
            lastChecked = Date()
            defaults.set(lastChecked, forKey: Keys.lastChecked)

            if let installed = installedVersion, newest.version > installed {
                status = .available(newest.version.description)
            } else {
                status = .upToDate
            }
        } catch {
            let text = (error as? UpdateError)?.text ?? "无法连接更新服务，请检查网络"
            status = .failed(text)
        }
    }

    /// 打开 Release 页面（未签名 iOS 包需自行签名安装，故跳转说明页而非直接安装）
    @MainActor
    func openReleasePage() {
        let url = latest?.page ?? URL(string: "https://github.com/\(repository)/releases")!
        #if canImport(UIKit)
        UIApplication.shared.open(url)
        #endif
    }

    // MARK: - 更新说明已读状态

    /// 上次读过的版本号；用于「首次安装 / 升级后」自动展示当前版本更新内容
    var lastSeenVersion: String? {
        defaults.string(forKey: Keys.lastSeen)
    }

    func markReleaseNotesSeen(_ version: String) {
        defaults.set(version, forKey: Keys.lastSeen)
    }

    /// 是否需要展示更新说明（从未读过，或读过的版本低于当前版本）
    var shouldPresentReleaseNotes: Bool {
        guard let seen = lastSeenVersion else { return true }
        return seen != ReleaseHistory.current.version
    }

    // MARK: - 解析

    private static func decodeReleases(from data: Data) -> [RemoteRelease] {
        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        var result: [RemoteRelease] = []
        for item in raw {
            guard let tag = item["tag_name"] as? String,
                  let version = ReleaseVersion.parse(tag) else { continue }
            // 跳过草稿与预发布
            if (item["draft"] as? Bool) == true { continue }
            if (item["prerelease"] as? Bool) == true { continue }

            let title = (item["name"] as? String)?.isEmpty == false ? (item["name"] as! String) : tag
            let notes = (item["body"] as? String) ?? ""
            let pageString = (item["html_url"] as? String) ?? "https://github.com/LoveI-Livo/LiquidKeys/releases"
            let page = URL(string: pageString) ?? URL(string: "https://github.com/LoveI-Livo/LiquidKeys/releases")!

            var assets: [RemoteAsset] = []
            if let rawAssets = item["assets"] as? [[String: Any]] {
                for a in rawAssets {
                    guard let name = a["name"] as? String,
                          let urlString = a["browser_download_url"] as? String,
                          let url = URL(string: urlString) else { continue }
                    let size = (a["size"] as? Int) ?? 0
                    assets.append(RemoteAsset(name: name, url: url, size: size))
                }
            }

            result.append(RemoteRelease(tag: tag, version: version, title: title,
                                        notes: notes, page: page, assets: assets))
        }
        return result.sorted { $0.version > $1.version }
    }
}

enum UpdateError: Error {
    case message(String)
    var text: String {
        switch self {
        case .message(let m): return m
        }
    }
}
