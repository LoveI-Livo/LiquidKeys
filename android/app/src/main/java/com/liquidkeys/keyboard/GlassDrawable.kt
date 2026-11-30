package com.liquidkeys.keyboard

import android.graphics.*
import android.graphics.drawable.Drawable
import android.view.View

/** 液态玻璃质感 Drawable：半透明填充 + 顶部高光 + 渐变描边。 */
class GlassDrawable(
    private val prefs: Prefs,
    private val cornerRadius: Int = 24,
    private val special: Boolean = false
) : Drawable() {

    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 1.2f
    }
    private val highlight = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }

    override fun draw(canvas: Canvas) {
        val b = bounds
        val rect = RectF(b.left.toFloat(), b.top.toFloat(), b.right.toFloat(), b.bottom.toFloat())
        val r = cornerRadius.toFloat()

        // 填充
        fill.color = if (special) prefs.specialKeyFill() else prefs.keyFill()
        canvas.drawRoundRect(rect, r, r, fill)

        // 顶部内高光（玻璃厚度）
        highlight.shader = LinearGradient(
            0f, rect.top, 0f, rect.top + rect.height() * 0.55f,
            Color.argb(70, 255, 255, 255), Color.argb(0, 255, 255, 255),
            Shader.TileMode.CLAMP
        )
        canvas.drawRoundRect(rect, r, r, highlight)
        highlight.shader = null

        // 渐变描边
        stroke.shader = LinearGradient(
            rect.left, rect.top, rect.right, rect.bottom,
            intArrayOf(Color.argb(140, 255, 255, 255), Color.argb(20, 255, 255, 255), Color.argb(90, 255, 255, 255)),
            null, Shader.TileMode.CLAMP
        )
        val inset = 0.6f
        canvas.drawRoundRect(
            RectF(rect.left + inset, rect.top + inset, rect.right - inset, rect.bottom - inset),
            r, r, stroke)
        stroke.shader = null
    }

    override fun setAlpha(alpha: Int) { }
    override fun setColorFilter(colorFilter: ColorFilter?) { }
    @Deprecated("Deprecated in Java")
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
}

/** 键盘背景：渐变 + 轻微模糊感（用多层渐变模拟玻璃后透出的颜色）。 */
class GradientView(context: android.content.Context, private val prefs: Prefs) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat(); val h = height.toFloat()
        val colors = prefs.backdropColors()
        paint.shader = LinearGradient(0f, 0f, w, h, colors, null, Shader.TileMode.CLAMP)
        canvas.drawRect(0f, 0f, w, h, paint)
        // 叠加一层微光
        paint.shader = LinearGradient(0f, 0f, 0f, h,
            Color.argb(30, 255, 255, 255), Color.argb(0, 0, 0, 0), Shader.TileMode.CLAMP)
        canvas.drawRect(0f, 0f, w, h, paint)
        paint.shader = null
    }
}
