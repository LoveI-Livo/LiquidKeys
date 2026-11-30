import Foundation

/// 轻量级中文拼音候选引擎。
/// 说明：完整输入法（如微信输入法）使用大型云+本地拼音词典。这里内置一份常用词库，
/// 支持「拼音全拼 -> 候选词」，并带有一个可扩展的词典加载接口（可放入 lexicon.json 扩展）。
/// 完全离线、无网络请求，保护隐私。
final class PinyinEngine {

    struct Entry {
        let pinyin: String   // 无分隔全拼，如 "nihao"
        let word: String     // 候选词，如 "你好"
        let weight: Int      // 词频权重，越大越靠前
    }

    private var index: [String: [Entry]] = [:]   // 全拼前缀 -> entries
    private var allEntries: [Entry] = []

    static let shared = PinyinEngine()

    private init() {
        loadBuiltin()
        loadExternalLexicon()
    }

    // MARK: - 查询

    /// 根据输入的全拼返回候选词（按权重排序）
    func candidates(for pinyin: String, limit: Int = 20) -> [String] {
        let key = pinyin.lowercased()
        guard !key.isEmpty else { return [] }
        var results: [String] = []
        var seen = Set<String>()

        // 1) 前缀精确/前缀匹配
        for (py, entries) in index where py.hasPrefix(key) {
            for e in entries.sorted(by: { $0.weight > $1.weight }) {
                if seen.insert(e.word).inserted { results.append(e.word) }
                if results.count >= limit { return results }
            }
        }
        // 2) 未命中则做模糊包含匹配（容错）
        if results.isEmpty {
            for e in allEntries.sorted(by: { $0.weight > $1.weight }) where e.pinyin.contains(key) {
                if seen.insert(e.word).inserted { results.append(e.word) }
                if results.count >= limit { break }
            }
        }
        return results
    }

    /// 首字母联想（如输入 "nh" -> 你好）
    func initialCandidates(for initials: String, limit: Int = 10) -> [String] {
        let key = initials.lowercased()
        guard key.count >= 1 else { return [] }
        var results: [String] = []
        var seen = Set<String>()
        for e in allEntries.sorted(by: { $0.weight > $1.weight }) {
            let heads = e.pinyin.split(whereSeparator: { $0.isNumber }).map { String($0.first ?? Character(" ")) }
            // 用简单方式：全拼按声母近似
            let initialsApprox = Self.initials(of: e.pinyin)
            if initialsApprox.hasPrefix(key) {
                if seen.insert(e.word).inserted { results.append(e.word) }
                if results.count >= limit { break }
            }
            _ = heads
        }
        return results
    }

    private static func initials(of pinyin: String) -> String {
        // 极简声母拆分（够用于首字母联想）
        let boundaries = ["zh","ch","sh"]
        var s = pinyin
        var out = ""
        var i = s.startIndex
        while i < s.endIndex {
            var matched = false
            for b in boundaries where s[i...].hasPrefix(b) {
                out.append(b.first!)
                i = s.index(i, offsetBy: b.count)
                matched = true
                break
            }
            if matched { continue }
            out.append(s[i])
            i = s.index(after: i)
        }
        return out
    }

    // MARK: - 词库加载

    private func add(_ pinyin: String, _ word: String, _ weight: Int) {
        let e = Entry(pinyin: pinyin, word: word, weight: weight)
        allEntries.append(e)
        // 建立所有前缀索引，保证输入过程中每一步都能联想
        var prefix = ""
        for ch in pinyin {
            prefix.append(ch)
            index[prefix, default: []].append(e)
        }
    }

    private func loadBuiltin() {
        let data: [(String, String, Int)] = BuiltinLexicon.entries
        for (py, w, wt) in data { add(py, w, wt) }
    }

