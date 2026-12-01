package com.liquidkeys.keyboard

import android.content.ClipboardManager
import android.content.Context
import android.graphics.Color
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.ViewFlipper

internal data class ToolCard(val id: String, val glyph: String, val label: String)

internal val TOOL_PAGES = listOf(
    listOf(
        ToolCard("oneHand", "◧", "单手模式"),
        ToolCard("miniProgram", "▣", "小程序")
    ),
    listOf(
        ToolCard("translate", "文A", "边写边译"),
        ToolCard("fontFilter", "A", "字体滤镜"),
        ToolCard("adjust", "⌨", "键盘调节"),
        ToolCard("clean", "✦", "文字整理"),
        ToolCard("expressive", "✳", "灵动表达"),
        ToolCard("askAI", "AI", "问 AI"),
        ToolCard("traditional", "繁", "繁体输入")
    ),
    listOf(
        ToolCard("voice", "🎙", "语音转文字"),
        ToolCard("emoji", "☺", "表情"),
        ToolCard("layout", "⌗", "键盘选择"),
        ToolCard("toolbar", "⚙", "定制工具栏"),
        ToolCard("clipboard", "▤", "剪贴板"),
        ToolCard("phrases", "☰", "常用语"),
        ToolCard("recorder", "◉", "AI 录音笔")
    )
)

/** 键盘内三页定制工具栏，与 iOS 端同一套卡片与分页。 */
class ToolboxPanel(
    ctx: Context,
    private val onAction: (String) -> Unit,
    private val onCollapse: () -> Unit,
    private val onSettings: () -> Unit,
    private val onShare: () -> Unit
) : LinearLayout(ctx) {

    private val flipper = ViewFlipper(ctx)
    private val dots = mutableListOf<View>()

    init {
        orientation = VERTICAL
        setBackgroundColor(PANEL_BG)
        addView(buildHeader())
        flipper.layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
        addView(flipper)
        addView(buildDots())
        TOOL_PAGES.forEach { page -> flipper.addView(buildPage(page)) }
        syncDots()
    }

    private fun buildHeader(): View {
        val bar = LinearLayout(context).apply {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(context.dp(8), 0, context.dp(6), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(34))
        }

        val collapse = TextView(context).apply {
            text = "⌃"
            textSize = 16f
            setTextColor(SUB_TEXT)
            gravity = Gravity.CENTER
            layoutParams = LayoutParams(context.dp(30), context.dp(28))
            setOnClickListener { onCollapse() }
        }
        bar.addView(collapse)

        bar.addView(View(context), LayoutParams(0, 1, 1f))

        val share = TextView(context).apply {
            text = "➤ 隔空传送"
            textSize = 12f
            setTextColor(0xFFE6E6EA.toInt())
            gravity = Gravity.CENTER
            background = context.round(CARD_BG, 14)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(28))
            setPadding(context.dp(14), 0, context.dp(14), 0)
            setOnClickListener { onShare() }
        }
        bar.addView(share)

        val gear = TextView(context).apply {
            text = "⚙"
            textSize = 15f
            setTextColor(0xFFE6E6EA.toInt())
            gravity = Gravity.CENTER
            background = context.circle(CARD_BG)
            layoutParams = LayoutParams(context.dp(28), context.dp(28)).apply {
                marginStart = context.dp(8)
            }
            setOnClickListener { onSettings() }
        }
        bar.addView(gear)
        return bar
    }

    private fun buildPage(cards: List<ToolCard>): View {
        val grid = LinearLayout(context).apply {
            orientation = VERTICAL
            setPadding(context.dp(8), context.dp(2), context.dp(8), 0)
        }
        cards.chunked(4).forEach { rowCards ->
            val row = LinearLayout(context).apply {
                orientation = HORIZONTAL
                layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(68))
            }
            rowCards.forEach { card ->
                val cell = LinearLayout(context).apply {
                    orientation = VERTICAL
                    gravity = Gravity.CENTER
                    background = context.round(CARD_BG, 10)
                    isClickable = true
                    setOnClickListener { onAction(card.id) }
                }
                val glyph = TextView(context).apply {
                    text = card.glyph
                    textSize = 17f
                    setTextColor(0xFFEDEDEF.toInt())
                    gravity = Gravity.CENTER
                }
                val label = TextView(context).apply {
                    text = card.label
                    textSize = 10f
                    setTextColor(0xFFB9B9BE.toInt())
                    gravity = Gravity.CENTER
                    maxLines = 1
                    ellipsize = TextUtils.TruncateAt.END
                }
                cell.addView(glyph)
                cell.addView(label, LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(16)).apply {
                    topMargin = context.dp(3)
                })
                val lp = LayoutParams(0, context.dp(64), 1f).apply {
                    marginStart = context.dp(4)
                    marginEnd = context.dp(4)
                    topMargin = context.dp(2)
                }
                row.addView(cell, lp)
            }
            // 补齐空位，保持四列对齐
            repeat(4 - rowCards.size) {
                row.addView(View(context), LayoutParams(0, 1, 1f).apply {
                    marginStart = context.dp(4)
                    marginEnd = context.dp(4)
                })
            }
            grid.addView(row)
        }
        return grid
    }

    private fun buildDots(): View {
        val wrap = LinearLayout(context).apply {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(18))
        }
        TOOL_PAGES.indices.forEach { i ->
            val dot = View(context).apply {
                background = context.circle(Color.WHITE)
                layoutParams = LayoutParams(context.dp(5), context.dp(5)).apply {
                    marginStart = context.dp(3)
                    marginEnd = context.dp(3)
                }
                setOnClickListener {
                    flipper.displayedChild = i
                    syncDots()
                }
            }
            dots.add(dot)
            wrap.addView(dot)
        }
        return wrap
    }

    private fun syncDots() {
        dots.forEachIndexed { i, dot ->
            dot.alpha = if (i == flipper.displayedChild) 0.9f else 0.22f
        }
    }

    fun showPage(index: Int) {
        flipper.displayedChild = index.coerceIn(0, TOOL_PAGES.size - 1)
        syncDots()
    }

    fun togglePage() {
        showPage((flipper.displayedChild + 1) % TOOL_PAGES.size)
    }
}

