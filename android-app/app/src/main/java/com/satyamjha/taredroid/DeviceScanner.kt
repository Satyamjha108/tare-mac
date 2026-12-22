package com.satyamjha.taredroid

import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore
import java.security.MessageDigest

object DeviceScanner {
    fun storageSnapshot(): DeviceStorageSnapshot {
        val stat = StatFs(Environment.getDataDirectory().path)
        return DeviceStorageSnapshot(
            totalBytes = stat.totalBytes,
            availableBytes = stat.availableBytes
        )
    }

    fun scan(
        context: Context,
        largeVideoThresholdBytes: Long = 25L * 1024L * 1024L
    ): List<DroidScanItem> {
        val results = mutableListOf<DroidScanItem>()
        val seen = mutableSetOf<String>()

        scanVideos(context, largeVideoThresholdBytes, seen, results)
        scanImagesAndDuplicates(context, seen, results)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            scanDownloads(context, seen, results)
        }

        return results.sortedByDescending { it.sizeBytes }
    }

    private fun scanVideos(
        context: Context,
        threshold: Long,
        seen: MutableSet<String>,
        out: MutableList<DroidScanItem>
    ) {
        val projection = arrayOf(
            MediaStore.Video.Media._ID,
            MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.SIZE,
            MediaStore.Video.Media.DURATION
        )
        context.contentResolver.query(
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
            projection,
            "${MediaStore.Video.Media.SIZE} >= ?",
            arrayOf(threshold.toString()),
            "${MediaStore.Video.Media.SIZE} DESC"
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
            val durCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri = ContentUris.withAppendedId(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, id)
                val key = uri.toString()
                if (!seen.add(key)) continue
                val name = cursor.getString(nameCol) ?: "Video"
                val size = cursor.getLong(sizeCol)
                val seconds = (cursor.getLong(durCol) / 1000L).coerceAtLeast(0L)
                out.add(
                    DroidScanItem(
                        id = key,
                        uri = uri,
                        title = name,
                        subtitle = "Large video · ${seconds}s",
                        sizeBytes = size,
                        category = DroidCategory.LARGE_VIDEOS
                    )
                )
            }
        }
    }

    private fun scanImagesAndDuplicates(
        context: Context,
        seen: MutableSet<String>,
        out: MutableList<DroidScanItem>
    ) {
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.DATE_MODIFIED,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) MediaStore.Images.Media.RELATIVE_PATH
            else MediaStore.Images.Media.DISPLAY_NAME
        )

        val sizeBuckets = mutableMapOf<Long, MutableList<Triple<Uri, String, Long>>>()

        context.contentResolver.query(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            "${MediaStore.Images.Media.DATE_MODIFIED} DESC"
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DISPLAY_NAME)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.SIZE)
            val modCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_MODIFIED)
            val pathCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                cursor.getColumnIndexOrThrow(MediaStore.Images.Media.RELATIVE_PATH)
            } else -1

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
                val name = cursor.getString(nameCol) ?: "Image"
                val size = cursor.getLong(sizeCol)
                val mod = cursor.getLong(modCol)
                val relPath = if (pathCol >= 0) cursor.getString(pathCol) ?: "" else ""

                if (relPath.contains("Screenshot", ignoreCase = true) || name.startsWith("Screenshot", ignoreCase = true)) {
                    if (seen.add(uri.toString())) {
                        out.add(
                            DroidScanItem(
                                id = uri.toString(),
                                uri = uri,
                                title = name,
                                subtitle = "Screenshot",
                                sizeBytes = size,
                                category = DroidCategory.SCREENSHOTS
                            )
                        )
                    }
                }
                if (size >= 256L * 1024L) {
                    sizeBuckets.getOrPut(size) { mutableListOf() }.add(Triple(uri, name, mod))
                }
            }
        }

        // Exact SHA-256 verification ONLY on same-size candidates (fast & zero false positives!).
        for ((size, group) in sizeBuckets) {
            if (group.size < 2 || group.size > 40) continue
            val byHash = mutableMapOf<String, MutableList<Triple<Uri, String, Long>>>()
            for (entry in group) {
                val digest = sha256(context, entry.first) ?: continue
                byHash.getOrPut(digest) { mutableListOf() }.add(entry)
            }
            for ((_, dupes) in byHash) {
                if (dupes.size < 2) continue
                // Keep newest copy, flag older exact duplicates
                val sorted = dupes.sortedByDescending { it.third }
                for (dup in sorted.drop(1)) {
                    val key = dup.first.toString()
                    if (seen.add(key)) {
                        out.add(
                            DroidScanItem(
                                id = key,
                                uri = dup.first,
                                title = dup.second,
                                subtitle = "Exact SHA-256 duplicate",
                                sizeBytes = size,
                                category = DroidCategory.DUPLICATES
                            )
                        )
                    }
                }
            }
        }
    }

    private fun scanDownloads(
        context: Context,
        seen: MutableSet<String>,
        out: MutableList<DroidScanItem>
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val projection = arrayOf(
            MediaStore.Downloads._ID,
            MediaStore.Downloads.DISPLAY_NAME,
            MediaStore.Downloads.SIZE
        )
        context.contentResolver.query(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            projection,
            "${MediaStore.Downloads.SIZE} >= ?",
            arrayOf((5L * 1024L * 1024L).toString()),
            "${MediaStore.Downloads.SIZE} DESC"
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Downloads._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Downloads.DISPLAY_NAME)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Downloads.SIZE)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri = ContentUris.withAppendedId(MediaStore.Downloads.EXTERNAL_CONTENT_URI, id)
                val key = uri.toString()
                if (!seen.add(key)) continue
                val name = cursor.getString(nameCol) ?: "Download"
                val size = cursor.getLong(sizeCol)
                val isApk = name.endsWith(".apk", ignoreCase = true)
                out.add(
                    DroidScanItem(
                        id = key,
                        uri = uri,
                        title = name,
                        subtitle = if (isApk) "APK installer package" else "Large download",
                        sizeBytes = size,
                        category = if (isApk) DroidCategory.APK_INSTALLERS else DroidCategory.DOWNLOADS
                    )
                )
            }
        }
    }

    private fun sha256(context: Context, uri: Uri): String? {
        return try {
            val md = MessageDigest.getInstance("SHA-256")
            context.contentResolver.openInputStream(uri)?.use { stream ->
                val buf = ByteArray(16 * 1024)
                var read: Int
                while (stream.read(buf).also { read = it } != -1) {
                    md.update(buf, 0, read)
                }
            } ?: return null
            md.digest().joinToString("") { "%02x".format(it) }
        } catch (_: Exception) {
            null
        }
    }
}
