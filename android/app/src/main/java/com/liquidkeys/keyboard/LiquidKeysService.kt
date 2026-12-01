package com.liquidkeys.keyboard

import android.app.AlertDialog
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.text.Spannable
import android.text.SpannableString
import android.text.style.RelativeSizeSpan
import android.text.style.SuperscriptSpan
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.content.ContextCompat

/**
 * LiquidKeys Android 输入法服务。
 * 视觉：液态玻璃；键盘结构与 iOS 端一致——顶部工具条（语音胶囊 + 三个圆钮）、
 * 候选栏、三页定制工具栏、边写边译横条、剪贴板 / 常用语面板。
 */
class LiquidKeysService : InputMethodService() {

    private lateinit var prefs: Prefs
    private lateinit var rootView: FrameLayout
    private lateinit var column: LinearLayout
    private lateinit var content: FrameLayout
    private lateinit var keysContainer: LinearLayout
    private lateinit var candidateBar: LinearLayout
    private lateinit var composingText: TextView
    private var statusLabel: TextView? = null
    private var micButton: TextView? = null

    private var toolbox: ToolboxPanel? = null
    private var clipPanel: ClipPanel? = null
    private var strip: TranslateStrip? = null

    private var shiftOn = false
    private var capsLock = false
    private var numbersPage = false
    private var englishMode = false
    private val composing = StringBuilder()
    private var lastSpaceTime = 0L

    private var dictation: DictationManager? = null
    private var isDictating = false
    private var lastPartialText = ""

    private val main = Handler(Looper.getMainLooper())

    override fun onCreate() {
        super.onCreate()
        prefs = Prefs(this)
        dictation = DictationManager(this, object : DictationManager.Listener {
            override fun onPartial(text: String) {
                replacePartial(text)
            }

            override fun onError(msg: String) {
                isDictating = false
                toast(msg)
                refreshMicUI()
            }
        })
    }

    override fun onCreateInputView(): View {
        rootView = FrameLayout(this)
        rootView.setBackgroundColor(Color.TRANSPARENT)

        rootView.addView(GradientView(this, prefs), FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))