/** 键盘顶部「边写边译」横条；内容来自剪贴板或宿主输入框。 */
class TranslateStrip(
    ctx: Context,
    private val prefs: Prefs,
    private val sourceText: () -> String,
    private val onInsert: (String) -> Unit,
    private val onClose: () -> Unit
) : LinearLayout(ctx) {

    private var langIndex = 0
    private var draft = ""
    private var result = ""

    private val chips = LinearLayout(ctx)
    private val resultRow = LinearLayout(ctx)
    private val resultText = TextView(ctx)
    private val menu = LinearLayout(ctx)
    private val busyDot = TextView(ctx)
    private var boxRef: TextView? = null

    init {
        orientation = VERTICAL
        setBackgroundColor(PANEL_BG)
        addView(buildHeader())
        addView(buildBox())
        addView(buildMenu())
        addView(buildResult())
        refreshBox()
    }

    private val lang: TranslateApi.Lang get() = TranslateApi.languages[langIndex]

    private fun buildHeader(): View {
        val bar = LinearLayout(context).apply {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(context.dp(8), 0, context.dp(6), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(34))
        }
        bar.addView(TextView(context).apply {
            text = "文A"
            textSize = 11f
            setTextColor(0xFFEDEDEF.toInt())
            gravity = Gravity.CENTER
            layoutParams = LayoutParams(context.dp(26), context.dp(22))
        })

        val langBtn = TextView(context).apply {
            text = "${lang.title} ⌄"
            textSize = 12f
            setTextColor(0xFFE6E6EA.toInt())
            gravity = Gravity.CENTER
            setPadding(context.dp(2), 0, context.dp(8), 0)
            setOnClickListener { cycleLanguage() }
        }
        bar.addView(langBtn)

        val scroll = HorizontalScrollView(context).apply {
            isHorizontalScrollBarEnabled = false
            layoutParams = LayoutParams(0, context.dp(26), 1f)
        }
        chips.orientation = HORIZONTAL
        chips.gravity = Gravity.CENTER_VERTICAL
        scroll.addView(chips, ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(26)))
        bar.addView(scroll)
        buildChips()

        busyDot.text = ""
        busyDot.textSize = 11f
        busyDot.setTextColor(SUB_TEXT)
        busyDot.gravity = Gravity.CENTER
        bar.addView(busyDot, LayoutParams(context.dp(16), context.dp(22)))

        bar.addView(TextView(context).apply {
            text = "收起"
            textSize = 11.5f
            setTextColor(SUB_TEXT)
            gravity = Gravity.CENTER
            setPadding(context.dp(8), 0, context.dp(4), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(26))
            setOnClickListener { onClose() }
        })
        return bar
    }

    private fun buildChips() {
        chips.removeAllViews()
        TranslateApi.languages.forEachIndexed { i, item ->
            val tv = TextView(context).apply {
                text = item.title
                textSize = 12f
                gravity = Gravity.CENTER
                setPadding(context.dp(9), 0, context.dp(9), 0)
                setTextColor(if (i == langIndex) WX_GREEN else 0xFFD2D2D6.toInt())
                background = if (i == langIndex) context.round(0xFF38383B.toInt(), 5) else null
                setOnClickListener {
                    if (i != langIndex) {
                        langIndex = i
                        buildChips()
                        requestTranslate()
                    }
                }
            }
            chips.addView(tv, LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(24)).apply {
                marginEnd = context.dp(6)
            })
        }
    }

    private fun buildBox(): View {
        return TextView(context).apply {
            textSize = 13f
            setTextColor(0xFFEDEDEF.toInt())
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
            setPadding(context.dp(9), context.dp(8), context.dp(9), context.dp(8))
            background = context.round(0xFF2C2C2E.toInt(), 6)
            gravity = Gravity.TOP
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(58)).apply {
                marginStart = context.dp(10)
                marginEnd = context.dp(10)
            }
            setOnClickListener {
                menu.visibility = if (menu.visibility == View.VISIBLE) View.GONE else View.VISIBLE
            }
        }.also { boxRef = it }
    }

    private fun buildMenu(): View {
        menu.orientation = VERTICAL
        menu.visibility = View.GONE
        menu.background = context.round(0xFF232326.toInt(), 6)
        menu.layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            marginStart = context.dp(10)
            marginEnd = context.dp(10)
            topMargin = context.dp(4)
        }
        menu.addView(menuRow("用剪贴板内容") {
            val t = clipboardText()
            if (t.isBlank()) {
                setResult("", "剪贴板是空的")
            } else {
                setSource(t)
            }
        })
        menu.addView(menuRow("用输入框已输入内容") {
            val t = sourceText().trim()
            if (t.isBlank()) {
                setResult("", "输入框里还没有文字")
            } else {
                setSource(t)
            }
        })
        menu.addView(menuRow("清空") {
            draft = ""
            result = ""
            refreshBox()
            resultRow.visibility = View.GONE
            menu.visibility = View.GONE
        })
        return menu
    }

    private fun menuRow(title: String, action: () -> Unit): View =
        TextView(context).apply {
            text = title
            textSize = 12f
            setTextColor(0xFFE6E6EA.toInt())
            gravity = Gravity.CENTER_VERTICAL
            setPadding(context.dp(10), 0, context.dp(10), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(34))
            setOnClickListener {
                menu.visibility = View.GONE
                action()
            }
        }

    private fun buildResult(): View {
        resultRow.orientation = HORIZONTAL
        resultRow.gravity = Gravity.CENTER_VERTICAL
        resultRow.visibility = View.GONE
        resultRow.layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        resultRow.setPadding(context.dp(12), context.dp(5), context.dp(10), 0)

        resultText.textSize = 12.5f
        resultText.setTextColor(0xFFEDEDEF.toInt())
        resultText.maxLines = 2
        resultText.ellipsize = TextUtils.TruncateAt.END
        resultRow.addView(resultText, LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))

        resultRow.addView(TextView(context).apply {
            text = "复制"
            textSize = 10.5f
            setTextColor(SUB_TEXT)
            gravity = Gravity.CENTER
            layoutParams = LayoutParams(context.dp(42), context.dp(24))
            setOnClickListener {
                val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(android.content.ClipData.newPlainText("LiquidKeys", result))
            }
        })

        resultRow.addView(TextView(context).apply {
            text = "插入"
            textSize = 11f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = context.round(WX_GREEN, 12)
            setPadding(context.dp(11), 0, context.dp(11), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(24))
            setOnClickListener { if (result.isNotBlank()) onInsert(result) }
        })
        return resultRow
    }

    private fun cycleLanguage() {
        langIndex = (langIndex + 1) % TranslateApi.languages.size
        buildChips()
        requestTranslate()
    }

    private fun clipboardText(): String {
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        return cm.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.coerceToText(context)?.toString().orEmpty()
    }

    fun setSource(text: String) {
        draft = text.trim().take(200)
        refreshBox()
        requestTranslate()
    }

    private fun refreshBox() {
        boxRef?.text = if (draft.isEmpty()) "输入要翻译的内容" else draft
        boxRef?.setTextColor(if (draft.isEmpty()) 0xFF5A5A5E.toInt() else 0xFFEDEDEF.toInt())
    }

    private fun setResult(text: String, error: String?) {
        result = text
        if (text.isBlank()) {
            resultRow.visibility = if (error != null) View.VISIBLE else View.GONE
            resultText.text = error ?: ""
            resultText.setTextColor(0xFFFF6B63.toInt())
        } else {
            resultRow.visibility = View.VISIBLE
            resultText.text = text
            resultText.setTextColor(0xFFEDEDEF.toInt())
        }
    }

    private fun requestTranslate() {
        val text = draft.trim()
        if (text.isEmpty()) return
        busyDot.text = "…"
        TranslateApi.translate(text, lang, prefs) { out, err ->
            busyDot.text = ""
            if (out != null) setResult(out, null) else setResult("", err)
        }
    }
}

