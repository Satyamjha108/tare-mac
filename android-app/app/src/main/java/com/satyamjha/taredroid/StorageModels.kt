package com.satyamjha.taredroid

import android.net.Uri
import java.text.DecimalFormat

enum class DroidCategory(val label: String) {
    LARGE_VIDEOS("Large Videos"),
    SCREENSHOTS("Screenshots"),
    DUPLICATES("Duplicates"),
    DOWNLOADS("Downloads"),
    APK_INSTALLERS("APK Files")
}

data class DroidScanItem(
    val id: String,
    val uri: Uri,
    val title: String,
    val subtitle: String,
    val sizeBytes: Long,
    val category: DroidCategory,
    var isSelected: Boolean = false
)

data class DeviceStorageSnapshot(
    val totalBytes: Long,
    val availableBytes: Long
) {
    val usedBytes: Long get() = (totalBytes - availableBytes).coerceAtLeast(0L)
    val usedFraction: Float
        get() = if (totalBytes <= 0L) 0f else (usedBytes.toFloat() / totalBytes.toFloat()).coerceIn(0f, 1f)
}

object ByteFormatter {
    private val fmt = DecimalFormat("#,##0.#")

    fun format(bytes: Long): String {
        val safe = bytes.coerceAtLeast(0L)
        val kb = 1024.0
        val mb = kb * 1024.0
        val gb = mb * 1024.0
        return when {
            safe >= gb -> "${fmt.format(safe / gb)} GB"
            safe >= mb -> "${fmt.format(safe / mb)} MB"
            safe >= kb -> "${fmt.format(safe / kb)} KB"
            else -> "$safe B"
        }
    }
}
