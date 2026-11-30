package com.liquidkeys.keyboard

import android.content.Context
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.TypedValue
import android.view.*
import android.view.inputmethod.EditorInfo
import android.widget.*
import androidx.core.content.ContextCompat

/**
 * LiquidKeys Android 输入法服务。
 * 视觉：液态玻璃（渐变背景 + 半透明玻璃键 + 模糊感 + 高光描边）。
 * 语音：Android 原生 SpeechRecognizer 可直接在输入法内录音（无 iOS 的跳转限制）。
 */
class LiquidKeysService : InputMethodService() {

    private lateinit var prefs: Prefs
    private var shiftOn = false
    private var capsLock = false
    private var numbersPage = false
    private var composing = StringBuilder()
    private lateinit var candidateBar: LinearLayout
    private lateinit var composingText: TextView
    private lateinit var keysContainer: LinearLayout
    private lateinit var rootView: FrameLayout
    private var dictation: DictationManager? = null
    private var isDictating = false
    private var lastDeleteTime = 0L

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
        rootView = FrameLayout(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
        }

        // 背景：渐变 + 模糊玻璃感
        val backdrop = GradientView(this, prefs).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        }
        rootView.addSubviewCompat(backdrop)

        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(3), dp(4), dp(3), dp(4))
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        }

        col.addView(buildTopBar())
        col.addView(buildCandidateBar())
        keysContainer = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        col.addView(keysContainer, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        rootView.addSubviewCompat(col)
        rebuildKeys()
        return rootView
    }

    // ---------- 顶部工具栏 ----------
    private fun buildTopBar(): View {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(8), dp(2), dp(8), dp(2))
            background = GlassDrawable(prefs, cornerRadius = dp(11))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(36)).apply { bottomMargin = dp(6) }
        }
        val globe = ImageButton(this).apply {
            setImageResource(android.R.drawable.ic_menu_rotate)
            background = null
            setColorFilter(prefs.textPrimary())
            setOnClickListener { switchToNextInput() }
        }
        bar.addView(globe, LinearLayout.LayoutParams(dp(28), dp(28)))

        val status = TextView(this).apply {
            text = ""
            textSize = 12f
            setTextColor(prefs.textSecondary())
            gravity = Gravity.CENTER
            setPadding(dp(6), 0, dp(6), 0)
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        statusLabel = status
        bar.addView(status)

        val mic = ImageButton(this).apply {
            setImageResource(android.R.drawable.presence_audio_online)
            background = null
            tag = "mic"
            setColorFilter(prefs.tint)
            setOnClickListener { toggleDictation() }
        }
        micButton = mic
        bar.addView(mic, LinearLayout.LayoutParams(dp(28), dp(28)))

        val feedback = ImageButton(this).apply {
            setImageResource(android.R.drawable.ic_menu_help)
            background = null
            setColorFilter(prefs.tint)
            setOnClickListener { showFeedback() }
        }
        bar.addView(feedback, LinearLayout.LayoutParams(dp(28), dp(28)))
        return bar
    }

    private var statusLabel: TextView? = null
    private var micButton: ImageButton? = null

    // ---------- 候选栏 ----------
    private fun buildCandidateBar(): View {
        val wrap = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(8), dp(2), dp(8), dp(2))
            background = GlassDrawable(prefs, cornerRadius = dp(10))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(40)).apply { bottomMargin = dp(6) }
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

    // ---------- 键盘 ----------
    private fun rebuildKeys() {
        keysContainer.removeAllViews()
        val rows = if (numbersPage) Layouts.numbers() else Layouts.letters(shiftOn || capsLock)
        val keyH = dp(prefs.keyHeight.toInt())
        for (row in rows) {
            val rowView = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, keyH).apply { bottomMargin = dp(7) }
            }
            val total = row.sumOf { it.weight.toDouble() }.toFloat()
            for (key in row) {
                val btn = buildKeyView(key)
                val lp = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT,
                    key.weight / total)
                lp.marginEnd = dp(5)
                rowView.addView(btn, lp)
            }
            keysContainer.addView(rowView)
        }
    }

    private fun buildKeyView(key: Key): View {
        val tv: TextView
        if (key.style == Key.Style.SPECIAL) {
            tv = TextView(this)
        } else {
            tv = TextView(this)
        }
        tv.apply {
            text = key.label
            gravity = Gravity.CENTER
            setTextColor(prefs.textPrimary())
            textSize = if (key.style == Key.Style.SPECIAL) 14f else 20f
            background = GlassDrawable(prefs, cornerRadius = dp(prefs.cornerRadius.toInt()),
                special = key.style == Key.Style.SPECIAL)
            isClickable = true
            setOnClickListener { onKey(key) }
            if (key.kind == Key.Kind.DELETE) setOnLongClickListener { startRepeatDelete(); true }
        }
        return tv
    }

    private var repeatHandler: android.os.Handler? = null
    private var repeatRunnable: Runnable? = null

    private fun startRepeatDelete() {
        val h = android.os.Handler(mainLooper)
        val r = object : Runnable {
            override fun run() {
                handleDelete()
                h.postDelayed(this, 55)
            }
        }
        repeatHandler = h
        repeatRunnable = r
        h.postDelayed(r, 320)
        // 松手停止在 onKeyUp 难以拿到，用点击结束后取消
        tv_delete_release_probe = { h.removeCallbacks(r) }
    }
    private var tv_delete_release_probe: (() -> Unit)? = null

    // ---------- 按键逻辑 ----------
    private fun onKey(key: Key) {
        prefs.tapFeedback(rootView)
        when (key.kind) {
            Key.Kind.CHAR -> {
                if (numbersPage) {
                    commitText(key.label)
                } else {
                    composing.append(key.label.lowercase())
                    updateCandidates()
                    if (shiftOn && !capsLock) { shiftOn = false; rebuildKeys() }
                }
            }
            Key.Kind.SHIFT -> {
                if (shiftOn) capsLock = !capsLock else shiftOn = true
                rebuildKeys()
            }
            Key.Kind.DELETE -> handleDelete()
            Key.Kind.RETURN -> {
                commitComposing()
                currentInputConnection?.sendKeyEvent(
                    KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_ENTER))
                currentInputConnection?.sendKeyEvent(
                    KeyEvent(KeyEvent.ACTION_UP, KeyEvent.KEYCODE_ENTER))
            }
            Key.Kind.SPACE -> { commitComposing(); currentInputConnection?.commitText(" ", 1) }
            Key.Kind.NUMBERS -> { numbersPage = true; rebuildKeys() }
            Key.Kind.LETTERS -> { numbersPage = false; rebuildKeys() }
            Key.Kind.MIC -> toggleDictation()
            Key.Kind.FEEDBACK -> showFeedback()
            Key.Kind.GLOBE -> switchToNextInput()
            Key.Kind.EMOJI -> { commitText("😀") }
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
                textSize = if (i == 0) 18f else 17f
                setTextColor(if (i == 0) prefs.tint else prefs.textPrimary())
                setPadding(dp(10), 0, dp(10), 0)
                isClickable = true
                setOnClickListener {
                    commitText(w); composing.clear(); updateCandidates()
                }
            }
            candidateBar.addView(b)
        }
    }

    private fun buildIdleCandidates() {
        val emojis = listOf("😀", "😂", "🥰", "👍", "🎉", "❤️", "🔥", "✨")
        for (e in emojis) {
            val b = TextView(this).apply {
                text = e; textSize = 19f
                setPadding(dp(8), 0, dp(8), 0)
                isClickable = true
                setOnClickListener { commitText(e) }
            }
            candidateBar.addView(b)
        }
    }

    private fun commitComposing() {
        if (composing.isNotEmpty()) {
            val first = PinyinEngine.candidates(composing.toString()).firstOrNull() ?: composing.toString()
            commitText(first)
            composing.clear()
            updateCandidates()
        }
    }

    private fun commitText(t: String) {
        currentInputConnection?.commitText(t, 1)
    }

    private fun replacePartial(text: String) {
        // 语音流式结果：删除上次插入的，再插入新的
        val ic = currentInputConnection ?: return
        if (lastPartialText.isNotEmpty()) {
            repeat(lastPartialText.length) { ic.deleteSurroundingText(1, 0) }
        }
        ic.commitText(text, 1)
        lastPartialText = text
    }
    private var lastPartialText = ""

    // ---------- 语音 ----------
    private fun toggleDictation() {
        if (isDictating) {
            dictation?.stop()
            isDictating = false
            lastPartialText = ""
            refreshMicUI()
        } else {
            if (ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO)
                != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                toast("请先在 App 中授予麦克风权限")
                return
            }
            lastPartialText = ""
            isDictating = true
            refreshMicUI()
            dictation?.start()
        }
    }

    private fun refreshMicUI() {
        micButton?.setColorFilter(if (isDictating) Color.RED else prefs.tint)
        statusLabel?.text = if (isDictating) "正在聆听…" else ""
    }

    private fun showFeedback() {
        val v = FeedbackDialog(this, prefs, object : FeedbackDialog.Listener {
            override fun onSubmit(type: String, rating: Int, text: String) {
                FeedbackStore.enqueue(this@LiquidKeysService, FeedbackItem(rating, type, text, System.currentTimeMillis()))
                toast("已提交，感谢！")
            }
        })
        v.show()
    }

    private fun switchToNextInput() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            switchToNextInputMethod(false)
        } else {
            val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as android.view.inputmethod.InputMethodManager
            val tk = window?.window?.attributes?.token
            if (tk != null) imm.switchToNextInputMethod(tk, false)
        }
    }

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        prefs.reload()
        shiftOn = false; capsLock = false
        numbersPage = false
        composing.clear()
        updateCandidates()
        rebuildKeys()
        rootView.setBackgroundColor(Color.TRANSPARENT)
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

    // ---------- 工具 ----------
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun toast(s: String) = android.widget.Toast.makeText(this, s, android.widget.Toast.LENGTH_SHORT).show()
    private fun FrameLayout.addSubviewCompat(v: View) { addView(v) }
    private fun repeat(n: Int, block: () -> Unit) { for (i in 0 until n) block() }
}

