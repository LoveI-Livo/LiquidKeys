package com.liquidkeys.keyboard

import android.content.Context
import java.io.File

/** 缓存管理：计算、清理。 */
object CacheManager {
    fun size(ctx: Context): Long {
        var total = 0L
        listOf(ctx.cacheDir, ctx.externalCacheDir).forEach { dir ->
            dir?.let { total += dirSize(it) }
        }
        return total
    }

    private fun dirSize(dir: File): Long {
        if (!dir.exists()) return 0
        return dir.walkTopDown().filter { it.isFile }.sumOf { it.length() }
    }

    fun clear(ctx: Context) {
        listOf(ctx.cacheDir, ctx.externalCacheDir).forEach { dir ->
            dir?.listFiles()?.forEach { it.deleteRecursively() }
        }
    }

    fun humanSize(ctx: Context): String {
        val b = size(ctx)
        if (b < 1024) return "$b B"
        val kb = b / 1024.0
        if (kb < 1024) return String.format("%.1f KB", kb)
        val mb = kb / 1024.0
        if (mb < 1024) return String.format("%.1f MB", mb)
        return String.format("%.2f GB", mb / 1024.0)
    }
}
