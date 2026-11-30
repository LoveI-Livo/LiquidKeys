package com.liquidkeys.keyboard

import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.ViewGroup
import android.widget.*

/** 反馈对话框：星级 + 类型 + 文本 + 提交。玻璃卡片风格。 */
class FeedbackDialog(
    private val ctx: Context,
    private val prefs: Prefs,
    private val listener: Listener
) {
    interface Listener { fun onSubmit(type: String, rating: Int, text: String) }

    private var rating = 5
    private var selectedType = "体验建议"
    private val types = listOf("体验建议", "功能缺失", "Bug 反馈", "界面问题", "其他")
    private var typeButtons = mutableListOf<Button>()

    fun show() {
        val d = Dialog(ctx).apply { requestWindowFeature(android.view.Window.FEATURE_NO_TITLE) }
        val wrap = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(20), dp(20), dp(20))
            background = GradientDrawable().apply {
                cornerRadius = dp(22).toFloat(); setColor(Color.WHITE)
            }
        }

        wrap.addView(TextView(ctx).apply {
            text = "意见反馈"; textSize = 22f
            setTextColor(Color.rgb(20, 20, 22)); setTypeface(typeface, android.graphics.Typeface.BOLD)
        })
        wrap.addView(TextView(ctx).apply {
            text = "你的反馈会帮助我们做得更好 ❤️"; textSize = 13f
            setTextColor(Color.parseColor("#6B7280")); setPadding(0, dp(4), 0, dp(12))
        })

        wrap.addView(TextView(ctx).apply {
            text = "你有多喜欢 LiquidKeys？"; textSize = 15f
            setTextColor(Color.rgb(20, 20, 22)); setPadding(0, 0, 0, dp(6))
        })
        val stars = LinearLayout(ctx).apply { orientation = LinearLayout.HORIZONTAL }
        val starViews = mutableListOf<TextView>()
        for (i in 1..5) {
            val s = TextView(ctx).apply {
                text = "★"; textSize = 30f
                setTextColor(if (i <= rating) Color.parseColor("#FFB400") else Color.parseColor("#D0D3D9"))
                setPadding(0, 0, dp(10), 0)
                setOnClickListener {
                    rating = i
                    starViews.forEachIndexed { idx, v ->
                        v.setTextColor(if (idx < rating) Color.parseColor("#FFB400") else Color.parseColor("#D0D3D9"))
                    }
                }
            }
            starViews.add(s); stars.addView(s)
        }
        wrap.addView(stars)

        wrap.addView(TextView(ctx).apply {
            text = "反馈类型"; textSize = 15f
            setTextColor(Color.rgb(20, 20, 22)); setPadding(0, dp(14), 0, dp(6))
        })
        val typeGrid = LinearLayout(ctx).apply { orientation = LinearLayout.VERTICAL }
        var row: LinearLayout? = null
        types.forEachIndexed { idx, t ->
            if (idx % 2 == 0) {
                row = LinearLayout(ctx).apply { orientation = LinearLayout.HORIZONTAL }
                typeGrid.addView(row)
            }
            val b = Button(ctx).apply {
                text = t; textSize = 13f
                background = GradientDrawable().apply {
                    cornerRadius = dp(10).toFloat()
                    setColor(if (t == selectedType) prefs.tint else Color.parseColor("#EEF0F4"))
                }
                setTextColor(if (t == selectedType) Color.WHITE else Color.rgb(20, 20, 22))
                setOnClickListener {
                    selectedType = t
                    typeButtons.forEach { btn ->
                        val sel = btn.text == selectedType
                        (btn.background as GradientDrawable).setColor(if (sel) prefs.tint else Color.parseColor("#EEF0F4"))
                        btn.setTextColor(if (sel) Color.WHITE else Color.rgb(20, 20, 22))
                    }
                }
            }
            typeButtons.add(b)
            val lp = LinearLayout.LayoutParams(0, dp(40), 1f).apply { marginEnd = dp(8); bottomMargin = dp(8) }
            row?.addView(b, lp)
        }
        wrap.addView(typeGrid)

        wrap.addView(TextView(ctx).apply {
            text = "详细描述"; textSize = 15f
            setTextColor(Color.rgb(20, 20, 22)); setPadding(0, dp(6), 0, dp(6))
        })
        val et = EditText(ctx).apply {
            hint = "请输入你的建议或遇到的问题…"
            minLines = 3
            background = GradientDrawable().apply {
                cornerRadius = dp(12).toFloat(); setColor(Color.parseColor("#F5F6F8"))
            }
            setPadding(dp(12), dp(10), dp(12), dp(10))
        }
        wrap.addView(et, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))

        val submit = Button(ctx).apply {
            text = "提交反馈"; textSize = 16f
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                cornerRadius = dp(14).toFloat(); setColor(prefs.tint)
            }
            setOnClickListener {
                val text = et.text.toString().trim()
                if (text.isEmpty()) {
                    Toast.makeText(ctx, "请填写描述", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }
                listener.onSubmit(selectedType, rating, text)
                dismiss()
            }
        }
        wrap.addView(submit, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, dp(50)).apply { topMargin = dp(16) })

        val scroll = ScrollView(ctx).apply { addView(wrap) }
        d.setContentView(scroll)
        d.window?.setBackgroundDrawableResource(android.R.color.transparent)
        d.window?.setLayout(
            (ctx.resources.displayMetrics.widthPixels * 0.92).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT)
        d.window?.setGravity(Gravity.CENTER)
        d.setOnDismissListener { }
        d.show()
        dialogRef = d
    }

    private var dialogRef: Dialog? = null
    private fun dismiss() { dialogRef?.dismiss() }
    private fun dp(v: Int) = (v * ctx.resources.displayMetrics.density).toInt()
}