/** 剪贴板 / 常用语双页签面板。 */
class ClipPanel(
    ctx: Context,
    private val prefs: Prefs,
    startTab: Int,
    private val onInsert: (String) -> Unit,
    private val onClose: () -> Unit
) : LinearLayout(ctx) {

    private var tab = startTab
    private val listWrap = LinearLayout(ctx)
    private val tabClip = TextView(ctx)
    private val tabPhrase = TextView(ctx)

    init {
        orientation = VERTICAL
        setBackgroundColor(PANEL_BG)
        addView(buildHeader())
        val scroll = ScrollView(context)
        listWrap.orientation = VERTICAL
        listWrap.setPadding(context.dp(10), context.dp(2), context.dp(10), context.dp(6))
        scroll.addView(listWrap)
        addView(scroll, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        refresh()
    }

    private fun buildHeader(): View {
        val bar = LinearLayout(context).apply {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(context.dp(10), 0, context.dp(8), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(34))
        }
        tabClip.text = "剪贴板"
        tabPhrase.text = "常用语"
        listOf(tabClip, tabPhrase).forEachIndexed { i, tv ->
            tv.textSize = 13f
            tv.gravity = Gravity.CENTER
            tv.setPadding(context.dp(10), 0, context.dp(10), 0)
            tv.layoutParams = LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(26))
            tv.setOnClickListener {
                tab = i
                refresh()
            }
            bar.addView(tv)
        }
        bar.addView(View(context), LayoutParams(0, 1, 1f))
        bar.addView(TextView(context).apply {
            text = "收起"
            textSize = 11.5f
            setTextColor(SUB_TEXT)
            gravity = Gravity.CENTER
            setPadding(context.dp(8), 0, context.dp(4), 0)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, context.dp(26))
            setOnClickListener { onClose() }
        })
        return bar
    }

    private fun refresh() {
        tabClip.setTextColor(if (tab == 0) WX_GREEN else SUB_TEXT)
        tabPhrase.setTextColor(if (tab == 1) WX_GREEN else SUB_TEXT)
        listWrap.removeAllViews()
        if (tab == 0) buildClipList() else buildPhraseList()
    }

    private fun clipboardText(): String {
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        return cm.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.coerceToText(context)?.toString().orEmpty()
    }

    private fun buildClipList() {
        val text = clipboardText().trim()
        if (text.isEmpty()) {
            listWrap.addView(hint("剪贴板是空的"))
            return
        }
        listWrap.addView(row(text) { onInsert(text) })
        listWrap.addView(hint("点击插入到光标处"))
        listWrap.addView(row("＋ 把这段存为常用语") {
            val list = prefs.phraseList()
            if (!list.contains(text)) {
                list.add(text)
                prefs.savePhrases(list)
            }
            tab = 1
            refresh()
        })
    }

    private fun buildPhraseList() {
        val list = prefs.phraseList()
        if (list.isEmpty()) {
            listWrap.addView(hint("还没有常用语，可以在「剪贴板」里存一条"))
            return
        }
        list.forEach { p ->
            val r = row(p) { onInsert(p) }
            r.setOnLongClickListener {
                list.remove(p)
                prefs.savePhrases(list)
                refresh()
                true
            }
            listWrap.addView(r)
        }
        listWrap.addView(hint("长按可删除"))
    }

    private fun row(text: String, action: () -> Unit): TextView =
        TextView(context).apply {
            this.text = text
            textSize = 13f
            setTextColor(0xFFEDEDEF.toInt())
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
            gravity = Gravity.CENTER_VERTICAL
            setPadding(context.dp(10), context.dp(8), context.dp(10), context.dp(8))
            background = context.round(CARD_BG, 8)
            layoutParams = LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                bottomMargin = context.dp(6)
            }
            isClickable = true
            setOnClickListener { action() }
        }

    private fun hint(text: String): TextView =
        TextView(context).apply {
            this.text = text
            textSize = 11f
            setTextColor(DIM_TEXT)
            setPadding(context.dp(10), context.dp(6), context.dp(10), context.dp(6))
        }
}
