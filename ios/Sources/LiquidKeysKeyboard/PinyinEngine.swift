import Foundation

/// 轻量级中文拼音候选引擎。
/// 词库为本机离线词典（内置常用词 + 可选 lexicon.json），支持：
/// - 全拼 / 首字母联想
/// - 九宫格 T9（数字串直接匹配拼音）
/// - 小鹤双拼（两键一音节）
/// 全程无网络请求。
final class PinyinEngine {

    struct Entry {
        let pinyin: String   // 无分隔全拼，如 "nihao"
        let word: String     // 候选词，如 "你好"
        let weight: Int      // 词频权重，越大越靠前
    }

    private var index: [String: [Entry]] = [:]
    private var allEntries: [Entry] = []

    /// 按权重排好序的全部词条（候选排序用）
    private lazy var sortedEntries: [Entry] = allEntries.sorted { $0.weight > $1.weight }
    /// 预计算的 T9 数字串
    private lazy var t9Entries: [(String, Entry)] = sortedEntries.map { (PinyinEngine.t9Code($0.pinyin), $0) }

    static let shared = PinyinEngine()

    private init() {
        loadBuiltin()
        loadExternalLexicon()
    }

    // MARK: - 全拼查询

    /// 根据输入的全拼返回候选词（按权重排序）
    func candidates(for pinyin: String, limit: Int = 20, fuzzy: Bool = false) -> [String] {
        let key = pinyin.lowercased()
        guard !key.isEmpty else { return [] }
        var results: [String] = []
        var seen = Set<String>()
        let nkey = PinyinEngine.normalize(key)

        for e in sortedEntries {
            var hit = e.pinyin.hasPrefix(key)
            if !hit && fuzzy {
                hit = PinyinEngine.normalize(e.pinyin).hasPrefix(nkey)
            }
            if hit, seen.insert(e.word).inserted {
                results.append(e.word)
                if results.count >= limit { break }
            }
        }
        return results
    }

    /// 首字母联想（如输入 "nh" -> 你好）
    func initialCandidates(for initials: String, limit: Int = 10) -> [String] {
        let key = initials.lowercased()
        guard !key.isEmpty else { return [] }
        var results: [String] = []
        var seen = Set<String>()
        for e in sortedEntries where PinyinEngine.initials(of: e.pinyin).hasPrefix(key) {
            if seen.insert(e.word).inserted {
                results.append(e.word)
                if results.count >= limit { break }
            }
        }
        return results
    }

    private static func initials(of pinyin: String) -> String {
        let boundaries = ["zh", "ch", "sh"]
        var out = ""
        var i = pinyin.startIndex
        while i < pinyin.endIndex {
            var matched = false
            for b in boundaries where pinyin[i...].hasPrefix(b) {
                out.append(b.first!)
                i = pinyin.index(i, offsetBy: b.count)
                matched = true
                break
            }
            if matched { continue }
            out.append(pinyin[i])
            i = pinyin.index(after: i)
        }
        return out
    }

