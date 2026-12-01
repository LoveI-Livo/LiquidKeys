package com.liquidkeys.keyboard

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup
import android.widget.*

class SettingsActivity : Activity() {

    private lateinit var prefs: Prefs
    private lateinit var root: LinearLayout
    private lateinit var cacheLabel: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = Prefs(this)

        val scroll = ScrollView(this)
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(40), dp(20), dp(40))
            setBackgroundColor(Color.parseColor("#F2F4F8"))
        }
        root.addView(TextView(this).apply {
            text = "设置"; textSize = 28f
            setTextColor(Color.rgb(20, 20, 22))
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        })

        // 外观
        section("外观")
        val styles = arrayOf("aurora" to "极光", "dusk" to "暮色", "mono" to "纯色玻璃", "custom" to "自定义")
        root.addView(picker("背景风格", styles.map { it.second }.toTypedArray(),
            styles.indexOfFirst { it.first == prefs.backgroundStyle }.coerceAtLeast(0)) { idx ->
            prefs.set("background", styles[idx].first)
        })
        root.addView(slider("玻璃模糊强度", prefs.blurIntensity, 0f, 1f) { v ->
            prefs.set("blur", v)
        })
        root.addView(slider("按键圆角", prefs.cornerRadius, 4f, 24f) { v ->
            prefs.set("radius", v)
        })
        root.addView(slider("按键高度", prefs.keyHeight, 38f, 58f) { v ->
            prefs.set("keyHeight", v)
        })
        root.addView(switchRow("深色玻璃", prefs.dark) { on -> prefs.set("dark", on) })

        // 按键
        section("按键")
        root.addView(switchRow("按键音", prefs.keySound) { on -> prefs.set("keySound", on) })
        root.addView(switchRow("触感反馈", prefs.haptic) { on -> prefs.set("haptic", on) })
        root.addView(switchRow("繁体输出", prefs.traditional) { on -> prefs.set("traditional", on) })
        root.addView(switchRow("双击空格出句号", prefs.doubleSpacePeriod) { on -> prefs.set("doubleSpacePeriod", on) })
        root.addView(switchRow("长按空格说话", prefs.spaceLongVoice) { on -> prefs.set("spaceLongVoice", on) })

        // AI 接口：填了走自己的模型，没填翻译走公共接口
        section("AI 接口")
        root.addView(inputRow("接口地址", prefs.aiBaseUrl, "https://api.openai.com/v1") { v -> prefs.set("aiBaseUrl", v) })
        root.addView(inputRow("API Key", prefs.aiKey, "sk-…（不填则翻译走公共接口）") { v -> prefs.set("aiKey", v) })
        root.addView(inputRow("模型", prefs.aiModel, "gpt-4o-mini") { v -> prefs.set("aiModel", v) })
        root.addView(TextView(this).apply {
            text = "「问 AI」需要填接口；「边写边译」不填也能用，走 MyMemory 公共翻译。"
            textSize = 12f
            setTextColor(Color.parseColor("#86909C"))
            setPadding(dp(4), 0, dp(4), dp(10))
        })
        root.addView(buttonRow("恢复默认设置", Color.parseColor("#F53F3F")) {
            prefs.set("tint", Color.parseColor("#5AC8FA"))
            prefs.set("background", "aurora")
            prefs.set("blur", 0.86f)
            prefs.set("radius", 13f)
            prefs.set("keyHeight", 46f)
            prefs.set("keySound", true)
            prefs.set("haptic", true)
            prefs.set("dark", false)
            recreate()
        })

        // 存储
        section("存储")
        cacheLabel = TextView(this).apply {
            text = "缓存占用：${CacheManager.humanSize(this@SettingsActivity)}"
            textSize = 14f; setTextColor(Color.parseColor("#6B7280"))
            setPadding(0, dp(8), 0, dp(8))
        }
        root.addView(cacheLabel)
        root.addView(buttonRow("清理缓存", Color.parseColor("#1664FF")) {
            CacheManager.clear(this)
            cacheLabel.text = "缓存占用：${CacheManager.humanSize(this)}"
            Toast.makeText(this, "已清理", Toast.LENGTH_SHORT).show()
        })

        // 反馈
        section("反馈")
        val count = FeedbackStore.load(this).size
        root.addView(TextView(this).apply {
            text = "已提交反馈：$count 条"
            textSize = 14f; setTextColor(Color.parseColor("#6B7280"))
            setPadding(0, dp(8), 0, dp(8))
        })
        root.addView(buttonRow("查看/清空反馈", Color.parseColor("#00B42A")) {
            FeedbackStore.clear(this)
            Toast.makeText(this, "已清空反馈记录", Toast.LENGTH_SHORT).show()
        })

        scroll.addView(root)
        setContentView(scroll)
    }

    private fun section(t: String) {
        root.addView(TextView(this).apply {
            text = t; textSize = 13f
            setTextColor(Color.parseColor("#86909C"))
            setPadding(0, dp(20), 0, dp(6))
        })
    }

    private fun card(v: android.view.View): android.view.View {
        val wrap = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(12), dp(16), dp(12))
            background = GradientDrawable().apply {
                cornerRadius = dp(14).toFloat(); setColor(Color.WHITE)
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(8) }
            addView(v)
        }
        return wrap
    }

    private fun picker(title: String, options: Array<String>, selected: Int, onChange: (Int) -> Unit): android.view.View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        col.addView(TextView(this).apply { text = title; textSize = 15f; setTextColor(Color.rgb(20,20,22)) })
        val spin = Spinner(this)
        spin.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, options)
        spin.setSelection(selected)
        spin.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(p: AdapterView<*>?, v: android.view.View?, pos: Int, id: Long) { onChange(pos) }
            override fun onNothingSelected(p: AdapterView<*>?) {}
        }
        col.addView(spin)
        return card(col)
    }

    private fun slider(title: String, value: Float, min: Float, max: Float, onChange: (Float) -> Unit): android.view.View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val label = TextView(this).apply {
            text = "$title  ${String.format("%.2f", value)}"; textSize = 15f; setTextColor(Color.rgb(20,20,22))
        }
        col.addView(label)
        val sb = SeekBar(this).apply {
            this.max = 100
            progress = (((value - min) / (max - min)) * 100).toInt()
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(s: SeekBar?, p: Int, fromUser: Boolean) {
                    val v = min + (max - min) * p / 100f
                    label.text = "$title  ${String.format("%.2f", v)}"
                    onChange(v)
                }
                override fun onStartTrackingTouch(s: SeekBar?) {}
                override fun onStopTrackingTouch(s: SeekBar?) {}
            })
        }
        col.addView(sb)
        return card(col)
    }

    private fun switchRow(title: String, checked: Boolean, onChange: (Boolean) -> Unit): android.view.View {
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        row.addView(TextView(this).apply { text = title; textSize = 15f; setTextColor(Color.rgb(20,20,22)) },
            LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        val sw = android.widget.Switch(this).apply {
            isChecked = checked
            setOnCheckedChangeListener { _, b -> onChange(b) }
        }
        row.addView(sw)
        return card(row)
    }

    private fun buttonRow(title: String, color: Int, onClick: () -> Unit): android.view.View {
        val btn = Button(this).apply {
            text = title
            setTextColor(color)
            background = GradientDrawable().apply {
                cornerRadius = dp(14).toFloat(); setColor(Color.WHITE)
            }
            setOnClickListener { onClick() }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(8) }
        }
        return btn
    }

    private fun inputRow(title: String, value: String, hint: String, onChange: (String) -> Unit): android.view.View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        col.addView(TextView(this).apply {
            text = title; textSize = 15f; setTextColor(Color.rgb(20, 20, 22))
        })
        val et = EditText(this).apply {
            setText(value)
            this.hint = hint
            textSize = 13f
            maxLines = 1
            addTextChangedListener(object : android.text.TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun afterTextChanged(s: android.text.Editable?) { onChange(s?.toString()?.trim().orEmpty()) }
            })
        }
        col.addView(et)
        return card(col)
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
}
