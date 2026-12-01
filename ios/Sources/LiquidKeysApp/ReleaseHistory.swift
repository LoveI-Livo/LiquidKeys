import Foundation

// MARK: - 版本记录数据模型
//
// 结构与仓库发布记录一致：每个版本固定四项 —— 版本号、日期、一句话摘要、变更条目。
// 这是「关于页版本记录」与「更新内容弹窗」共用的唯一数据源。

struct ModRelease: Identifiable, Hashable {
    /// 语义化版本号，如 "1.0.0"
    let version: String
    /// 发布日期，固定 yyyy-MM-dd
    let date: String
    /// 一句话摘要，用于折叠态展示
    let summary: String
    /// 变更条目，展开后逐条展示
    let changes: [String]

    var id: String { version }

    /// 大版本键，如 "1"
    var majorKey: String {
        version.split(separator: ".").first.map(String.init) ?? version
    }

    /// 次版本键，如 "1.0"
    var minorKey: String {
        let parts = version.split(separator: ".").map(String.init)
        guard parts.count >= 2 else { return version }
        return "\(parts[0]).\(parts[1])"
    }
}

// MARK: - 三层分组

struct ReleaseMinorGroup: Identifiable {
    let key: String          // "1.0"
    let range: String        // "1.0.0 – 1.0.0"
    let releases: [ModRelease]
    let isCurrent: Bool
    var id: String { key }
}

struct ReleaseMajorGroup: Identifiable {
    let key: String          // "1"
    let range: String
    let releases: [ModRelease]
    let minors: [ReleaseMinorGroup]
    let isCurrent: Bool
    var id: String { key }
}

// MARK: - 内置版本记录
//
// 只记录本仓库真实发布过的版本，最新在前。
// 每次发版必须同步追加一条，版本号与 VERSION / Info.plist / build.gradle 保持一致。

enum ReleaseHistory {

