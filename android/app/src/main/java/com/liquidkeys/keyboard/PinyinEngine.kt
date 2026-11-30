package com.liquidkeys.keyboard

/**
 * 轻量中文拼音候选引擎（Android 版，与 iOS 共用同一内置词库）。
 * 完全离线，保护隐私。可通过 assets/lexicon.json 扩展。
 */
object PinyinEngine {

    data class Entry(val pinyin: String, val word: String, val weight: Int)

    private val index = HashMap<String, MutableList<Entry>>()
    private val all = ArrayList<Entry>()

    init {
        BuiltinLexicon.entries.forEach { (py, w, wt) -> add(py, w, wt) }
    }

    private fun add(pinyin: String, word: String, weight: Int) {
        val e = Entry(pinyin, word, weight)
        all.add(e)
        var prefix = StringBuilder()
        for (ch in pinyin) {
            prefix.append(ch)
            index.getOrPut(prefix.toString()) { ArrayList() }.add(e)
        }
    }

    fun candidates(pinyin: String, limit: Int = 20): List<String> {
        val key = pinyin.lowercase()
        if (key.isEmpty()) return emptyList()
        val out = LinkedHashSet<String>()
        index.entries.filter { it.key.startsWith(key) }
            .flatMap { it.value.sortedByDescending { e -> e.weight } }
            .forEach { e ->
                out.add(e.word)
                if (out.size >= limit) return out.toList()
            }
        if (out.isEmpty()) {
            all.sortedByDescending { it.weight }.forEach { e ->
                if (e.pinyin.contains(key)) out.add(e.word)
                if (out.size >= limit) return out.toList()
            }
        }
        return out.toList()
    }
}

/** 内置词库（与 iOS BuiltinLexicon 保持一致）。 */
object BuiltinLexicon {
    val entries: List<Triple<String, String, Int>> = listOf(
        Triple("nihao", "你好", 100), Triple("nihao", "您好", 95), Triple("zaijian", "再见", 95),
        Triple("xiexie", "谢谢", 95), Triple("bukeyongqi", "不客气", 80), Triple("duibuqi", "对不起", 85),
        Triple("meiguanxi", "没关系", 80), Triple("zaoshanghao", "早上好", 80), Triple("wanshanghao", "晚上好", 80),
        Triple("shengrikuaile", "生日快乐", 75), Triple("xinniankuaile", "新年快乐", 70),
        Triple("wo", "我", 100), Triple("ni", "你", 100), Triple("ta", "他", 95), Triple("ta", "她", 90),
        Triple("women", "我们", 90), Triple("nimen", "你们", 85), Triple("tamen", "他们", 85),
        Triple("shi", "是", 100), Triple("de", "的", 100), Triple("le", "了", 95), Triple("ma", "吗", 90),
        Triple("ne", "呢", 80), Triple("ba", "吧", 80), Triple("a", "啊", 70),
        Triple("zai", "在", 95), Triple("you", "有", 95), Triple("mei", "没", 90), Triple("bu", "不", 95),
        Triple("hen", "很", 85), Triple("hao", "好", 100), Triple("keyi", "可以", 90), Triple("yao", "要", 90),
        Triple("xiang", "想", 85), Triple("zhidao", "知道", 85), Triple("juede", "觉得", 80),
        Triple("xihuan", "喜欢", 80), Triple("ai", "爱", 85),
        Triple("mingtian", "明天", 80), Triple("jintian", "今天", 85), Triple("zuotian", "昨天", 80),
        Triple("xianzai", "现在", 85), Triple("shijian", "时间", 80), Triple("dian", "点", 75),
        Triple("chifan", "吃饭", 80), Triple("shuijiao", "睡觉", 75), Triple("gongzuo", "工作", 80),
        Triple("xuexi", "学习", 80), Triple("pengyou", "朋友", 80), Triple("jiaren", "家人", 75),
        Triple("laoshi", "老师", 75), Triple("xuesheng", "学生", 75), Triple("gongsi", "公司", 75),
        Triple("dianhua", "电话", 75), Triple("xinxi", "信息", 75), Triple("xiaoxi", "消息", 80),
        Triple("weixin", "微信", 80), Triple("shouji", "手机", 80), Triple("diannao", "电脑", 75),
        Triple("wangluo", "网络", 75), Triple("wenti", "问题", 75), Triple("bangzhu", "帮助", 75),
        Triple("zhichi", "支持", 70), Triple("fankui", "反馈", 75), Triple("gongneng", "功能", 70),
        Triple("shezhi", "设置", 75), Triple("yuyin", "语音", 75), Triple("shuru", "输入", 80),
        Triple("shurufa", "输入法", 80), Triple("pinyin", "拼音", 75), Triple("zhongwen", "中文", 75),
        Triple("yingwen", "英文", 70), Triple("nizaiganma", "你在干嘛", 65), Triple("chifanlema", "吃饭了吗", 65),
        Triple("haode", "好的", 90), Triple("xing", "行", 80), Triple("dui", "对", 85), Triple("shide", "是的", 80),
        Triple("zenme", "怎么", 85), Triple("weishenme", "为什么", 80), Triple("shenme", "什么", 90),
        Triple("shui", "谁", 75), Triple("nali", "哪里", 75), Triple("duoshao", "多少", 75),
        Triple("zenmeyang", "怎么样", 75), Triple("mafan", "麻烦", 70), Triple("qing", "请", 80),
        Triple("qingwen", "请问", 75), Triple("ganxie", "感谢", 80), Triple("feichang", "非常", 75),
        Triple("tebie", "特别", 70), Triple("yiding", "一定", 70), Triple("keneng", "可能", 75),
        Triple("yinggai", "应该", 75), Triple("bixu", "必须", 70), Triple("xuyao", "需要", 80),
        Triple("wancheng", "完成", 70), Triple("kaishi", "开始", 75), Triple("jieshu", "结束", 70),
        Triple("jixu", "继续", 70), Triple("yijing", "已经", 80), Triple("haiyou", "还有", 75),
        Triple("ranhou", "然后", 75), Triple("suoyi", "所以", 75), Triple("danshi", "但是", 80),
        Triple("yinwei", "因为", 80), Triple("ruguo", "如果", 80), Triple("haishi", "还是", 75)
    )
}
