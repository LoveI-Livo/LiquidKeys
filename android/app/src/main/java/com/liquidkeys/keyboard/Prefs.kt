package com.liquidkeys.keyboard

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.HapticFeedbackConstants
import android.view.View

/** 设置持久化（SharedPreferences）。键盘与设置界面共用。 */
class Prefs(context: Context) {
    private val sp: SharedPreferences = context.getSharedPreferences("liquidkeys", Context.MODE_PRIVATE)

    var tint: Int = Color.parseColor("#5AC8FA")
        private set
    var backgroundStyle: String = "aurora"
        private set
    var blurIntensity: Float = 0.86f
        private set
    var cornerRadius: Float = 13f
        private set
    var keyHeight: Float = 46f
        private set
    var keySound: Boolean = true
        private set
    var haptic: Boolean = true
        private set
    var dark: Boolean = false
        private set
    var traditional: Boolean = false
        private set
    var oneHand: Int = 0                    // 0 关 / 1 左手 / 2 右手
        private set
    var candidateSize: Float = 18f
        private set
    var spaceLongVoice: Boolean = true
        private set
    var doubleSpacePeriod: Boolean = true
        private set
    var aiBaseUrl: String = ""
        private set
    var aiKey: String = ""
        private set
    var aiModel: String = ""
        private set
    var phrases: String = ""
        private set

    init { reload() }

    fun reload() {
        tint = sp.getInt("tint", Color.parseColor("#5AC8FA"))
        backgroundStyle = sp.getString("background", "aurora") ?: "aurora"
        blurIntensity = sp.getFloat("blur", 0.86f)
        cornerRadius = sp.getFloat("radius", 13f)
        keyHeight = sp.getFloat("keyHeight", 46f)
        keySound = sp.getBoolean("keySound", true)
        haptic = sp.getBoolean("haptic", true)
        dark = sp.getBoolean("dark", false)
        traditional = sp.getBoolean("traditional", false)
        oneHand = sp.getInt("oneHand", 0)
        candidateSize = sp.getFloat("candidateSize", 18f)
        spaceLongVoice = sp.getBoolean("spaceLongVoice", true)
        doubleSpacePeriod = sp.getBoolean("doubleSpacePeriod", true)
        aiBaseUrl = sp.getString("aiBaseUrl", "") ?: ""
        aiKey = sp.getString("aiKey", "") ?: ""
        aiModel = sp.getString("aiModel", "") ?: ""
        phrases = sp.getString("phrases", "") ?: ""
    }

    /** 常用语列表：一行一条 */
    fun phraseList(): MutableList<String> =
        phrases.split("\n").map { it.trim() }.filter { it.isNotEmpty() }.toMutableList()

    fun savePhrases(list: List<String>) {
        set("phrases", list.joinToString("\n"))
    }

    fun set(key: String, value: Any) {
        val e = sp.edit()
        when (value) {
            is Int -> e.putInt(key, value)
            is Float -> e.putFloat(key, value)
            is Boolean -> e.putBoolean(key, value)
            is String -> e.putString(key, value)
        }
        e.apply()
        reload()
    }

    // 颜色
    fun textPrimary(): Int = if (dark) Color.WHITE else Color.rgb(20, 20, 22)
    fun textSecondary(): Int = if (dark) Color.parseColor("#9AA0A6") else Color.parseColor("#6B7280")

    fun keyFill(): Int = if (dark) Color.argb(26, 255, 255, 255) else Color.argb(158, 255, 255, 255)
    fun specialKeyFill(): Int = if (dark) Color.argb(16, 255, 255, 255) else Color.argb(184, 230, 232, 240)

    fun backdropColors(): IntArray = when (backgroundStyle) {
        "dusk" -> if (dark) intArrayOf(Color.rgb(31, 18, 36), Color.rgb(61, 26, 46))
                  else intArrayOf(Color.rgb(255, 230, 224), Color.rgb(230, 219, 250))
        "mono" -> if (dark) intArrayOf(Color.rgb(26, 26, 26), Color.rgb(41, 41, 41))
                  else intArrayOf(Color.rgb(245, 245, 247), Color.rgb(229, 229, 234))
        "custom" -> intArrayOf(
            Color.argb(90, Color.red(tint), Color.green(tint), Color.blue(tint)),
            Color.argb(40, Color.red(tint), Color.green(tint), Color.blue(tint)))
        else -> if (dark) intArrayOf(Color.rgb(15, 23, 46), Color.rgb(26, 41, 71), Color.rgb(41, 31, 77))
                else intArrayOf(Color.rgb(219, 235, 255), Color.rgb(235, 224, 255), Color.rgb(217, 245, 255))
    }

    fun tapFeedback(v: View) {
        if (haptic) {
            val vib = v.context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vib?.vibrate(VibrationEffect.createOneShot(12, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION") vib?.vibrate(12)
            }
        }
        if (keySound) v.playSoundEffect(android.view.SoundEffectConstants.CLICK)
    }
}
