package com.liquidkeys.keyboard

import android.content.Context
import android.graphics.drawable.GradientDrawable

/** 面板配色，对齐 iOS 端 WX 体系：深色底 + 卡片灰 + 微信绿。 */
internal val PANEL_BG = 0xFF1B1B1D.toInt()
internal val CARD_BG = 0xFF2C2C2E.toInt()
internal val SUB_TEXT = 0xFF9A9AA0.toInt()
internal val DIM_TEXT = 0xFF6E6E73.toInt()
internal val WX_GREEN = 0xFF07C160.toInt()

internal fun Context.dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

internal fun Context.round(color: Int, radiusDp: Int): GradientDrawable =
    GradientDrawable().apply {
        shape = GradientDrawable.RECTANGLE
        cornerRadius = dp(radiusDp).toFloat()
        setColor(color)
    }

internal fun Context.circle(color: Int): GradientDrawable =
    GradientDrawable().apply {
        shape = GradientDrawable.OVAL
        setColor(color)
    }