        column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }
        column.addView(buildToolbar())
        column.addView(buildCandidateBar())
        content = FrameLayout(this)
        column.addView(content, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        applyOneHand()

        rootView.addView(column, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        showKeys()
        return rootView
    }

    // ---------------- 顶部工具条 ----------------

    private fun buildToolbar(): View {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(4), dp(2), dp(4), dp(2))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(38)).apply { bottomMargin = dp(6) }
        }

        val logo = TextView(this).apply {
            text = "L"
            textSize = 15f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = circle(WX_GREEN)
            layoutParams = LinearLayout.LayoutParams(dp(30), dp(30))
            setOnClickListener { toggleToolbox() }
        }
        bar.addView(logo)

        val pill = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            background = GlassDrawable(prefs, cornerRadius = dp(14))
            layoutParams = LinearLayout.LayoutParams(0, dp(30), 1f).apply {
                marginStart = dp(8)
                marginEnd = dp(8)
            }
            setOnClickListener { toggleDictation() }
        }
        val mic = TextView(this).apply {
            text = "🎤"
            textSize = 13f
            gravity = Gravity.CENTER
        }
        micButton = mic
        pill.addView(mic, LinearLayout.LayoutParams(dp(22), ViewGroup.LayoutParams.WRAP_CONTENT))
        statusLabel = TextView(this).apply {
            text = "语音输入"
            textSize = 12f
            setTextColor(prefs.textSecondary())
            gravity = Gravity.CENTER
            setPadding(dp(4), 0, dp(10), 0)
        }
        pill.addView(statusLabel, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        bar.addView(pill)

        bar.addView(roundButton("文A") { toggleTranslate() })
        bar.addView(roundButton("▦") { toggleToolbox() })
        bar.addView(roundButton("▤") { showClip(0) })
        return bar
    }

    private fun roundButton(label: String, action: () -> Unit): TextView =
        TextView(this).apply {
            text = label
            textSize = 12f
            setTextColor(prefs.textPrimary())
            gravity = Gravity.CENTER
            background = GlassDrawable(prefs, cornerRadius = dp(15))
            layoutParams = LinearLayout.LayoutParams(dp(30), dp(30)).apply { marginStart = dp(6) }
            setOnClickListener { action() }
        }

    // ---------------- 候选栏 ----------------

    private fun buildCandidateBar(): View {
        val wrap = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(8), dp(2), dp(8), dp(2))
            background = GlassDrawable(prefs, cornerRadius = dp(10))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(38)).apply { bottomMargin = dp(6) }
        }
        composingText = TextView(this).apply {
            textSize = 13f
            setTextColor(prefs.textSecondary())
            setPadding(0, 0, dp(8), 0)
            visibility = View.GONE
        }
        wrap.addView(composingText)

        candidateBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val scroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        scroll.addView(candidateBar)
        wrap.addView(scroll, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        return wrap
    }

    // ---------------- 面板切换 ----------------

    private fun showKeys() {
        toolbox = null
        clipPanel = null
        content.removeAllViews()
        keysContainer = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        content.addView(keysContainer, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        rebuildKeys()
    }

    private fun toggleToolbox() {
        if (toolbox != null) {
            showKeys()
            return
        }
        clipPanel = null
        content.removeAllViews()
        val panel = ToolboxPanel(this, { id -> handleAction(id) }, { showKeys() }, { openSettings() }, { shareText() })
        toolbox = panel
        content.addView(panel, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, dp(208)))
    }

    private fun showClip(tab: Int) {
        toolbox = null
        content.removeAllViews()
        val panel = ClipPanel(this, prefs, tab, { text ->
            commit(text)
            showKeys()
        }, { showKeys() })
        clipPanel = panel
        content.addView(panel, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, dp(196)))
    }

    private fun toggleTranslate() {
        showKeys()
        val existing = strip
        if (existing != null) {
            column.removeView(existing)
            strip = null
            return
        }
        val s = TranslateStrip(this, prefs, { currentText() }, { text -> commit(text) }, {
            strip?.let { column.removeView(it) }
            strip = null
        })
        strip = s
        column.addView(s, 0, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        val seed = currentText().ifBlank { clipboardText() }
        if (seed.isNotBlank()) s.setSource(seed)
    }

    // ---------------- 键盘 ----------------

    private fun rebuildKeys() {
        keysContainer.removeAllViews()
        val rows = if (numbersPage) Layouts.numbers() else Layouts.letters(shiftOn || capsLock)
        val keyH = dp(prefs.keyHeight.toInt())
        for (row in rows) {
            val rowView = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
            }
            val total = row.sumOf { it.weight.toDouble() }.toFloat()
            for (key in row) {
                val btn = buildKeyView(key)
                val lp = LinearLayout.LayoutParams(0, keyH, key.weight / total)
                lp.marginEnd = dp(5)
                lp.bottomMargin = dp(6)
                rowView.addView(btn, lp)
            }
            keysContainer.addView(rowView)
        }
    }

    private fun buildKeyView(key: Key): View {
        val tv = TextView(this).apply {
            text = if (key.sup != null) superscriptLabel(key.label, key.sup) else key.label
            gravity = Gravity.CENTER
            setTextColor(prefs.textPrimary())
            textSize = if (key.style == Key.Style.SPECIAL) 13f else 19f
            background = GlassDrawable(prefs, cornerRadius = dp(prefs.cornerRadius.toInt()),
                special = key.style == Key.Style.SPECIAL)
            isClickable = true
            setOnClickListener { onKey(key) }
        }
        if (key.kind == Key.Kind.DELETE) {
            tv.setOnLongClickListener {
                startRepeatDelete()
                true
            }
        }
        if (key.kind == Key.Kind.SPACE && prefs.spaceLongVoice) {
            tv.setOnLongClickListener {
                toggleDictation()
                true
            }
        }
        return tv
    }

    private fun superscriptLabel(label: String, sup: String): CharSequence {
        val sp = SpannableString(label + sup)
        sp.setSpan(SuperscriptSpan(), label.length, sp.length, Spannable.SPAN_EXCLUSIVE_EXCLUSIVE)
        sp.setSpan(RelativeSizeSpan(0.62f), label.length, sp.length, Spannable.SPAN_EXCLUSIVE_EXCLUSIVE)
        return sp
    }

    private fun startRepeatDelete() {
        val h = Handler(mainLooper)
        val r = object : Runnable {
            override fun run() {
                handleDelete()
                h.postDelayed(this, 55)
            }
        }
        h.postDelayed(r, 320)
        main.postDelayed({ h.removeCallbacks(r) }, 2600)
    }

    // ---------------- 按键 ----------------

    private fun onKey(key: Key) {
        prefs.tapFeedback(rootView)
        when (key.kind) {
            Key.Kind.CHAR -> {
                if (numbersPage || englishMode) {
                    commit(key.label)
                } else {
                    composing.append(key.label.lowercase())
                    updateCandidates()
                    if (shiftOn && !capsLock) {
                        shiftOn = false
                        rebuildKeys()
                    }
                }
            }
            Key.Kind.SHIFT -> {
                if (shiftOn) capsLock = !capsLock else shiftOn = true
                rebuildKeys()
            }
            Key.Kind.DELETE -> handleDelete()
            Key.Kind.RETURN -> {
                commitComposing()
                currentInputConnection?.sendKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_ENTER))
                currentInputConnection?.sendKeyEvent(KeyEvent(KeyEvent.ACTION_UP, KeyEvent.KEYCODE_ENTER))
            }
            Key.Kind.SPACE -> {
                if (composing.isNotEmpty()) {
                    commitComposing()
                } else {
                    val before = currentInputConnection?.getTextBeforeCursor(1, 0)?.toString().orEmpty()
                    val now = System.currentTimeMillis()
                    if (prefs.doubleSpacePeriod && before == " " && now - lastSpaceTime < 420) {
                        currentInputConnection?.deleteSurroundingText(1, 0)
                        commit("。")
                    } else {
                        commit(" ")
                    }
                    lastSpaceTime = now
                }
            }
            Key.Kind.COMMA -> {
                commitComposing()
                commit("，")
            }
            Key.Kind.NUMBERS -> {
                numbersPage = true
                rebuildKeys()
            }
            Key.Kind.LETTERS -> {
                numbersPage = false
                rebuildKeys()
            }
            Key.Kind.LANG -> {
                englishMode = !englishMode
                composing.clear()
                updateCandidates()
                rebuildKeys()
                toast(if (englishMode) "English" else "中文")
            }
            Key.Kind.MIC -> toggleDictation()
            Key.Kind.GLOBE -> switchToNextInput()
            Key.Kind.EMOJI -> showEmojiDialog()
        }
    }

    private fun handleDelete() {
        if (composing.isNotEmpty()) {
            composing.deleteCharAt(composing.length - 1)
            updateCandidates()
        } else {
            currentInputConnection?.deleteSurroundingText(1, 0)
        }
    }

    private fun updateCandidates() {
        candidateBar.removeAllViews()
        if (composing.isEmpty()) {
            composingText.visibility = View.GONE
            buildIdleCandidates()
            return
        }
        composingText.visibility = View.VISIBLE
        composingText.text = composing.toString()
        val cands = PinyinEngine.candidates(composing.toString())
        val list = if (cands.isNotEmpty()) cands else listOf(composing.toString())
        for ((i, w) in list.withIndex()) {
            val b = TextView(this).apply {
                text = w
                textSize = prefs.candidateSize + if (i == 0) 0f else -1f
                setTextColor(if (i == 0) WX_GREEN else prefs.textPrimary())
                setPadding(dp(10), 0, dp(10), 0)
                isClickable = true
                setOnClickListener {
                    commit(w)
                    composing.clear()
                    updateCandidates()
                }
            }
            candidateBar.addView(b)
        }
    }

    private fun buildIdleCandidates() {
        val emojis = listOf("😀", "😂", "🥰", "👍", "🎉", "❤️", "🔥", "✨")
        for (e in emojis) {
            val b = TextView(this).apply {
                text = e
                textSize = 19f
                setPadding(dp(8), 0, dp(8), 0)
                isClickable = true
                setOnClickListener { commit(e) }
            }
            candidateBar.addView(b)
        }
    }

    private fun commitComposing() {
        if (composing.isNotEmpty()) {
            val first = PinyinEngine.candidates(composing.toString()).firstOrNull() ?: composing.toString()
            commit(first)
            composing.clear()
            updateCandidates()
        }
    }

    private fun commit(text: String) {
        val out = if (prefs.traditional) ChineseTable.toTraditional(text) else text
        currentInputConnection?.commitText(out, 1)
    }

    private fun currentText(): String =
        currentInputConnection?.getTextBeforeCursor(200, 0)?.toString().orEmpty()

    private fun clipboardText(): String {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        return cm.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.coerceToText(this)?.toString().orEmpty()
    }

    // ---------------- 语音 ----------------

    private fun toggleDictation() {
        if (isDictating) {
            dictation?.stop()
            isDictating = false
            lastPartialText = ""
            refreshMicUI()
            return
        }
        if (ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO)
            != android.content.pm.PackageManager.PERMISSION_GRANTED
        ) {
            toast("请先在 LiquidKeys App 中授予麦克风权限")
            return
        }
        lastPartialText = ""
        isDictating = true
        refreshMicUI()
        dictation?.start()
    }

    private fun refreshMicUI() {
        statusLabel?.text = if (isDictating) "正在聆听…" else "语音输入"
        micButton?.alpha = if (isDictating) 0.45f else 1f
    }

    private fun replacePartial(text: String) {
        val ic = currentInputConnection ?: return
        if (lastPartialText.isNotEmpty()) {
            repeat(lastPartialText.length) { ic.deleteSurroundingText(1, 0) }
        }
        ic.commitText(text, 1)
        lastPartialText = text
    }

    // ---------------- 工具栏动作 ----------------

    private fun handleAction(id: String) {
        when (id) {
            "oneHand" -> {
                prefs.set("oneHand", (prefs.oneHand + 1) % 3)
                applyOneHand()
                toast(if (prefs.oneHand == 0) "单手模式已关闭" else if (prefs.oneHand == 1) "左手模式" else "右手模式")
            }
            "miniProgram" -> toast("小程序需要微信客户端联动，键盘里可用「剪贴板」跨 App 粘贴")
            "translate" -> toggleTranslate()
            "fontFilter" -> pickCandidateSize()
            "adjust" -> pickKeyHeight()
            "clean" -> cleanText()
            "expressive" -> pickKaomoji()
            "askAI" -> askAI()
            "traditional" -> {
                prefs.set("traditional", !prefs.traditional)
                toast(if (prefs.traditional) "已切换为繁体输出" else "已切换为简体输出")
            }
            "voice", "recorder" -> toggleDictation()
            "emoji" -> showEmojiDialog()
            "layout" -> {
                val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                imm.showInputMethodPicker()
            }
            "toolbar" -> openSettings()
            "clipboard" -> showClip(0)
            "phrases" -> showClip(1)
        }
    }

    private fun applyOneHand() {
        val side = dp(56)
        when (prefs.oneHand) {
            1 -> column.setPadding(dp(6), dp(4), side, dp(6))
            2 -> column.setPadding(side, dp(4), dp(6), dp(6))
            else -> column.setPadding(dp(6), dp(4), dp(6), dp(6))
        }
    }

    private fun pickCandidateSize() {
        val options = arrayOf("小 16", "标准 18", "大 21", "特大 24")
        val values = floatArrayOf(16f, 18f, 21f, 24f)
        val current = values.indexOfFirst { it == prefs.candidateSize }.coerceAtLeast(1)
        show(AlertDialog.Builder(this).setTitle("字体滤镜 · 候选字大小")
            .setSingleChoiceItems(options, current) { d, which ->
                prefs.set("candidateSize", values[which])
                updateCandidates()
                d.dismiss()
            })
    }

    private fun pickKeyHeight() {
        val options = arrayOf("紧凑 40", "标准 46", "舒展 52", "超大 58")
        val values = floatArrayOf(40f, 46f, 52f, 58f)
        val current = values.indexOfFirst { it == prefs.keyHeight }.coerceAtLeast(1)
        show(AlertDialog.Builder(this).setTitle("键盘调节 · 按键高度")
            .setSingleChoiceItems(options, current) { d, which ->
                prefs.set("keyHeight", values[which])
                rebuildKeys()
                d.dismiss()
            })
    }

    private fun cleanText() {
        val raw = currentText().ifBlank { clipboardText() }.trim()
        if (raw.isBlank()) {
            toast("输入框和剪贴板都是空的")
            return
        }
        val cleaned = raw.replace(Regex("[ \\t]+"), " ")
            .replace(Regex("\\n{2,}"), "\n")
            .replace(" ,", "，").replace(",", "，")
            .replace(" .", "。").replace(Regex("(?<=[\\u4e00-\\u9fa5])\\.(?=\\s|$)"), "。")
            .trim()
        show(AlertDialog.Builder(this).setTitle("文字整理")
            .setMessage(cleaned)
            .setPositiveButton("插入") { d, _ ->
                if (currentText().isNotBlank()) {
                    val n = currentText().length
                    currentInputConnection?.deleteSurroundingText(n, 0)
                }
                commit(cleaned)
                d.dismiss()
            }
            .setNegativeButton("取消", null))
    }

    private fun pickKaomoji() {
        val items = arrayOf("(๑•̀ㅂ•́)و✧", "(￣▽￣)", "(╯°□°）╯︵ ┻━┻", "(=・ω・=)", "(*/ω＼*)", "ヽ(￣ω￣(￣ω￣〃)ゞ", "(๑´ㅂ`๑)", "┑(￣Д ￣)┍")
        show(AlertDialog.Builder(this).setTitle("灵动表达")
            .setItems(items) { d, which ->
                commit(items[which])
                d.dismiss()
            })
    }

    private fun askAI() {
        val prompt = currentText().ifBlank { clipboardText() }.trim()
        if (prompt.isBlank()) {
            toast("先输入或复制一段内容再问 AI")
            return
        }
        val loading = AlertDialog.Builder(this).setMessage("正在思考…").setCancelable(false).create()
        show(loading)
        TranslateApi.chat(prompt, prefs) { out, err ->
            loading.dismiss()
            if (out == null) {
                toast(err ?: "请求失败")
            } else {
                show(AlertDialog.Builder(this).setTitle("AI 回答")
                    .setMessage(out)
                    .setPositiveButton("插入") { d, _ ->
                        commit(out)
                        d.dismiss()
                    }
                    .setNegativeButton("关闭", null))
            }
        }
    }

    private fun showEmojiDialog() {
        val emojis = listOf(
            "😀", "😄", "😁", "😆", "😂", "🤣", "🥰", "😍",
            "😘", "😊", "😉", "😎", "🤔", "😴", "😭", "😡",
            "👍", "👎", "👏", "🙏", "💪", "🤝", "❤️", "💔",
            "🎉", "🎁", "🔥", "✨", "⭐️", "☀️", "🌙", "🍺",
            "🐶", "🐱", "🌸", "🍀", "🍎", "🍰", "☕️", "🚀"
        )
        val grid = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        emojis.chunked(8).forEach { rowItems ->
            val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            rowItems.forEach { e ->
                row.addView(TextView(this).apply {
                    text = e
                    textSize = 20f
                    gravity = Gravity.CENTER
                    layoutParams = LinearLayout.LayoutParams(0, dp(40), 1f)
                    setOnClickListener {
                        commit(e)
                        dismissDialog()
                    }
                })
            }
            grid.addView(row)
        }
        emojiDialog = AlertDialog.Builder(this).setTitle("表情").setView(grid)
            .setNegativeButton("关闭", null).create()
        emojiDialog?.let { show(it) }
    }

    private var emojiDialog: AlertDialog? = null

    private fun dismissDialog() {
        emojiDialog?.dismiss()
        emojiDialog = null
    }

    private fun openSettings() {
        try {
            val intent = Intent(this, SettingsActivity::class.java)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (t: Throwable) {
            toast("打开设置失败：${t.message}")
        }
    }

    private fun shareText() {
        val text = currentText().ifBlank { clipboardText() }.trim()
        if (text.isBlank()) {
            toast("输入框和剪贴板都是空的")
            return
        }
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        val chooser = Intent.createChooser(send, "隔空传送").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            startActivity(chooser)
        } catch (t: Throwable) {
            toast("没有可用的分享应用")
        }
    }

    // ---------------- 弹窗 ----------------

    private fun show(builder: AlertDialog.Builder) {
        show(builder.create())
    }

    private fun show(dialog: AlertDialog) {
        try {
            dialog.window?.setType(WindowManager.LayoutParams.TYPE_APPLICATION_ATTACHED_DIALOG)
            dialog.window?.addFlags(WindowManager.LayoutParams.FLAG_ALT_FOCUSABLE_IM)
            dialog.show()
        } catch (t: Throwable) {
            toast("弹窗打不开：${t.message}")
        }
    }

    // ---------------- 生命周期 ----------------

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        if (!::content.isInitialized || !::column.isInitialized || !::candidateBar.isInitialized) return
        prefs.reload()
        strip?.let { column.removeView(it) }
        strip = null
        shiftOn = false
        capsLock = false
        numbersPage = false
        composing.clear()
        showKeys()
        updateCandidates()
        refreshMicUI()
        applyOneHand()
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        dictation?.stop()
        isDictating = false
        super.onFinishInputView(finishingInput)
    }

    override fun onDestroy() {
        dictation?.destroy()
        super.onDestroy()
    }

    private fun switchToNextInput() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            switchToNextInputMethod(false)
        } else {
            val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
            val tk = window?.window?.attributes?.token
            if (tk != null) imm.switchToNextInputMethod(tk, false)
        }
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun round(color: Int, r: Int) = GradientFactory.round(this, color, r)
    private fun circle(color: Int) = GradientFactory.circle(this, color)
    private fun toast(s: String) = android.widget.Toast.makeText(this, s, android.widget.Toast.LENGTH_SHORT).show()
}

