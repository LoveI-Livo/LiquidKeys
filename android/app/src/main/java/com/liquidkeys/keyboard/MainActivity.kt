package com.liquidkeys.keyboard

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.*
import androidx.core.app.ActivityCompat

class MainActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.TRANSPARENT

        val scroll = ScrollView(this)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(40), dp(22), dp(40))
            setBackgroundColor(Color.parseColor("#F2F4F8"))
        }

        root.addView(TextView(this).apply {
            text = "LiquidKeys"
            textSize = 32f
            setTextColor(Color.rgb(20, 20, 22))
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        })
        root.addView(TextView(this).apply {
            text = "液态玻璃 · 无跳转语音输入法"
            textSize = 15f
            setTextColor(Color.parseColor("#6B7280"))
        })

        root.addView(stepCard(1, "授权麦克风", "语音输入需要麦克风权限") {
            ActivityCompat.requestPermissions(this@MainActivity,
                arrayOf(android.Manifest.permission.RECORD_AUDIO), 1001)
        })
        root.addView(stepCard(2, "启用输入法", "系统设置 → 语言与输入法 → 启用 LiquidKeys") {
            startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
        })
        root.addView(stepCard(3, "切换输入法", "在输入框中切换到 LiquidKeys 键盘") {
            val imm = getSystemService(INPUT_METHOD_SERVICE) as android.view.inputmethod.InputMethodManager
            imm.showInputMethodPicker()
        })
        root.addView(stepCard(4, "个性化设置", "调整玻璃效果、颜色、按键、缓存等") {
            startActivity(Intent(this@MainActivity, SettingsActivity::class.java))
        })

        scroll.addView(root)
        setContentView(scroll)
    }

    private fun stepCard(index: Int, title: String, detail: String, action: () -> Unit): View {
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(18), dp(18), dp(18))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(Color.WHITE)
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(14)
            }
        }
        val head = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        head.addView(TextView(this).apply {
            text = "$index"
            textSize = 16f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(Color.parseColor("#5AC8FA")) }
        }, LinearLayout.LayoutParams(dp(30), dp(30)))
        head.addView(TextView(this).apply {
            text = "  $title"; textSize = 16f
            setTextColor(Color.rgb(20, 20, 22))
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        })
        card.addView(head)
        card.addView(TextView(this).apply {
            text = detail; textSize = 13f
            setTextColor(Color.parseColor("#6B7280"))
            setPadding(0, dp(8), 0, dp(10))
        })
        card.addView(Button(this).apply {
            text = "去设置"
            setOnClickListener { action() }
        })
        return card
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
}