    static let all: [ModRelease] = [

        ModRelease(
            version: "1.6.0",
            date: "2026-12-01",
            summary: "边写边译横条按截图重做，键盘选择去掉空壳入口",
            changes: [
                "边写边译顶部一行：文A 图标、当前目标语言、内联滚动的语言横条、收起，与截图一致。",
                "输入框改成 58pt 两行文本框，占位符「输入要翻译的内容」；点一下弹出取内容菜单（剪贴板 / 已输入内容 / 清空）。",
                "切换目标语言立即重译，译文可复制或插入光标处。",
                "手写键盘可直接切换；去掉笔画、五笔两个打不开的占位项。",
                "版本号 1.5.1 → 1.6.0，构建号 9 → 10。"
            ]
        ),

        ModRelease(
            version: "1.5.1",
            date: "2026-12-01",
            summary: "App 与键盘打通配置共享，App 里改完，其他 App 唤起键盘立即生效",
            changes: [
                "主 App 与键盘扩展加入 App Group，设置保存后写入共享容器并立即同步，键盘每次出现都会重新读取。",
                "App 首页新增同步状态条：正常时显示「键盘配置实时同步」，签名方式不支持 App Group 时变橙色提醒并给出替代方案。",
                "App 首页「复制配置」把全部设置打包成一段文本；键盘「定制工具栏 › 同步 › 从剪贴板导入配置」导入后立即生效。",
                "键盘工具箱「隔空传送」改为把输入框内容或剪贴板文字交给系统分享面板。",
                "键盘内「AI 录音笔」入口直接开始语音转文字，说完再点麦克风结束。",
                "拼写 Plus 子项关闭后，工具箱对应卡片立即隐藏；「表情键」控制候选栏快捷表情条；「智能加空格」在所有上屏路径生效。",
                "版本号 1.4.0 → 1.5.1，构建号 7 → 9。"
            ]
        ),

        ModRelease(
            version: "1.4.0",
            date: "2026-12-01",
            summary: "定制工具栏改为键盘内三页面板，新增键盘内「边写边译」与 14 种目标语言",
            changes: [
                "定制工具栏不再弹出半屏卡片，直接在自己的键区展开：顶部向上收起、隔空传送、设置三个入口。",
                "三页顺序按微信输入法对齐：第一页单手模式 / 小程序，第二页边写边译 / 排版成图 / 字体滤镜 / 键盘调节 / 文字整理 / 灵动表达 / 问 AI / 繁体输入，第三页语音转文字 / 表情 / 键盘选择 / 定制工具栏 / 剪贴板 / 常用语 / 手写找字 / AI 录音笔。",
                "工具卡片改为整块圆角卡片，图标在上、名称在下，底部三个分页圆点可直接点选翻页。",
                "新增键盘内「边写边译」面板：顶部语言横条（英语 / 西班牙语 / 法语 / 德语 / 葡萄牙语 / 俄语 / 日语 / 韩语 / 意大利语 / 泰语 / 越南语 / 阿拉伯语 / 简体 / 繁体），选中绿色高亮。",
                "边写边译支持读取「已输入内容」或「剪贴板」文本，改动后自动翻译（700ms 防抖），译文可一键插入或复制，失败时给出明确原因。",
                "工具条第三个圆钮改为翻译入口，点按直接打开边写边译面板；中英切换保留在键盘底行的「中」键。",
                "版本号 1.3.0 → 1.4.0，构建号 6 → 7。"
            ]
        ),

        ModRelease(
            version: "1.3.0",
            date: "2026-12-01",
            summary: "软件端全部设置页按微信输入法重做，键盘新增换机助手、常用语面板与十余项真实生效的输入行为",
            changes: [
                "软件端整站改为深色 + 微信绿配色：纯黑背景、深灰圆角卡片、绿色开关与大按钮。",
                "布局和显示：候选字大小（带示例与滑块）、全键盘/九宫格数字样式、表情键、上滑数字和符号（数字和符号 / 仅数字）、键盘高度调节、九宫格侧边栏（拼音 / 数字）、全键盘拼音分词键（大写键 / 分词键）、拼音显示（输入框 / 候选栏），每一项都有键盘缩略图预览并真实生效。",
                "按键效果：声音开关 + 音量滑块、触感强度五档（无 / 弱 / 适中 / 较强 / 强）、按键气泡。",
                "辅助输入：模糊拼音（附设置页）、英文首字母自动大写、双击空格输入句号、英文单词自动改正（内置 80 组常见错拼表）、输入后联想（内置常见词联想表，选词后直接推荐下一句）。",
                "键盘管理：主键盘六宫格（九宫格 / 全键盘 / 笔画 / 手写 / 五笔 / 双拼）+ 编辑态可隐藏或恢复键盘；键盘切换键示意。",
                "语音转文字：说明卡、语音免跳转、标点设置、按住空格语音转文字、松手直接发送、智能文字整理、微信内语音免跳转、离线语音。",
                "拼写 Plus：总开关 + 智能拼写 / 小程序 / 表情包 / Emoji / 颜文字 / 拼写检查 / 灵动表达 / 问 AI / 文字整理 / 排版成图十项独立开关。",
                "单机模式：独立页面、手机插画、三条能力说明、绿色开启按钮；开启后翻译与 AI 请求会被直接拦截。",
                "换机助手：真实生成二维码（内含基础设置、常用语、剪贴板），另一台设备扫码后自动导入并刷新；相机扫码页含权限处理与关闭按钮。",
                "隔空传送：关联设备 / 传给其他人两个入口，后者可编辑文本并调起系统分享面板。",
                "键盘：字母键上滑输入数字与符号（对齐微信输入法的角标布局），空格键显示麦克风图标，右下角改为「完成」。",
                "键盘：新增键盘切换面板（九宫格 / 全键盘 / 手写 / 笔画 / 五笔 / 双拼 / 键盘管理），选中项绿色高亮。",
                "键盘：剪贴板面板改为「剪贴板 / 常用语」双页签，支持长按菜单插入、复制、删除，并可新建常用语（含输入码说明与导入剪贴板）。",
                "键盘：选词后展示联想候选；英文输入按空格时自动纠正错拼；连续两次空格输入句号。",
                "版本号 1.2.0 → 1.3.0，构建号 5 → 6。"
            ]
        ),

        ModRelease(
            version: "1.2.0",
            date: "2026-12-01",
            summary: "界面改为微信输入法式简洁布局，新增三页工具箱与十余项实用功能",
            changes: [
                "键盘工具条重做：左侧圆形按钮、中间「语音输入」胶囊、右侧中英 / 布局 / 剪贴板三个圆钮，去掉反馈入口，整体更接近微信输入法的克制风格。",
                "键帽改为简洁实心样式，数字不再单独占一行，而是做成 Q 键左上角的 1 这样的角标，上滑字母键即可输入数字。",
                "新增三页工具箱：语音转文字、表情、键盘选择、定制工具栏、剪贴板、常用语、手写找字、AI 录音笔、边写边译、排版成图、字体滤镜、键盘调节、文字整理、灵动表达、问 AI、繁体输入、单手模式。",
                "新增常用语：键盘内一键插入，最多 50 条，可增删。",
                "新增手写找字：手写板手写后用系统视觉框架识别，点选插入。",
                "新增边写边译：选目标语言后翻译并插入；支持自定义 OpenAI 兼容接口，未配置时走公共接口。",
                "新增问 AI、文字整理、字体滤镜、灵动表达、排版成图，全部可在键盘内直接调用。",
                "新增繁体输入：内置 2314 组简繁对照，候选词按繁体上屏。",
                "新增单手模式：键盘收窄到 78% 宽度，可切左手 / 右手。",
                "软件端首页改为卡片网格：功能（AI 录音笔、隔空传送）+ 设置（布局和显示、按键效果、定制工具栏、辅助输入、跨设备粘贴同步、剪贴板、键盘管理、语音转文字、拼写 Plus、单机模式、AI 服务）。",
                "软件端新增悬浮底栏：液态玻璃胶囊导航，选中项展开文字。",
                "移除反馈功能（键盘入口、App 反馈页与本地存储）。",
                "新增 AI 录音笔：App 内实时录音转写，可复制或分享。",
                "版本号 1.1.0 → 1.2.0，构建号 4 → 5。"
            ]
        ),

        ModRelease(
            version: "1.1.0",
            date: "2026-12-01",
            summary: "悬浮底栏、九宫格、双拼、剪贴板历史，设置面板按功能分区重做",
            changes: [
                "新增悬浮底栏：液态玻璃胶囊，浮在键盘底部，可放语音、表情、剪贴板、收起键盘、设置五个按钮，每个都能单独开关。",
                "新增九宫格（T9）布局：2-9 字母组，数字串直接匹配拼音候选，单手输入更省力。",
                "新增小鹤双拼：两键一音节，码表覆盖 390 个音节，可在设置里与全键盘、九宫格随时切换。",
                "新增剪贴板历史：自动记录最近 30 条复制内容，点一下插入，左滑删除，可一键清空。",
                "新增按键气泡：按下时在键位上方浮起放大字符，可在设置里关闭。",
                "设置面板按功能分区：键盘管理、布局和显示、按键效果、定制工具栏、辅助输入、外观、隐私与智能。",
                "新增智能加空格、模糊拼音（zh/z、ch/c、sh/s、ang/an、eng/en、ing/in）、英文首字母大写、语音自动标点开关。",
                "新增顶部数字行、候选字大小、悬浮底栏开关。",
                "内置词库扩充到 4200 条常用词（约 192 KB），候选质量明显提升，仍然完全离线。",
                "版本号 1.0.2 → 1.1.0，构建号 3 → 4。"
            ]
        ),


        ModRelease(
            version: "1.0.2",
            date: "2026-12-01",
            summary: "修复第三方签名后无法安装：键盘扩展的 Bundle ID 改为宿主 App 的子标识",
            changes: [
                "修复「无法安装，请稍后再试」：键盘扩展的 Bundle ID 由 com.liquidkeys.LiquidKeysKeyboard 改为 com.liquidkeys.LiquidKeys.Keyboard。iOS 要求扩展的 Bundle ID 必须以宿主 App 的 Bundle ID 加一个点开头，旧写法不合法，安装时会被系统直接拒绝，与证书无关。",
                "本版本可用任意第三方签名服务（企业证书 / Apple ID 自签）正常安装，不再只限于 Xcode 直接运行。",
                "主 App 与扩展版本号同步至 1.0.2（构建号 3），避免版本不一致再次触发安装校验失败。",
                "功能与 1.0.1 完全一致，无界面与交互改动。"
            ]
        ),


        ModRelease(
            version: "1.0.1",
            date: "2026-12-01",
            summary: "最低支持 iOS 16；修复白图标与安装后白屏；键盘内可直接改设置",
            changes: [
                "最低系统版本由 iOS 17.0 下调至 iOS 16.0：替换 iOS 17 专属 API（ContentUnavailableView、双参数 onChange、snappy 动画），iOS 16 设备可直接安装运行。",
                "新增应用图标（1024×1024 液态玻璃键帽），修复安装后显示白色空白图标的问题。",
                "移除 App Group 权限声明：免费 Apple ID 签名不再因缺少该能力导致安装失败；无共享容器时自动回退到本地存储，启动不会崩溃。",
                "键盘内新增齿轮设置面板：背景风格、模糊强度、按键圆角与高度、按键音、触感、表情快捷栏，装好即可直接在键盘上调整。",
                "启动屏指定深色背景（LaunchBackground），消除冷启动瞬间的白屏。",
                "版本号 1.0.0 → 1.0.1，构建号 1 → 2。"
            ]
        ),

        ModRelease(
            version: "1.0.0",
            date: "2026-11-30",
            summary: "首个版本：液态玻璃视觉、中文拼音、键盘内无跳转语音",
            changes: [
                "液态玻璃作为整套输入法的统一视觉语言：键盘背景、候选栏、按键、反馈面板、设置卡片全部使用毛玻璃材质与渐变描边；玻璃模糊强度、按键圆角、按键高度、强调色均可在设置中调整。",
                "中文拼音输入：内置离线词库，支持全拼输入、候选词点选、空格上屏与联想候选；候选栏随输入实时刷新，无网络依赖。",
                "无跳转语音输入：键盘扩展内挂载隐藏 WKWebView，由 WebKit 进程申请麦克风并采集 16 kHz 音频，回传原生层交由系统语音识别转写，全程停留在当前输入框，不跳出应用。",
                "英文与符号键盘：QWERTY 全键盘布局，支持大小写切换、数字与符号页、长按删除连续退格、地球键切换输入法。",
                "反馈面板：星级评分、反馈类型选择、文本输入与本地存档；反馈列表支持查看与删除。",
                "设置中心：背景风格、强调色、玻璃模糊强度、按键圆角、按键高度、按键音、触感反馈、表情快捷栏开关，修改即时生效。",
                "缓存管理：统计缓存占用，一键清理缓存目录与语音临时文件，清理后自动刷新占用显示。",
                "权限与启用引导：四步引导完成麦克风与语音识别授权、添加键盘、开启完全访问，并实时显示授权状态。",
                "版本更新记录：关于页按大版本、次版本、补丁版本三层折叠展示全部发布记录，当前版本带「当前」标记。",
                "检测更新：读取仓库 Releases 比对版本号，展示新版本更新说明与安装包信息；可在设置中关闭自动检查。",
                "免责声明：应用内提供完整免责声明，说明项目性质、第三方商标关系、平台限制、隐私与责任限制。"
            ]
        )
    ]

