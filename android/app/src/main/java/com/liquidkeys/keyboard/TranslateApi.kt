package com.liquidkeys.keyboard

import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/**
 * 翻译 / 对话。优先用设置里填的 OpenAI 兼容接口；
 * 没填时翻译走 MyMemory 公共接口兜底（无需 key）。
 */
object TranslateApi {

    data class Lang(val title: String, val code: String)

    val languages = listOf(
        Lang("英语", "en"),
        Lang("西班牙语", "es"),
        Lang("法语", "fr"),
        Lang("德语", "de"),
        Lang("葡萄牙语", "pt"),
        Lang("俄语", "ru"),
        Lang("日语", "ja"),
        Lang("韩语", "ko"),
        Lang("意大利语", "it"),
        Lang("泰语", "th"),
        Lang("越南语", "vi"),
        Lang("阿拉伯语", "ar"),
        Lang("简体中文", "zh-CN"),
        Lang("繁体中文", "zh-TW")
    )

    private val main = Handler(Looper.getMainLooper())

    /** 回调在主线程：成功给 result，失败给 error */
    fun translate(text: String, target: Lang, prefs: Prefs, done: (String?, String?) -> Unit) {
        Thread {
            try {
                val out = if (prefs.aiKey.isNotBlank() && prefs.aiBaseUrl.isNotBlank()) {
                    aiTranslate(text, target, prefs)
                } else {
                    publicTranslate(text, target)
                }
                main.post { done(out, null) }
            } catch (t: Throwable) {
                main.post { done(null, t.message ?: "翻译失败") }
            }
        }.start()
    }

    fun chat(prompt: String, prefs: Prefs, done: (String?, String?) -> Unit) {
        if (prefs.aiKey.isBlank() || prefs.aiBaseUrl.isBlank()) {
            done(null, "先在 LiquidKeys App 的设置里填 AI 接口地址和 Key")
            return
        }
        Thread {
            try {
                val body = JSONObject().apply {
                    put("model", prefs.aiModel.ifBlank { "gpt-4o-mini" })
                    put("messages", JSONArray().apply {
                        put(JSONObject().apply {
                            put("role", "user")
                            put("content", prompt)
                        })
                    })
                    put("temperature", 0.6)
                }
                val out = postChat(body, prefs)
                main.post { done(out, null) }
            } catch (t: Throwable) {
                main.post { done(null, t.message ?: "请求失败") }
            }
        }.start()
    }

    // ---------- OpenAI 兼容 ----------

    private fun aiTranslate(text: String, target: Lang, prefs: Prefs): String {
        val body = JSONObject().apply {
            put("model", prefs.aiModel.ifBlank { "gpt-4o-mini" })
            put("messages", JSONArray().apply {
                put(JSONObject().apply {
                    put("role", "system")
                    put("content", "你是翻译引擎。只输出${target.title}译文，不要解释、不要引号。")
                })
                put(JSONObject().apply {
                    put("role", "user")
                    put("content", text)
                })
            })
            put("temperature", 0.2)
        }
        return postChat(body, prefs)
    }

    private fun postChat(body: JSONObject, prefs: Prefs): String {
        val base = prefs.aiBaseUrl.trimEnd('/')
        val url = URL(if (base.endsWith("/v1")) "$base/chat/completions" else "$base/v1/chat/completions")
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 20000
            readTimeout = 40000
            doOutput = true
            setRequestProperty("Content-Type", "application/json")
            setRequestProperty("Authorization", "Bearer ${prefs.aiKey}")
        }
        try {
            val os: OutputStream = conn.outputStream
            os.write(body.toString().toByteArray(Charsets.UTF_8))
            os.flush(); os.close()
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use(BufferedReader::readText).orEmpty()
            if (code !in 200..299) throw IllegalStateException("接口返回 $code")
            val arr = JSONObject(text).optJSONArray("choices")
                ?: throw IllegalStateException("接口返回格式不对")
            val msg = arr.getJSONObject(0).optJSONObject("message")
            return msg?.optString("content")?.trim().orEmpty().ifEmpty {
                throw IllegalStateException("接口没有返回内容")
            }
        } finally {
            conn.disconnect()
        }
    }

    // ---------- 公共翻译 ----------

    private fun publicTranslate(text: String, target: Lang): String {
        val pair = "zh-CN|${if (target.code == "zh-TW") "zh-TW" else target.code}"
        val q = URLEncoder.encode(text.take(480), "UTF-8")
        val url = URL("https://api.mymemory.translated.net/get?q=$q&langpair=$pair")
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 15000
            readTimeout = 25000
            setRequestProperty("Accept", "application/json")
        }
        try {
            val code = conn.responseCode
            val body = conn.inputStream.bufferedReader().use(BufferedReader::readText)
            if (code !in 200..299) throw IllegalStateException("翻译接口返回 $code")
            val obj = JSONObject(body).optJSONObject("responseData")
                ?: throw IllegalStateException("翻译接口返回为空")
            val t = obj.optString("translatedText").trim()
            if (t.isEmpty() || t.contains("MYMEMORY WARNING", true)) {
                throw IllegalStateException("公共翻译接口限流，稍后再试或配置 AI 接口")
            }
            return t
        } finally {
            conn.disconnect()
        }
    }
}
