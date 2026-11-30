package com.liquidkeys.keyboard

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class FeedbackItem(
    val rating: Int,
    val type: String,
    val text: String,
    val timestamp: Long
)

/** 反馈本地存储（SharedPreferences JSON）。 */
object FeedbackStore {
    private const val KEY = "feedback_queue"
    private fun sp(ctx: Context) = ctx.getSharedPreferences("liquidkeys_feedback", Context.MODE_PRIVATE)

    fun enqueue(ctx: Context, item: FeedbackItem) {
        val arr = load(ctx).toMutableList()
        arr.add(item)
        save(ctx, arr)
    }

    fun load(ctx: Context): List<FeedbackItem> {
        val raw = sp(ctx).getString(KEY, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).map { i ->
                val o = arr.getJSONObject(i)
                FeedbackItem(
                    o.optInt("rating", 5),
                    o.optString("type", "其他"),
                    o.optString("text", ""),
                    o.optLong("timestamp", 0)
                )
            }
        } catch (e: Exception) { emptyList() }
    }

    fun save(ctx: Context, items: List<FeedbackItem>) {
        val arr = JSONArray()
        items.forEach {
            arr.put(JSONObject().apply {
                put("rating", it.rating)
                put("type", it.type)
                put("text", it.text)
                put("timestamp", it.timestamp)
            })
        }
        sp(ctx).edit().putString(KEY, arr.toString()).apply()
    }

    fun clear(ctx: Context) { sp(ctx).edit().remove(KEY).apply() }
}