// ---------- 布局数据 ----------
data class Key(
    val kind: Kind,
    val label: String,
    val weight: Float = 1f,
    val style: Style = if (kind == Kind.CHAR) Style.CHAR else Style.SPECIAL
) {
    enum class Kind { CHAR, SHIFT, DELETE, RETURN, SPACE, NUMBERS, LETTERS, MIC, FEEDBACK, GLOBE, EMOJI }
    enum class Style { CHAR, SPECIAL }
}

object Layouts {
    fun letters(upper: Boolean): List<List<Key>> {
        fun c(s: String) = Key(Key.Kind.CHAR, if (upper) s.uppercase() else s)
        return listOf(
            "qwertyuiop".map { c(it.toString()) },
            "asdfghjkl".map { c(it.toString()) },
            listOf(Key(Key.Kind.SHIFT, if (upper) "⇪" else "⇧", 1.4f)) +
                "zxcvbnm".map { c(it.toString()) } +
                listOf(Key(Key.Kind.DELETE, "⌫", 1.4f)),
            listOf(
                Key(Key.Kind.NUMBERS, "123", 1.3f),
                Key(Key.Kind.EMOJI, "☺", 0.9f),
                Key(Key.Kind.MIC, "🎤", 0.9f),
                Key(Key.Kind.SPACE, "空格", 3.4f),
                Key(Key.Kind.FEEDBACK, "反馈", 1.1f),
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
                Key(Key.Kind.MIC, "🎤", 0.9f),
                Key(Key.Kind.SPACE, "空格", 3.0f),
                Key(Key.Kind.FEEDBACK, "反馈", 1.1f),
                Key(Key.Kind.RETURN, "换行", 1.5f)
            )
        )
    }
}
