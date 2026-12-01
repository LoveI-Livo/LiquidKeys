package com.liquidkeys.keyboard

/**
 * 版本记录数据模型。
 *
 * 与仓库发布记录保持一致：每个版本固定四项 —— 版本号、日期、一句话摘要、变更条目。
 * 「设置页 / 关于页版本记录」与「更新内容弹窗」共用这一份数据。
 *
 * 注意：本文件与 iOS 端 ReleaseHistory.swift 内容必须同步维护，
 * 发版时两端都要追加同一条记录，版本号与 build.gradle、VERSION 保持一致。
 */
data class ModRelease(
    val version: String,
    val date: String,
    val summary: String,
    val changes: List<String>
) {
    /** 大版本键，如 "1" */
    val majorKey: String
        get() = version.split(".").firstOrNull()?.takeIf { it.isNotEmpty() } ?: version

    /** 次版本键，如 "1.0" */
    val minorKey: String
        get() {
            val parts = version.split(".")
            return if (parts.size >= 2) "${parts[0]}.${parts[1]}" else version
        }
}

data class ReleaseMinorGroup(
    val key: String,
    val range: String,
    val releases: List<ModRelease>,
    val isCurrent: Boolean
)

data class ReleaseMajorGroup(
    val key: String,
    val range: String,
    val releases: List<ModRelease>,
    val minors: List<ReleaseMinorGroup>,
    val isCurrent: Boolean
)

object ReleaseHistory {

    val all: List<ModRelease> = listOf(

        ModRelease(
            version = "1.6.0",
            date = "2026-12-01",
            summary = "安卓端补齐键盘结构：工具条、三页工具栏、边写边译、剪贴板与常用语",
            changes = listOf(
                "顶部工具条按 iOS 版重做：左侧绿色圆钮进工具箱，中间「语音输入」胶囊，右侧翻译 / 工具栏 / 剪贴板三个圆钮。",
                "键盘内三页定制工具栏：单手模式、小程序；边写边译、字体滤镜、键盘调节、文字整理、灵动表达、问 AI、繁体输入；语音转文字、表情、键盘选择、定制工具栏、剪贴板、常用语、AI 录音笔。",
                "边写边译横条：14 种目标语言横条、可点选的输入框（剪贴板 / 已输入内容）、译文复制与插入；未配置 AI 时走公共翻译接口。",
                "剪贴板 / 常用语双页签面板：点按插入，常用语可把剪贴板内容存下来，长按删除。",
                "底行改为 123 / 表情 / 逗号 / 空格（长按说话）/ 中英 / 换行；Q 行带 1~0 数字角标；双击空格出句号。",
                "设置页新增繁体输出、双击空格、长按空格说话开关，以及 AI 接口地址 / Key / 模型三项。",
                "版本号 1.1.0 → 1.6.0，构建号 4 → 6。"
            )
        ),

        ModRelease(
            version = "1.5.1",
            date = "2026-12-01",
            summary = "iOS 端：App 与键盘共享配置，改完立即生效",
            changes = listOf(
                "iOS 端主 App 与键盘扩展加入 App Group，设置保存后跨进程同步，键盘每次出现重新读取。",
                "iOS 端新增配置复制 / 导入兜底通道，签名不带 App Group 时也能同步。",
                "Android 端功能不变。"
            )
        ),

        ModRelease(
            version = "1.4.0",
            date = "2026-12-01",
            summary = "iOS 端：键盘内三页工具栏与边写边译横条",
            changes = listOf(
                "iOS 端工具箱改为键盘内三页面板，卡片式布局与分页圆点。",
                "iOS 端新增边写边译横条，支持 14 种目标语言。",
                "Android 端功能不变。"
            )
        ),

        ModRelease(
            version = "1.3.0",
            date = "2026-12-01",
            summary = "iOS 端：软件端设置页全部按微信输入法重做",
            changes = listOf(
                "iOS 端设置页改为深色 + 微信绿配色，开关逐项接到键盘。",
                "iOS 端新增手写键盘、换机助手二维码、剪贴板 / 常用语面板。",
                "Android 端功能不变。"
            )
        ),

        ModRelease(
            version = "1.2.0",
            date = "2026-12-01",
            summary = "iOS 端：键盘简化，底行改为 123 / 表情 / 空格 / 中英 / 换行",
            changes = listOf(
                "iOS 端键盘顶部改为语音胶囊 + 三个圆钮，Q 行加数字角标。",
                "iOS 端 App 首页改为卡片网格 + 液态玻璃悬浮导航。",
                "Android 端功能不变。"
            )
        ),

                                ModRelease(
            version = "1.1.0",
            date = "2026-12-01",
            summary = "与 iOS 版本对齐；iOS 端新增悬浮底栏、九宫格、双拼与剪贴板历史",
            changes = listOf(
                "与 iOS 端版本号对齐，统一发布 1.1.0，构建号 3 → 4。",
                "iOS 端：新增悬浮底栏、九宫格、小鹤双拼、剪贴板历史、按键气泡，设置面板按功能分区。",
                "Android 端功能与 1.0.2 一致。"
            )
        ),
ModRelease(
            version = "1.0.2",
            date = "2026-12-01",
            summary = "与 iOS 版本对齐；iOS 端修复第三方签名后无法安装的问题",
            changes = listOf(
                "与 iOS 端版本号对齐，统一发布 1.0.2，构建号 2 → 3。",
                "iOS 端修复键盘扩展 Bundle ID 不合法导致的「无法安装」问题。",
                "Android 端功能不变。"
            )
        ),
ModRelease(
            version = "1.0.1",
            date = "2026-12-01",
            summary = "与 iOS 发布对齐；iOS 端支持 iOS 16 并修复白图标、白屏",
            changes = listOf(
                "与 iOS 端版本号对齐，统一发布 1.0.1。",
                "iOS 端：最低系统下调至 iOS 16，修复白图标与安装后白屏，键盘内新增设置面板。",
                "Android 端功能与 1.0.0 一致，构建号 1 → 2。"
            )
        ),
ModRelease(
            version = "1.0.0",
            date = "2026-11-30",
            summary = "首个版本：液态玻璃视觉、中文拼音、键盘内无跳转语音",
            changes = listOf(
                "液态玻璃作为整套输入法的统一视觉语言：键盘背景、候选栏、按键、反馈面板、设置卡片全部使用半透明渐变玻璃与描边；玻璃模糊强度、按键圆角、按键高度、强调色均可在设置中调整。",
                "中文拼音输入：内置离线词库，支持全拼输入、候选词点选、空格上屏与联想候选；候选栏随输入实时刷新，无网络依赖。",
                "键盘内直接语音输入：Android 输入法本身具备录音权限，点麦克风即在键盘内录音并调用系统语音识别，不跳出当前应用。",
                "英文与符号键盘：QWERTY 全键盘布局，支持大小写切换、数字与符号页、长按删除连续退格、地球键切换输入法。",
                "反馈面板：星级评分、反馈类型选择、文本输入与本地存档；反馈列表支持查看与清空。",
                "设置中心：背景风格、强调色、玻璃模糊强度、按键圆角、按键高度、按键音、触感反馈、表情快捷栏开关，修改即时生效。",
                "缓存管理：统计缓存占用，一键清理缓存目录与语音临时文件，清理后自动刷新占用显示。",
                "权限与启用引导：四步引导完成麦克风授权、启用输入法、切换输入法、个性化设置。",
                "版本更新记录：关于页按大版本、次版本、补丁版本三层折叠展示全部发布记录，当前版本带「当前」标记。",
                "检测更新：读取仓库 Releases 比对版本号，展示新版本更新说明与安装包信息；可在设置中关闭自动检查。",
                "免责声明：应用内提供完整免责声明，说明项目性质、第三方商标关系、平台限制、隐私与责任限制。"
            )
        )
    )

