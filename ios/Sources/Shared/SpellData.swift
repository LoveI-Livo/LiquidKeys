import Foundation

/// 输入后联想：常见词的下一个词（带 emoji 推荐）。
/// 数据量刻意控制在几十 KB 内，随安装包内置，不联网。
enum Associations {
    static let table: [String: [String]] = [
        "生日快乐": ["🎂 天天开心", "🎁 生日祝福语", "🥳 快乐每一天"],
        "谢谢": ["🙏 不客气", "😊 客气了", "👍 没问题"],
        "你好": ["👋 很高兴认识你", "😊 在吗", "🙂 早上好"],
        "在吗": ["👀 在的", "📞 方便电话吗", "💬 稍等"],
        "好的": ["👌 收到", "✅ 没问题", "👍 就这么定"],
        "收到": ["✅ 马上处理", "📎 我看一下", "🙏 谢谢"],
        "辛苦": ["🙏 应该的", "💪 不辛苦", "☕️ 一起加油"],
        "晚安": ["🌙 好梦", "😴 早点休息", "✨ 明天见"],
        "早安": ["☀️ 早上好", "🌤 今天也要加油", "☕️ 喝杯咖啡"],
        "恭喜": ["🎉 谢谢", "🥳 同喜同喜", "🎊 太好了"],
        "对不起": ["🙏 没关系", "😌 不要紧", "💬 理解的"],
        "明天": ["📅 见", "⏰ 几点", "☀️ 再说"],
        "今天": ["📅 有空吗", "🌤 天气不错", "💼 忙完了吗"],
        "吃饭": ["🍚 了吗", "🍜 一起", "😋 吃什么"],
        "开会": ["📅 几点", "📎 会议链接", "⏰ 别迟到"],
        "方案": ["📄 发你了", "✏️ 再改一版", "👀 看一下"],
        "文件": ["📎 已上传", "📥 收到", "🔗 链接在这"],
        "地址": ["📍 发我一下", "🗺 导航过去", "🚗 多久到"],
        "电话": ["📞 方便接吗", "☎️ 稍后打给你", "📱 微信说吧"],
        "好的谢谢": ["🙏 不客气", "😊 随时找我", "👍 应该的"],
        "没问题": ["👍 那太好了", "✅ 就这么办", "🙌 交给我"],
        "稍等": ["⏳ 马上", "📎 在处理了", "🙏 一分钟"],
        "马上": ["🏃 到", "⏰ 五分钟", "📞 打给你"],
        "周末": ["🎉 有安排吗", "🏖 出去走走", "😴 好好休息"],
        "加油": ["💪 一起", "🔥 冲", "🙌 你可以的"],
        "厉害": ["😄 过奖了", "🙌 谢谢", "✨ 还行"],
        "可爱": ["🥰 谢谢", "😊 你也是", "✨ 嘿嘿"],
        "好看": ["😊 谢谢夸奖", "📷 拍得一般", "✨ 喜欢就好"],
        "开心": ["😄 那就好", "🎉 继续保持", "✨ 真好"],
        "难过": ["🫂 抱抱", "😔 怎么了", "💬 跟我说说"],
        "累了": ["😴 早点休息", "☕️ 喝点水", "🫂 辛苦了"],
        "好的呀": ["😊 那就这样", "👍 安排", "✅ 收到"],
        "不见不散": ["👋 好", "⏰ 准时到", "📍 老地方"],
        "新年": ["🎉 快乐", "🧧 恭喜发财", "✨ 万事顺意"],
        "中秋": ["🥮 快乐", "🌕 团圆", "🎑 安康"],
        "春节": ["🧧 快乐", "🎆 恭喜发财", "🏮 团圆"],
        "情人节": ["🌹 快乐", "💐 爱你", "❤️ 一起过"],
        "么么": ["😘 爱你", "🥰 抱抱", "❤️ 想你"],
        "想你": ["🥰 我也是", "❤️ 抱抱", "📞 打给你"],
        "爱你": ["❤️ 我也爱你", "🥰 么么", "💐 永远"],
        "抱歉": ["🙏 没关系", "😌 理解", "💬 下次注意"],
        "麻烦": ["🙏 帮个忙", "📎 看一下", "⏰ 尽快"],
        "请问": ["🙋 在的", "💬 请说", "📩 发我"],
        "预约": ["📅 哪天", "⏰ 几点", "📍 哪个门店"],
        "付款": ["💳 已付", "✅ 收到", "🧾 发票要吗"],
        "发票": ["🧾 开好了", "📧 发邮箱", "📎 稍等"],
        "快递": ["📦 到了", "🚚 派送中", "📍 放驿站"],
        "外卖": ["🍱 到了", "🛵 在路上", "📍 楼下"],
        "会议": ["📅 下午三点", "💻 线上", "📎 材料发你"],
        "项目": ["📊 进度如何", "📅 什么时候交付", "👥 谁负责"],
        "预算": ["💰 多少", "📊 再核一下", "✅ 批了"],
        "合同": ["📄 已发", "✍️ 签好了", "📎 看一下条款"],
        "报告": ["📊 写完了", "📄 发你", "👀 帮忙看看"],
        "面试": ["📅 约时间", "💼 准备好了", "🙏 祝顺利"],
        "工资": ["💰 发了吗", "📅 月底", "🧾 明细"],
        "房租": ["🏠 交了吗", "💰 转你", "📅 月底"],
        "医院": ["🏥 挂号了吗", "💊 按时吃药", "🫂 早日康复"],
        "感冒": ["💊 吃药了吗", "🫖 多喝热水", "😷 注意休息"],
        "天气": ["🌤 不错", "🌧 带伞", "🥵 好热"],
        "下雨": ["☔️ 带伞", "🌧 路上小心", "🏠 别出门"],
        "堵车": ["🚗 慢点", "⏰ 会晚点到", "🗺 换条路"],
        "到了": ["📍 楼下", "🚪 马上上来", "⏰ 刚下车"],
        "出发": ["🚗 路上小心", "⏰ 多久到", "📍 发个定位"],
        "好的好的": ["👍 那就这样", "😊 收到", "✅ 明白"],
        "哈哈哈哈": ["😂 太好笑了", "🤣 笑死", "😆 真的"],
        "笑死": ["😂", "🤣 真的假的", "😆 太逗了"],
        "牛逼": ["🔥 过奖", "😎 还行", "🙌 谢谢"],
        "棒": ["😄 谢谢", "💪 继续努力", "✨ 你也是"],
        "好": ["👌 收到", "✅ 可以", "👍 没问题"],
        "行": ["👌 就这么办", "✅ 收到", "👍 好"],
        "嗯": ["👌 好的", "🙂 收到", "✅ 明白"],
        "哈哈": ["😄", "😂 真的吗", "😆 有意思"],
        "晚安啦": ["🌙 好梦", "😴 睡吧", "✨ 明天见"],
        "明天见": ["👋 拜拜", "🌙 晚安", "⏰ 别迟到"],
        "拜拜": ["👋 再见", "🙂 回聊", "✨ 保重"],
        "回聊": ["👋 好", "💬 随时", "🙂 拜拜"]
    ]

