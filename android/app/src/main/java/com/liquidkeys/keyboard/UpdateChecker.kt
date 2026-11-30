package com.liquidkeys.keyboard

import android.content.Context
import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL

/** 语义化版本 */
data class ReleaseVersion(val major: Int, val minor: Int, val patch: Int) : Comparable<ReleaseVersion> {

    override fun compareTo(other: ReleaseVersion): Int {
        if (major != other.major) return major - other.major
        if (minor != other.minor) return minor - other.minor
        return patch - other.patch
    }

    override fun toString(): String = "$major.$minor.$patch"

    companion object {
        /** 解析 "v1.0.0" / "1.0" / "1.2.3-beta" 等写法 */
        fun parse(raw: String?): ReleaseVersion? {
            if (raw.isNullOrBlank()) return null
            var text = raw.trim()
            if (text.startsWith("v", true)) text = text.substring(1)
            val cut = text.indexOfFirst { it == '-' || it == '+' }
            if (cut >= 0) text = text.substring(0, cut)
            val parts = text.split(".")
            val major = parts.getOrNull(0)?.toIntOrNull() ?: return null
            val minor = parts.getOrNull(1)?.toIntOrNull() ?: 0
            val patch = parts.getOrNull(2)?.takeWhile { it.isDigit() }?.toIntOrNull() ?: 0
            return ReleaseVersion(major, minor, patch)
        }
    }
}

data class RemoteAsset(val name: String, val url: String, val size: Long)

data class RemoteRelease(
    val tag: String,
    val version: ReleaseVersion,
    val title: String,
    val notes: String,
    val page: String,
    val assets: List<RemoteAsset>
) {
    /** 优先选 release 版 APK，其次任意 APK */
    val preferredAsset: RemoteAsset?
        get() = assets.firstOrNull { it.name.endsWith(".apk", true) && it.name.contains("release", true) }
            ?: assets.firstOrNull { it.name.endsWith(".apk", true) }
}

/**
 * 检测更新：读取仓库 Releases，按语义化版本比对。
 * 只做检查与展示，下载与安装始终由用户确认。
 */
object UpdateChecker {

    private const val REPO = "LoveI-Livo/LiquidKeys"
    private const val API = "https://api.github.com/repos/$REPO/releases?per_page=20"

    private const val PREFS = "liquidkeys_updates"
    private const val KEY_AUTO = "auto_check"
    private const val KEY_SEEN = "last_seen_version"
    private const val KEY_LAST_CHECKED = "last_checked_at"

    sealed class Result {
        data class Available(val release: RemoteRelease) : Result()
        object UpToDate : Result()
        data class Failed(val message: String) : Result()
    }

    fun check(context: Context, callback: (Result) -> Unit) {
        val app = context.applicationContext
        val thread = Thread {
            val outcome: Result = try {
                fetch(app)
            } catch (e: Exception) {
                Result.Failed(e.message?.takeIf { m -> m.isNotBlank() } ?: "无法连接更新服务，请检查网络")
            }
            if (outcome !is Result.Failed) {
                prefs(app).edit().putLong(KEY_LAST_CHECKED, System.currentTimeMillis()).apply()
            }
            Handler(Looper.getMainLooper()).post { callback(outcome) }
        }
        thread.isDaemon = true
        thread.start()
    }

    private fun fetch(context: Context): Result {
        val conn = (URL(API).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 15_000
            readTimeout = 20_000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "LiquidKeys-Android")
        }
        try {
            val code = conn.responseCode
            if (code !in 200..299) return Result.Failed("更新服务返回 $code")
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val array = JSONArray(body)
            if (array.length() == 0) return Result.Failed("暂未发布可用版本")

            val releases = mutableListOf<RemoteRelease>()
            for (i in 0 until array.length()) {
                val item = array.optJSONObject(i) ?: continue
                if (item.optBoolean("draft", false)) continue
                if (item.optBoolean("prerelease", false)) continue

                val tag = item.optString("tag_name")
                val version = ReleaseVersion.parse(tag) ?: continue

                val assets = mutableListOf<RemoteAsset>()
                val rawAssets = item.optJSONArray("assets") ?: JSONArray()
                for (j in 0 until rawAssets.length()) {
                    val a = rawAssets.optJSONObject(j) ?: continue
                    val name = a.optString("name")
                    val url = a.optString("browser_download_url")
                    if (name.isBlank() || url.isBlank()) continue
                    assets.add(RemoteAsset(name, url, a.optLong("size", 0L)))
                }

                val title = item.optString("name").ifBlank { tag }
                val page = item.optString("html_url").ifBlank { "https://github.com/$REPO/releases" }

                releases.add(RemoteRelease(tag, version, title, item.optString("body"), page, assets))
            }

            val newest = releases.maxByOrNull { it.version } ?: return Result.Failed("暂未发布可用版本")
            val installed = installedVersion(context)
            return if (installed != null && newest.version > installed) {
                Result.Available(newest)
            } else {
                Result.UpToDate
            }
        } finally {
            conn.disconnect()
        }
    }

    fun installedVersion(context: Context): ReleaseVersion? = try {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        ReleaseVersion.parse(info.versionName)
    } catch (e: Exception) {
        null
    }

    fun installedVersionName(context: Context): String = try {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        info.versionName ?: ReleaseHistory.current.version
    } catch (e: Exception) {
        ReleaseHistory.current.version
    }

    // ---------- 开关与已读状态 ----------

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** 自动检查开关，默认开启 */
    fun autoCheck(context: Context): Boolean {
        val p = prefs(context)
        return if (!p.contains(KEY_AUTO)) true else p.getBoolean(KEY_AUTO, true)
    }

    fun setAutoCheck(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_AUTO, enabled).apply()
    }

    fun lastCheckedAt(context: Context): Long = prefs(context).getLong(KEY_LAST_CHECKED, 0L)

    /** 是否需要展示更新说明（从未读过，或读过的版本与当前不一致） */
    fun shouldPresentReleaseNotes(context: Context): Boolean {
        val seen = prefs(context).getString(KEY_SEEN, null) ?: return true
        return seen != ReleaseHistory.current.version
    }

    fun markReleaseNotesSeen(context: Context, version: String) {
        prefs(context).edit().putString(KEY_SEEN, version).apply()
    }
}