    private func loadExternalLexicon() {
        // 支持在 App Bundle 或 App Group 目录放置 lexicon.json 扩展词库
        // 格式: [{"pinyin":"nihao","word":"你好","weight":100}, ...]
        var candidates: [URL] = []
        if let url = Bundle.main.url(forResource: "lexicon", withExtension: "json") { candidates.append(url) }
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Theme.appGroup) {
            candidates.append(group.appendingPathComponent("lexicon.json"))
        }
        for url in candidates {
            guard let raw = try? Data(contentsOf: url),
                  let arr = try? JSONSerialization.jsonObject(with: raw) as? [[String: Any]] else { continue }
            for item in arr {
                guard let py = item["pinyin"] as? String,
                      let w = item["word"] as? String else { continue }
                let wt = item["weight"] as? Int ?? 10
                add(py, w, wt)
            }
        }
    }
}

/// 内置常用词库（拼音 -> 词）。覆盖日常高频词，可按需扩充。
enum BuiltinLexicon {
    static let entries: [(String, String, Int)] = [
        ("nihao","你好",100),("nihao","您好",95),("zaijian","再见",95),
        ("xiexie","谢谢",95),("bukeyongqi","不客气",80),("duibuqi","对不起",85),
        ("meiguanxi","没关系",80),("zaoshanghao","早上好",80),("wanshanghao","晚上好",80),
        ("shengri","生日",70),("shengrikuaile","生日快乐",75),("xinniankuaile","新年快乐",70),
        ("wo","我",100),("ni","你",100),("ta","他",95),("ta","她",90),("women","我们",90),
        ("nimen","你们",85),("tamen","他们",85),("shi","是",100),("de","的",100),
        ("le","了",95),("ma","吗",90),("ne","呢",80),("ba","吧",80),("a","啊",70),
        ("zai","在",95),("you","有",95),("mei","没",90),("bu","不",95),("hen","很",85),
        ("hao","好",100),("keyi","可以",90),("yao","要",90),("xiang","想",85),
        ("zhidao","知道",85),("juede","觉得",80),("xihuan","喜欢",80),("ai","爱",85),
        ("mingtian","明天",80),("jintian","今天",85),("zuotian","昨天",80),
        ("xianzai","现在",85),("shijian","时间",80),("dian","点",75),("fen","分",70),
        ("chifan","吃饭",80),("shuijiao","睡觉",75),("gongzuo","工作",80),("xuexi","学习",80),
        ("pengyou","朋友",80),("jiaren","家人",75),("laoshi","老师",75),("xuesheng","学生",75),
        ("gongsi","公司",75),("dianhua","电话",75),("xinxi","信息",75),("xiaoxi","消息",80),
        ("weixin","微信",80),("shouji","手机",80),("diannao","电脑",75),("wangluo","网络",75),
        ("wenti","问题",75),("bangzhu","帮助",75),("zhichi","支持",70),("fankui","反馈",75),
        ("gongneng","功能",70),("shezhi","设置",75),("yuyin","语音",75),("shuru","输入",80),
        ("shurufa","输入法",80),("pinyin","拼音",75),("zhongwen","中文",75),("yingwen","英文",70),
        ("jintianxiangchi","今天想吃什么",60),("nizaiganma","你在干嘛",65),("chifanlema","吃饭了吗",65),
        ("haode","好的",90),("xing","行",80),("dui","对",85),("cuo","错",70),("shide","是的",80),
        ("zenme","怎么",85),("weishenme","为什么",80),("shenme","什么",90),("shui","谁",75),
        ("nali","哪里",75),("duoshao","多少",75),("jige","几个",70),("zenmeyang","怎么样",75),
        ("mafan","麻烦",70),("qing","请",80),("qingwen","请问",75),("qingbangwo","请帮我",70),
        ("ganxie","感谢",80),("feichang","非常",75),("tebie","特别",70),("yiding","一定",70),
        ("keneng","可能",75),("yinggai","应该",75),("bixu","必须",70),("xuyao","需要",80),
        ("wancheng","完成",70),("kaishi","开始",75),("jieshu","结束",70),("jixu","继续",70),
        ("yijing","已经",80),("haiyou","还有",75),("ranhou","然后",75),("suoyi","所以",75),
        ("danshi","但是",80),("yinwei","因为",80),("ruguo","如果",80),("haishi","还是",75),
    ]
}