/** Drawable 工厂，避免在 Service 里重复写 GradientDrawable。 */
object GradientFactory {
    fun round(ctx: Context, color: Int, radiusDp: Int): android.graphics.drawable.GradientDrawable =
        android.graphics.drawable.GradientDrawable().apply {
            shape = android.graphics.drawable.GradientDrawable.RECTANGLE
            cornerRadius = (radiusDp * ctx.resources.displayMetrics.density)
            setColor(color)
        }

    fun circle(ctx: Context, color: Int): android.graphics.drawable.GradientDrawable =
        android.graphics.drawable.GradientDrawable().apply {
            shape = android.graphics.drawable.GradientDrawable.OVAL
            setColor(color)
        }
}

// ---------------- 布局数据 ----------------

data class Key(
    val kind: Kind,
    val label: String,
    val weight: Float = 1f,
    val sup: String? = null,
    val style: Style = if (kind == Kind.CHAR) Style.CHAR else Style.SPECIAL
) {
    enum class Kind { CHAR, SHIFT, DELETE, RETURN, SPACE, NUMBERS, LETTERS, COMMA, LANG, MIC, GLOBE, EMOJI }
    enum class Style { CHAR, SPECIAL }
}

object Layouts {
    fun letters(upper: Boolean): List<List<Key>> {
        fun c(s: String) = Key(Key.Kind.CHAR, if (upper) s.uppercase() else s)
        val top = "qwertyuiop".mapIndexed { i, ch ->
            Key(Key.Kind.CHAR, if (upper) ch.uppercase() else ch.toString(),
                sup = if (i == 9) "0" else "${i + 1}")
        }
        return listOf(
            top,
            "asdfghjkl".map { c(it.toString()) },
            listOf(Key(Key.Kind.SHIFT, if (upper) "⇪" else "⇧", 1.4f)) +
                "zxcvbnm".map { c(it.toString()) } +
                listOf(Key(Key.Kind.DELETE, "⌫", 1.4f)),
            listOf(
                Key(Key.Kind.NUMBERS, "123", 1.3f),
                Key(Key.Kind.EMOJI, "☺", 0.9f),
                Key(Key.Kind.COMMA, "，", 0.9f),
                Key(Key.Kind.SPACE, "🎤", 3.2f),
                Key(Key.Kind.LANG, if (upper) "英/中" else "中/英", 1.1f),
                Key(Key.Kind.RETURN, "换行", 1.4f)
            )
        )
    }

    fun numbers(): List<List<Key>> {
        fun c(s: String) = Key(Key.Kind.CHAR, s)
        return listOf(
            "1234567890".map { c(it.toString()) },
            listOf("-", "/", ":", ";", "(", ")", "¥", "&", "@", "\"").map { c(it) },
            listOf(Key(Key.Kind.DELETE, "⌫", 1.4f)) + listOf(".", ",", "?", "!", "'").map { c(it) },
            listOf(
                Key(Key.Kind.LETTERS, "ABC", 1.5f),
                Key(Key.Kind.COMMA, "，", 0.9f),
                Key(Key.Kind.SPACE, "🎤", 3.0f),
                Key(Key.Kind.LANG, "中/英", 1.1f),
                Key(Key.Kind.RETURN, "换行", 1.5f)
            )
        )
    }
}