    /// 当前版本（最新一条）
    static var current: ModRelease {
        all.first ?? ModRelease(version: "1.0.0", date: "2026-11-30", summary: "首个版本", changes: [])
    }

    /// 按大版本 → 次版本 → 补丁版本三层分组，每层保持发布顺序（新版本在前）。
    static func grouped(_ releases: [ModRelease] = all) -> [ReleaseMajorGroup] {
        var majorOrder: [String] = []
        var majorBuckets: [String: [ModRelease]] = [:]
        var minorOrder: [String: [String]] = [:]
        var minorBuckets: [String: [ModRelease]] = [:]

        for release in releases {
            let major = release.majorKey
            let minor = release.minorKey

            if majorBuckets[major] == nil {
                majorBuckets[major] = []
                majorOrder.append(major)
                minorOrder[major] = []
            }
            majorBuckets[major]?.append(release)

            if minorBuckets[minor] == nil {
                minorBuckets[minor] = []
                minorOrder[major]?.append(minor)
            }
            minorBuckets[minor]?.append(release)
        }

        let currentVersion = releases.first?.version ?? ""

        return majorOrder.map { major in
            let majors = majorBuckets[major] ?? []
            let minors = (minorOrder[major] ?? []).compactMap { minor -> ReleaseMinorGroup? in
                guard let items = minorBuckets[minor], let first = items.first, let last = items.last else { return nil }
                return ReleaseMinorGroup(
                    key: minor,
                    range: "\(last.version) – \(first.version)",
                    releases: items,
                    isCurrent: currentVersion.hasPrefix("\(minor).")
                )
            }
            return ReleaseMajorGroup(
                key: major,
                range: "\(majors.last?.version ?? "") – \(majors.first?.version ?? "")",
                releases: majors,
                minors: minors,
                isCurrent: currentVersion.hasPrefix("\(major).")
            )
        }
    }
}
