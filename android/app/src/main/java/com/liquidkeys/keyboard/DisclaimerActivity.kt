package com.liquidkeys.keyboard

import android.app.Activity
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** 应用内免责声明全文（摘要版）。完整法律文本见仓库 DISCLAIMER.md。 */
class DisclaimerActivity : Activity() {

    private val accent = Color.parseColor("#1664FF")
    private val textPrimary = Color.parseColor("#141416")
    private val textSecondary = Color.parseColor("#8A8A8E")
    private val textBody = Color.parseColor("#3A3A3E")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(16), dp(18), dp(28))
        }

        root.addView(LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            addView(TextView(this@DisclaimerActivity).apply {
                text = "‹ 返回"
                textSize = 15f
                setTextColor(accent)
                setPadding(0, dp(6), dp(12), dp(6))
                setOnClickListener { finish() }
            })
            addView(TextView(this@DisclaimerActivity).apply {
                text = "免责声明"
                textSize = 20f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(textPrimary)
            })
        })

        // 首段
        root.addView(card().apply {
            addView(TextView(this@DisclaimerActivity).apply {
                text = "最后更新：${DisclaimerText.UPDATED}　适用版本：v${ReleaseHistory.current.version}"
                textSize = 11.5f
                setTextColor(textSecondary)
            })
            addView(TextView(this@DisclaimerActivity).apply {
                text = "请在下载、安装或使用本项目前完整阅读。一旦使用，即视为你已阅读、理解并同意以下全部内容。如不同意，请立即停止使用并删除本项目及其全部副本。"
                textSize = 12.5f
                setTextColor(textBody)
                setLineSpacing(dp(3).toFloat(), 1f)
                setPadding(0, dp(8), 0, 0)
            })
        }, margin(top = 14))

        // 各章节
        DisclaimerText.sections.forEachIndexed { index, (title, lines) ->
            root.addView(card(16).apply {
                addView(TextView(this@DisclaimerActivity).apply {
                    text = "${index + 1}. $title"
                    textSize = 14f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(textPrimary)
                })
                for (line in lines) {
                    val row = LinearLayout(this@DisclaimerActivity).apply {
                        orientation = LinearLayout.HORIZONTAL
                        setPadding(0, dp(8), 0, 0)
                    }
                    row.addView(TextView(this@DisclaimerActivity).apply {
                        text = "•"
                        textSize = 12f
                        setTextColor(accent)
                    })
                    row.addView(TextView(this@DisclaimerActivity).apply {
                        text = line
                        textSize = 12.5f
                        setTextColor(textBody)
                        setLineSpacing(dp(3).toFloat(), 1f)
                    }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).also {
                        it.marginStart = dp(8)
                    })
                    addView(row)
                }
            }, margin(top = 10))
        }

        root.addView(TextView(this).apply {
            text = "完整版免责声明（含全部条款与法律用语）见仓库根目录 DISCLAIMER.md。本页为应用内摘要，二者不一致时以仓库版本为准。"
            textSize = 11f
            setTextColor(textSecondary)
            setLineSpacing(dp(2).toFloat(), 1f)
        }, margin(top = 14))

        setContentView(ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#F4F6FB"))
            addView(root)
        })
    }

    private fun card(radius: Int = 18): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(14), dp(14), dp(14), dp(14))
        background = GradientDrawable().apply {
            cornerRadius = dp(radius).toFloat()
            setColor(Color.parseColor("#F7FFFFFF"))
            setStroke(dp(1), Color.parseColor("#1F000000"))
        }
    }

    private fun margin(top: Int = 0): LinearLayout.LayoutParams =
        LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).also { it.topMargin = dp(top) }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()
}