    /// 模糊音归一：zh/z、ch/c、sh/s、ang/an、eng/en、ing/in
    private static func normalize(_ s: String) -> String {
        var t = s
        for (a, b) in [("zh", "z"), ("ch", "c"), ("sh", "s")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        for (a, b) in [("ang", "an"), ("eng", "en"), ("ing", "in")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t
    }

    // MARK: - 九宫格（T9）

    static let t9Letters: [Character: String] = [
        "2": "abc", "3": "def", "4": "ghi", "5": "jkl",
        "6": "mno", "7": "pqrs", "8": "tuv", "9": "wxyz",
    ]

    static func t9Code(_ pinyin: String) -> String {
        var out = ""
        for ch in pinyin {
            var digit: Character = "?"
            for (d, letters) in t9Letters where letters.contains(ch) {
                digit = d
                break
            }
            out.append(digit)
        }
        return out
    }

    /// 数字串 -> 候选词（前缀匹配）
    func candidates(t9 digits: String, limit: Int = 20) -> [String] {
        guard !digits.isEmpty else { return [] }
        var results: [String] = []
        var seen = Set<String>()
        for (code, e) in t9Entries where code.hasPrefix(digits) {
            if seen.insert(e.word).inserted {
                results.append(e.word)
                if results.count >= limit { break }
            }
        }
        return results
    }

    // MARK: - 双拼（小鹤）

    /// 双拼码 -> 全拼。无法解析时返回 nil。
    static func fullPinyin(fromShuangpin code: String) -> String? {
        let chars = Array(code.lowercased())
        guard !chars.isEmpty else { return nil }
        var out = ""
        var i = 0
        while i < chars.count {
            if i + 1 < chars.count {
                let pair = String(chars[i...(i + 1)])
                if let syl = xiaohe[pair] {
                    out += syl
                    i += 2
                    continue
                }
            }
            let single = String(chars[i])
            if "aeiouv".contains(single) {
                out += single
                i += 1
                continue
            }
            return nil
        }
        return out
    }

    // MARK: - 词库加载

    private func add(_ pinyin: String, _ word: String, _ weight: Int) {
        let e = Entry(pinyin: pinyin, word: word, weight: weight)
        allEntries.append(e)
        var prefix = ""
        for ch in pinyin {
            prefix.append(ch)
            index[prefix, default: []].append(e)
        }
    }

    private func loadBuiltin() {
        for (py, w, wt) in BuiltinLexicon.entries { add(py, w, wt) }
    }

    private func loadExternalLexicon() {
        // 支持 App Bundle 或 App Group 目录放置 lexicon.json 扩展词库
        // 格式: [{"pinyin":"nihao","word":"你好","weight":100}, ...]
        var urls: [URL] = []
        if let url = Bundle.main.url(forResource: "lexicon", withExtension: "json") { urls.append(url) }
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Theme.appGroup) {
            urls.append(group.appendingPathComponent("lexicon.json"))
        }
        for url in urls {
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

// MARK: - 小鹤双拼码表（由词库音节自动生成）
extension PinyinEngine {
    static let xiaohe: [String: String] = [
        "aa": "a",
        "ac": "ao",
        "ad": "ai",
        "aj": "an",
        "ba": "ba",
        "bb": "bin",
        "bc": "bao",
        "bd": "bai",
        "bf": "ben",
        "bg": "beng",
        "bh": "bang",
        "bi": "bi",
        "bj": "ban",
        "bk": "bing",
        "bm": "bian",
        "bn": "biao",
        "bo": "bo",
        "bp": "bie",
        "bu": "bu",
        "bw": "bei",
        "ca": "ca",
        "cc": "cao",
        "cd": "cai",
        "ce": "ce",
        "cf": "cen",
        "cg": "ceng",
        "ch": "cang",
        "ci": "ci",
        "cj": "can",
        "co": "cuo",
        "cr": "cuan",
        "cs": "cong",
        "cu": "cu",
        "cv": "cui",
        "cy": "cun",
        "cz": "cou",
        "da": "da",
        "dc": "dao",
        "dd": "dai",
        "de": "de",
        "dg": "deng",
        "dh": "dang",
        "di": "di",
        "dj": "dan",
        "dk": "ding",
        "dm": "dian",
        "dn": "diao",
        "do": "duo",
        "dp": "die",
        "dq": "diu",
        "dr": "duan",
        "ds": "dong",
        "du": "du",
        "dv": "dui",
        "dy": "dun",
        "dz": "dou",
        "ee": "e",
        "ef": "en",
        "er": "er",
        "fa": "fa",
        "ff": "fen",
        "fg": "feng",
        "fh": "fang",
        "fj": "fan",
        "fo": "fo",
        "fu": "fu",
        "fw": "fei",
        "fz": "fou",
        "ga": "ga",
        "gc": "gao",
        "gd": "gai",
        "ge": "ge",
        "gf": "gen",
        "gg": "geng",
        "gh": "gang",
        "gj": "gan",
        "gk": "guai",
        "gl": "guang",
        "go": "guo",
        "gr": "guan",
        "gs": "gong",
        "gu": "gu",
        "gv": "gui",
        "gw": "gei",
        "gx": "gua",
        "gy": "gun",
        "gz": "gou",
        "ha": "ha",
        "hc": "hao",
        "hd": "hai",
        "he": "he",
        "hf": "hen",
        "hg": "heng",
        "hh": "hang",
        "hj": "han",
        "hk": "huai",
        "hl": "huang",
        "ho": "huo",
        "hr": "huan",
        "hs": "hong",
        "hu": "hu",
        "hv": "hui",
        "hw": "hei",
        "hx": "hua",
        "hy": "hun",
        "hz": "hou",
        "ia": "cha",
        "ic": "chao",
        "id": "chai",
        "ie": "che",
        "if": "chen",
        "ig": "cheng",
        "ih": "chang",
        "ii": "chi",
        "ij": "chan",
        "il": "chuang",
        "io": "chuo",
        "ir": "chuan",
        "is": "chong",
        "iu": "chu",
        "iv": "chui",
        "iy": "chun",
        "iz": "chou",
        "jb": "jin",
        "ji": "ji",
        "jk": "jing",
        "jl": "jiang",
        "jm": "jian",
        "jn": "jiao",
        "jp": "jie",
        "jq": "jiu",
        "jr": "juan",
        "jt": "jue",
        "ju": "ju",
        "jx": "jia",
        "jy": "jun",
        "ka": "ka",
        "kc": "kao",
        "kd": "kai",
        "ke": "ke",
        "kf": "ken",
        "kg": "keng",
        "kh": "kang",
        "kj": "kan",
        "kk": "kuai",
        "kl": "kuang",
        "ko": "kuo",
        "kr": "kuan",
        "ks": "kong",
        "ku": "ku",
        "kv": "kui",
        "kx": "kua",
        "ky": "kun",
        "kz": "kou",
        "la": "la",
        "lb": "lin",
        "lc": "lao",
        "ld": "lai",
        "le": "le",
        "lg": "leng",
        "lh": "lang",
        "li": "li",
        "lj": "lan",
        "lk": "ling",
        "ll": "liang",
        "lm": "lian",
        "ln": "liao",
        "lo": "luo",
        "lp": "lie",
        "lq": "liu",
        "lr": "luan",
        "ls": "long",
        "lt": "lve",
        "lu": "lu",
        "lv": "lv",
        "lw": "lei",
        "lx": "lia",
        "ly": "lun",
        "lz": "lou",
        "ma": "ma",
        "mb": "min",
        "mc": "mao",
        "md": "mai",
        "me": "me",
        "mf": "men",
        "mg": "meng",
        "mh": "mang",
        "mi": "mi",
        "mj": "man",
        "mk": "ming",
        "mm": "mian",
        "mn": "miao",
        "mo": "mo",
        "mp": "mie",
        "mu": "mu",
        "mw": "mei",
        "mz": "mou",
        "na": "na",
        "nb": "nin",
        "nc": "nao",
        "nd": "nai",
        "ne": "ne",
        "nf": "nen",
        "ng": "neng",
        "nh": "nang",
        "ni": "ni",
        "nj": "nan",
        "nk": "ning",
        "nl": "niang",
        "nm": "nian",
        "nn": "niao",
        "no": "nuo",
        "np": "nie",
        "nq": "niu",
        "nr": "nuan",
        "ns": "nong",
        "nu": "nu",
        "nv": "nv",
        "nw": "nei",
        "oo": "o",
        "oz": "ou",
        "pa": "pa",
        "pb": "pin",
        "pc": "pao",
        "pd": "pai",
        "pf": "pen",
        "pg": "peng",
        "ph": "pang",
        "pi": "pi",
        "pj": "pan",
        "pk": "ping",
        "pm": "pian",
        "pn": "piao",
        "po": "po",
        "pu": "pu",
        "pw": "pei",
        "qb": "qin",
        "qi": "qi",
        "qk": "qing",
        "ql": "qiang",
        "qm": "qian",
        "qn": "qiao",
        "qp": "qie",
        "qq": "qiu",
        "qr": "quan",
        "qs": "qiong",
        "qt": "que",
        "qu": "qu",
        "qx": "qia",
        "qy": "qun",
        "rc": "rao",
        "re": "re",
        "rf": "ren",
        "rg": "reng",
        "rh": "rang",
        "ri": "ri",
        "rj": "ran",
        "ro": "ruo",
        "rr": "ruan",
        "rs": "rong",
        "ru": "ru",
        "rv": "rui",
        "ry": "run",
        "rz": "rou",
        "sa": "sa",
        "sc": "sao",
        "sd": "sai",
        "se": "se",
        "sf": "sen",
        "sg": "seng",
        "sh": "sang",
        "si": "si",
        "sj": "san",
        "so": "suo",
        "sr": "suan",
        "ss": "song",
        "su": "su",
        "sv": "sui",
        "sy": "sun",
        "sz": "sou",
        "ta": "ta",
        "tc": "tao",
        "td": "tai",
        "te": "te",
        "tg": "teng",
        "th": "tang",
        "ti": "ti",
        "tj": "tan",
        "tk": "ting",
        "tm": "tian",
        "tn": "tiao",
        "to": "tuo",
        "tp": "tie",
        "tr": "tuan",
        "ts": "tong",
        "tu": "tu",
        "tv": "tui",
        "ty": "tun",
        "tz": "tou",
        "ua": "sha",
        "uc": "shao",
        "ud": "shai",
        "ue": "she",
        "uf": "shen",
        "ug": "sheng",
        "uh": "shang",
        "ui": "shi",
        "uj": "shan",
        "uk": "shuai",
        "ul": "shuang",
        "uo": "shuo",
        "uu": "shu",
        "uv": "shui",
        "ux": "shua",
        "uy": "shun",
        "uz": "shou",
        "va": "zha",
        "vc": "zhao",
        "vd": "zhai",
        "ve": "zhe",
        "vf": "zhen",
        "vg": "zheng",
        "vh": "zhang",
        "vi": "zhi",
        "vj": "zhan",
        "vk": "zhuai",
        "vl": "zhuang",
        "vo": "zhuo",
        "vr": "zhuan",
        "vs": "zhong",
        "vu": "zhu",
        "vv": "zhui",
        "vx": "zhua",
        "vy": "zhun",
        "vz": "zhou",
        "wa": "wa",
        "wd": "wai",
        "wf": "wen",
        "wg": "weng",
        "wh": "wang",
        "wj": "wan",
        "wo": "wo",
        "wu": "wu",
        "ww": "wei",
        "xb": "xin",
        "xi": "xi",
        "xk": "xing",
        "xl": "xiang",
        "xm": "xian",
        "xn": "xiao",
        "xp": "xie",
        "xq": "xiu",
        "xr": "xuan",
        "xs": "xiong",
        "xt": "xue",
        "xu": "xu",
        "xx": "xia",
        "xy": "xun",
        "ya": "ya",
        "yb": "yin",
        "yc": "yao",
        "ye": "ye",
        "yh": "yang",
        "yi": "yi",
        "yj": "yan",
        "yk": "ying",
        "yo": "yo",
        "yr": "yuan",
        "ys": "yong",
        "yt": "yue",
        "yu": "yu",
        "yy": "yun",
        "yz": "you",
        "za": "za",
        "zc": "zao",
        "zd": "zai",
        "ze": "ze",
        "zf": "zen",
        "zg": "zeng",
        "zh": "zang",
        "zi": "zi",
        "zj": "zan",
        "zo": "zuo",
        "zr": "zuan",
        "zs": "zong",
        "zu": "zu",
        "zv": "zui",
        "zw": "zei",
        "zy": "zun",
        "zz": "zou"
    ]
}