    /// 取联想词；同时根据拼写 Plus 的 Emoji 开关过滤纯表情项
    static func next(for word: String, emojiEnabled: Bool) -> [String] {
        let clean = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return [] }
        var result: [String] = []
        // 整词命中
        if let list = table[clean] {
            result = list
        } else {
            // 末两字 / 末一字命中
            for len in [2, 1] where clean.count >= len {
                let tail = String(clean.suffix(len))
                if let list = table[tail] {
                    result = list
                    break
                }
            }
        }
        if !emojiEnabled {
            result = result.filter { $0.unicodeScalars.first.map { !$0.properties.isEmojiPresentation } ?? true }
        }
        return Array(result.prefix(4))
    }
}

/// 英文常见错拼 → 正确写法，用于「单词自动改正」。
enum EnglishFix {
    static let table: [String: String] = [
        "hellp": "hello", "teh": "the", "recieve": "receive", "adress": "address",
        "seperate": "separate", "definately": "definitely", "occured": "occurred",
        "untill": "until", "wich": "which", "becuase": "because", "thier": "their",
        "freind": "friend", "beleive": "believe", "tommorow": "tomorrow",
        "writting": "writing", "comming": "coming", "runing": "running",
        "begining": "beginning", "sucess": "success", "truely": "truly",
        "arguement": "argument", "enviroment": "environment", "goverment": "government",
        "neccessary": "necessary", "occassion": "occasion", "recomend": "recommend",
        "refered": "referred", "reguard": "regard", "similiar": "similar",
        "suprise": "surprise", "throught": "through", "tommorrow": "tomorrow",
        "wierd": "weird", "acheive": "achieve", "accross": "across",
        "agressive": "aggressive", "apparant": "apparent", "basicly": "basically",
        "beautifull": "beautiful", "calender": "calendar", "catagory": "category",
        "changable": "changeable", "collegue": "colleague", "comitted": "committed",
        "concious": "conscious", "curiousity": "curiosity", "dissapoint": "disappoint",
        "embarass": "embarrass", "existance": "existence", "familar": "familiar",
        "finaly": "finally", "foriegn": "foreign", "fourty": "forty",
        "garantee": "guarantee", "happend": "happened", "harrass": "harass",
        "immediatly": "immediately", "independant": "independent", "knowlege": "knowledge",
        "liason": "liaison", "maintainance": "maintenance", "millenium": "millennium",
        "noticable": "noticeable", "occassionally": "occasionally", "paralel": "parallel",
        "posession": "possession", "prefered": "preferred", "priviledge": "privilege",
        "publically": "publicly", "questionaire": "questionnaire", "realy": "really",
        "resistence": "resistance", "rythm": "rhythm", "scedule": "schedule",
        "seige": "siege", "supercede": "supersede", "tendancy": "tendency",
        "therefor": "therefore", "threshhold": "threshold", "tommoroww": "tomorrow",
        "usefull": "useful", "vaccum": "vacuum", "vehical": "vehicle",
        "wether": "whether", "withold": "withhold", "writen": "written"
    ]

    static func fix(_ word: String) -> String? {
        table[word.lowercased()]
    }
}
