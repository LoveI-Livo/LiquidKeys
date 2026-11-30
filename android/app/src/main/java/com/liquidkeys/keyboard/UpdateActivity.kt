package com.liquidkeys.keyboard

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Switch
import android.widget.TextView
import android.widget.Toast

/**
 * 检测更新 + 版本更新记录 + 免责声明入口。
 *
 * 展示结构对齐仓库发布记录：
 *   1.x 系列 → 1.0 系列 → v1.0.0（日期 · 摘要 ·「当前」）→ 条目列表
 * 每层单独折叠，同层同时只展开一组。
 */
class UpdateActivity : Activity() {

    private lateinit var root: LinearLayout
    private var openMajor: String? = null
    private var openMinor: String? = null
    private var openRelease: String? = null

    private var checking = false
    private var lastError: String? = null
    private var available: RemoteRelease? = null

    private val accent = Color.parseColor("#1664FF")
    private val textPrimary = Color.parseColor("#141416")
    private val textSecondary = Color.parseColor("#8A8A8E")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(16), dp(18), dp(28))
        }
        val scroll = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#F4F6FB"))
            addView(root)
        }
        setContentView(scroll)
        render()

        if (UpdateChecker.autoCheck(this)) {
            runCheck(silent = true)
        }
    }

    // MARK: - 渲染

    private fun render() {
        root.removeAllViews()

        root.addView(topBar())
        root.addView(versionCard(), margin(top = 14))
        root.addView(actionCard(), margin(top = 12))
        statusCard()?.let { root.addView(it, margin(top = 12)) }
        root.addView(historySection(), margin(top = 20))
        root.addView(disclaimerEntry(), margin(top = 12))

        root.addView(TextView(this).apply {
            text = "更新说明与安装包来自项目仓库 Releases。第三方镜像、网盘或群聊中流传的安装包可能被篡改，请勿使用。"
            textSize = 11f
            setTextColor(textSecondary)
            setLineSpacing(dp(2).toFloat(), 1f)
        }, margin(top = 14))
    }

    private fun topBar(): View = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        addView(TextView(this@UpdateActivity).apply {
            text = "‹ 返回"
            textSize = 15f
            setTextColor(accent)
            setPadding(0, dp(6), dp(12), dp(6))
            setOnClickListener { finish() }
        })
        addView(TextView(this@UpdateActivity).apply {
            text = "检测更新"
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(textPrimary)
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
    }

    private fun versionCard(): View {
        val version = UpdateChecker.installedVersionName(this)
        val build = try {
            packageManager.getPackageInfo(packageName, 0).let {
                @Suppress("DEPRECATION") it.versionCode.toString()
            }
        } catch (_: Exception) { "1" }

        return card().apply {
            val row = LinearLayout(this@UpdateActivity).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
            }
            row.addView(LinearLayout(this@UpdateActivity).apply {
                orientation = LinearLayout.VERTICAL
                addView(TextView(this@UpdateActivity).apply {
                    text = "LiquidKeys v$version"
                    textSize = 17f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(textPrimary)
                })
                addView(TextView(this@UpdateActivity).apply {
                    text = "构建 $build · Android ${android.os.Build.VERSION.RELEASE}"
                    textSize = 12f
                    setTextColor(textSecondary)
                    setPadding(0, dp(3), 0, 0)
                })
            }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))

            row.addView(badge(statusLabel(), statusColor()))
            addView(row)
        }
    }

    private fun actionCard(): View = card().apply {
        addView(TextView(this@UpdateActivity).apply {
            text = if (checking) "正在检查版本" else if (lastError != null) "重新检查" else "检查更新"
            textSize = 15f
            gravity = Gravity.CENTER
            setTextColor(accent)
            setPadding(0, dp(11), 0, dp(11))
            background = GradientDrawable().apply {
                cornerRadius = dp(12).toFloat()
                setColor(Color.parseColor("#1A1664FF"))
            }
            setOnClickListener { if (!checking) runCheck(silent = false) }
        })

        val switchRow = LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(12), 0, 0)
        }
        switchRow.addView(TextView(this@UpdateActivity).apply {
            text = "自动检查更新"
            textSize = 14f
            setTextColor(textPrimary)
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        switchRow.addView(Switch(this@UpdateActivity).apply {
            isChecked = UpdateChecker.autoCheck(this@UpdateActivity)
            setOnCheckedChangeListener { _, on -> UpdateChecker.setAutoCheck(this@UpdateActivity, on) }
        })
        addView(switchRow)

        addView(TextView(this@UpdateActivity).apply {
            text = "每次打开应用时检查新版本；下载与安装始终由你确认，应用不会静默安装。"
            textSize = 11.5f
            setTextColor(textSecondary)
            setLineSpacing(dp(2).toFloat(), 1f)
            setPadding(0, dp(8), 0, 0)
        })

        val checkedAt = UpdateChecker.lastCheckedAt(this@UpdateActivity)
        if (checkedAt > 0) {
            addView(TextView(this@UpdateActivity).apply {
                text = "上次检查：" + android.text.format.DateFormat.format("yyyy-MM-dd HH:mm", checkedAt)
                textSize = 11f
                setTextColor(textSecondary)
                setPadding(0, dp(6), 0, 0)
            })
        }
    }

    private fun statusCard(): View? {
        available?.let { release ->
            return card().apply {
                addView(LinearLayout(this@UpdateActivity).apply {
                    orientation = LinearLayout.HORIZONTAL
                    gravity = Gravity.CENTER_VERTICAL
                    addView(TextView(this@UpdateActivity).apply {
                        text = "发现新版本 ${release.version}"
                        textSize = 15f
                        typeface = Typeface.DEFAULT_BOLD
                        setTextColor(textPrimary)
                    }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
                    addView(TextView(this@UpdateActivity).apply {
                        text = release.tag
                        textSize = 11f
                        setTextColor(textSecondary)
                    })
                })

                addView(TextView(this@UpdateActivity).apply {
                    text = if (release.notes.isBlank()) "此版本未提供更新说明。" else release.notes
                    textSize = 12f
                    setTextColor(Color.parseColor("#4A4A4E"))
                    setLineSpacing(dp(3).toFloat(), 1f)
                    setPadding(0, dp(10), 0, 0)
                })

                release.preferredAsset?.let { asset ->
                    addView(TextView(this@UpdateActivity).apply {
                        text = "安装包：${asset.name}（${formatSize(asset.size)}）"
                        textSize = 11f
                        setTextColor(textSecondary)
                        setPadding(0, dp(8), 0, 0)
                    })
                    addView(TextView(this@UpdateActivity).apply {
                        text = "下载 ${asset.name}"
                        textSize = 14f
                        gravity = Gravity.CENTER
                        setTextColor(accent)
                        setPadding(0, dp(10), 0, dp(10))
                        background = GradientDrawable().apply {
                            cornerRadius = dp(11).toFloat()
                            setColor(Color.parseColor("#1A1664FF"))
                        }
                        setOnClickListener {
                            runCatching { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(asset.url))) }
                                .onFailure { toast("无法打开下载链接，请检查网络后重试") }
                        }
                    }, margin(top = 10))
                }

                addView(TextView(this@UpdateActivity).apply {
                    text = "查看版本与下载入口"
                    textSize = 13f
                    gravity = Gravity.CENTER
                    setTextColor(textSecondary)
                    setPadding(0, dp(10), 0, 0)
                    setOnClickListener {
                        runCatching { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(release.page))) }
                            .onFailure { toast("无法打开发布页") }
                    }
                })
            }
        }

        lastError?.let { reason ->
            return card().apply {
                addView(TextView(this@UpdateActivity).apply {
                    text = "⚠ $reason"
                    textSize = 12.5f
                    setTextColor(Color.parseColor("#D25F00"))
                    setLineSpacing(dp(2).toFloat(), 1f)
                })
            }
        }

        return null
    }

    // MARK: - 版本更新记录（三层折叠）

    private fun historySection(): View = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL

        val head = LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        head.addView(TextView(this@UpdateActivity).apply {
            text = "版本更新记录"
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(textPrimary)
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        head.addView(TextView(this@UpdateActivity).apply {
            text = "RELEASE / " + UpdateChecker.installedVersionName(this@UpdateActivity)
            textSize = 11f
            setTextColor(textSecondary)
            typeface = Typeface.MONOSPACE
        })
        addView(head)

        addView(TextView(this@UpdateActivity).apply {
            text = "从 v1.0.0 起，每次更新、修改与修复都记录在对应版本里。点版本展开。"
            textSize = 12f
            setTextColor(textSecondary)
            setLineSpacing(dp(2).toFloat(), 1f)
            setPadding(0, dp(8), 0, dp(10))
        })

        for (major in ReleaseHistory.grouped()) {
            addView(majorCard(major), margin(top = 8))
        }
    }

    private fun majorCard(group: ReleaseMajorGroup): View {
        val open = openMajor == group.key
        val wrapper = card(16)
        wrapper.addView(
            groupHeader(
                title = "${group.key}.x 系列",
                subtitle = "${group.range} · ${group.releases.size} 个版本 · ${group.releases.firstOrNull()?.summary ?: ""}",
                isCurrent = group.isCurrent,
                compact = false,
                expanded = open
            ) {
                openMajor = if (open) null else group.key
                if (!open) { openMinor = null; openRelease = null }
                render()
            }
        )

        if (open) {
            val box = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(dp(10), dp(0), dp(10), dp(12))
            }
            for (minor in group.minors) {
                box.addView(minorCard(minor), margin(top = 8))
            }
            wrapper.addView(box)
        }
        return wrapper
    }

    private fun minorCard(group: ReleaseMinorGroup): View {
        val open = openMinor == group.key
        val wrapper = card(14)
        wrapper.addView(
            groupHeader(
                title = "${group.key} 系列",
                subtitle = "${group.range} · ${group.releases.size} 个版本 · ${group.releases.firstOrNull()?.summary ?: ""}",
                isCurrent = group.isCurrent,
                compact = true,
                expanded = open
            ) {
                openMinor = if (open) null else group.key
                openRelease = null
                render()
            }
        )

        if (open) {
            val box = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(dp(8), dp(0), dp(8), dp(10))
            }
            for (release in group.releases) {
                box.addView(releaseCard(release), margin(top = 8))
            }
            wrapper.addView(box)
        }
        return wrapper
    }

    private fun releaseCard(release: ModRelease): View {
        val open = openRelease == release.version
        val isCurrent = release.version == ReleaseHistory.current.version
        val wrapper = card(12)

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.TOP
            setOnClickListener {
                openRelease = if (open) null else release.version
                render()
            }
        }

        header.addView(LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.VERTICAL
            addView(LinearLayout(this@UpdateActivity).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                addView(TextView(this@UpdateActivity).apply {
                    text = "v${release.version}"
                    textSize = 14f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(textPrimary)
                })
                addView(TextView(this@UpdateActivity).apply {
                    text = release.date
                    textSize = 11f
                    setTextColor(textSecondary)
                    setPadding(dp(8), 0, 0, 0)
                })
                if (isCurrent) {
                    addView(badge("当前", accent), margin(left = 8))
                }
            })
            addView(TextView(this@UpdateActivity).apply {
                text = release.summary
                textSize = 12f
                setTextColor(textSecondary)
                setLineSpacing(dp(2).toFloat(), 1f)
                setPadding(0, dp(4), 0, 0)
            })
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))

        header.addView(TextView(this@UpdateActivity).apply {
            text = if (open) "︿" else "﹀"
            textSize = 12f
            setTextColor(textSecondary)
        })

        wrapper.addView(header)

        if (open) {
            val box = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(0, dp(10), 0, dp(2))
            }
            for (change in release.changes) {
                val row = LinearLayout(this@UpdateActivity).apply {
                    orientation = LinearLayout.HORIZONTAL
                    setPadding(0, 0, 0, dp(8))
                }
                row.addView(TextView(this@UpdateActivity).apply {
                    text = "•"
                    textSize = 13f
                    setTextColor(accent)
                })
                row.addView(TextView(this@UpdateActivity).apply {
                    text = change
                    textSize = 13f
                    setTextColor(Color.parseColor("#3A3A3E"))
                    setLineSpacing(dp(3).toFloat(), 1f)
                }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).also {
                    it.marginStart = dp(8)
                })
                box.addView(row)
            }
            wrapper.addView(box)
        }

        return wrapper
    }

    private fun groupHeader(
        title: String,
        subtitle: String,
        isCurrent: Boolean,
        compact: Boolean,
        expanded: Boolean,
        onClick: () -> Unit
    ): View = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        setOnClickListener { onClick() }

        addView(LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.VERTICAL
            addView(LinearLayout(this@UpdateActivity).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                addView(TextView(this@UpdateActivity).apply {
                    text = title
                    textSize = if (compact) 14f else 16f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(textPrimary)
                })
                if (isCurrent) addView(badge("当前", accent), margin(left = 8))
            })
            addView(TextView(this@UpdateActivity).apply {
                text = subtitle
                textSize = 12f
                setTextColor(textSecondary)
                setLineSpacing(dp(2).toFloat(), 1f)
                maxLines = 2
                setPadding(0, dp(5), 0, 0)
            })
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))

        addView(TextView(this@UpdateActivity).apply {
            text = if (expanded) "︿" else "﹀"
            textSize = if (compact) 12f else 13f
            setTextColor(textSecondary)
        })
    }

    // MARK: - 免责声明入口

    private fun disclaimerEntry(): View = card(16).apply {
        val row = LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        row.addView(TextView(this@UpdateActivity).apply {
            text = "📄"
            textSize = 18f
        })
        row.addView(LinearLayout(this@UpdateActivity).apply {
            orientation = LinearLayout.VERTICAL
            addView(TextView(this@UpdateActivity).apply {
                text = "免责声明"
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(textPrimary)
            })
            addView(TextView(this@UpdateActivity).apply {
                text = "项目性质、商标关系、平台限制、隐私与责任限制"
                textSize = 11.5f
                setTextColor(textSecondary)
                setPadding(0, dp(3), 0, 0)
            })
        }, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).also {
            it.marginStart = dp(10)
        })
        row.addView(TextView(this@UpdateActivity).apply {
            text = "›"
            textSize = 16f
            setTextColor(textSecondary)
        })
        addView(row)
        setOnClickListener { startActivity(Intent(this@UpdateActivity, DisclaimerActivity::class.java)) }
    }

    // MARK: - 检查

    private fun runCheck(silent: Boolean) {
        checking = true
        lastError = null
        render()
        UpdateChecker.check(this) { result ->
            checking = false
            when (result) {
                is UpdateChecker.Result.Available -> {
                    available = result.release
                    lastError = null
                }
                is UpdateChecker.Result.UpToDate -> {
                    available = null
                    lastError = null
                    if (!silent) toast("已是最新版本")
                }
                is UpdateChecker.Result.Failed -> {
                    available = null
                    lastError = result.message
                    if (!silent) toast(result.message)
                }
            }
            render()
        }
    }

    // MARK: - 小工具

    private fun statusLabel(): String = when {
        checking -> "检查中"
        available != null -> "可更新 ${available?.version}"
        lastError != null -> "检查失败"
        else -> "未检查"
    }

    private fun statusColor(): Int = when {
        checking -> textSecondary
        available != null -> Color.parseColor("#D25F00")
        lastError != null -> Color.parseColor("#F53F3F")
        else -> textSecondary
    }

    private fun badge(text: String, color: Int): TextView = TextView(this).apply {
        this.text = text
        textSize = 10f
        setTextColor(color)
        setPadding(dp(7), dp(2), dp(7), dp(2))
        background = GradientDrawable().apply {
            cornerRadius = dp(6).toFloat()
            setColor(Color.argb(28, Color.red(color), Color.green(color), Color.blue(color)))
        }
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

    private fun margin(top: Int = 0, left: Int = 0): LinearLayout.LayoutParams =
        LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).also {
            it.topMargin = dp(top)
            it.marginStart = dp(left)
        }

    private fun formatSize(bytes: Long): String = when {
        bytes >= 1024 * 1024 -> String.format("%.1f MB", bytes / 1024.0 / 1024.0)
        bytes >= 1024 -> String.format("%.0f KB", bytes / 1024.0)
        else -> "$bytes B"
    }

    private fun toast(message: String) =
        Toast.makeText(this, message, Toast.LENGTH_SHORT).show()

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()
}