    /** 当前版本（最新一条） */
    val current: ModRelease
        get() = all.firstOrNull()
            ?: ModRelease("1.0.0", "2026-11-30", "首个版本", emptyList())

    /**
     * 按大版本 → 次版本 → 补丁版本三层分组，每层保持发布顺序（新版本在前）。
     */
    fun grouped(releases: List<ModRelease> = all): List<ReleaseMajorGroup> {
        val majorOrder = mutableListOf<String>()
        val majorBuckets = linkedMapOf<String, MutableList<ModRelease>>()
        val minorOrder = linkedMapOf<String, MutableList<String>>()
        val minorBuckets = linkedMapOf<String, MutableList<ModRelease>>()

        for (release in releases) {
            val major = release.majorKey
            val minor = release.minorKey

            if (!majorBuckets.containsKey(major)) {
                majorBuckets[major] = mutableListOf()
                majorOrder.add(major)
                minorOrder[major] = mutableListOf()
            }
            majorBuckets[major]?.add(release)

            if (!minorBuckets.containsKey(minor)) {
                minorBuckets[minor] = mutableListOf()
                minorOrder[major]?.add(minor)
            }
            minorBuckets[minor]?.add(release)
        }

        val currentVersion = releases.firstOrNull()?.version ?: ""

        return majorOrder.map { major ->
            val majors = majorBuckets[major].orEmpty()
            val minors = minorOrder[major].orEmpty().mapNotNull { minor ->
                val items = minorBuckets[minor].orEmpty()
                if (items.isEmpty()) return@mapNotNull null
                ReleaseMinorGroup(
                    key = minor,
                    range = "${items.last().version} – ${items.first().version}",
                    releases = items,
                    isCurrent = currentVersion.startsWith("$minor.")
                )
            }
            ReleaseMajorGroup(
                key = major,
                range = "${majors.lastOrNull()?.version ?: ""} – ${majors.firstOrNull()?.version ?: ""}",
                releases = majors,
                minors = minors,
                isCurrent = currentVersion.startsWith("$major.")
            )
        }
    }
}
