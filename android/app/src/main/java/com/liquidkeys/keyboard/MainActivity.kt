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

        // 应用信息区
        root.addView(TextView(this).apply {
            text = "应用信息"
            textSize = 13f
            setTextColor(Color.parseColor("#8A8A8E"))
            setPadding(0, dp(24), 0, dp(2))
        })
        root.addView(entryCard("检测更新", "v${UpdateChecker.installedVersionName(this)} · 查看版本与更新记录") {
            startActivity(Intent(this@MainActivity, UpdateActivity::class.java))
        })
        root.addView(entryCard("免责声明", "项目性质、商标关系、平台限制与责任限制") {
            startActivity(Intent(this@MainActivity, DisclaimerActivity::class.java))
        })

        root.addView(TextView(this).apply {
            text = "本项目为个人开源技术项目，与腾讯公司及微信输入法无任何关联。"
            textSize = 11f
            setTextColor(Color.parseColor("#9CA3AF"))
            setPadding(0, dp(18), 0, 0)
        })

        scroll.addView(root)
        setContentView(scroll)

        // 首次安装或版本变化后，展示一次当前版本更新内容
        if (UpdateChecker.shouldPresentReleaseNotes(this)) {
            showReleaseNotes()
        }
    }

    /** 更新内容弹窗：只展示当前版本，历史版本去「检测更新」页看 */
    private fun showReleaseNotes() {
        val release = ReleaseHistory.current
        val message = buildString {
            append("v${release.version}　${release.date}\n")
            append(release.summary)
            append("\n\n")
            release.changes.forEach { append("• $it\n") }
            append("\n历史版本请在「检测更新 → 版本更新记录」中查看。")
        }
        android.app.AlertDialog.Builder(this)
            .setTitle("更新内容")
            .setMessage(message)
            .setPositiveButton("知道了") { _, _ ->
                UpdateChecker.markReleaseNotesSeen(this, release.version)
            }
            .setCancelable(false)
            .show()
    }

    private fun entryCard(title: String, detail: String, action: () -> Unit): View {
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(16), dp(18), dp(16))
            background = GradientDrawable().apply {
                cornerRadius = dp(18).toFloat()
                setColor(Color.WHITE)
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(10)
            }
            setOnClickListener { action() }
        }
        card.addView(TextView(this).apply {
            text = title
            textSize = 16f
            setTextColor(Color.rgb(20, 20, 22))
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        })
        card.addView(TextView(this).apply {
            text = detail
            textSize = 12.5f
            setTextColor(Color.parseColor("#6B7280"))
            setPadding(0, dp(5), 0, 0)
        })
        return card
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
