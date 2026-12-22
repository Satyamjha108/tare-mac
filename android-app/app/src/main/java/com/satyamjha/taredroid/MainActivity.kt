package com.satyamjha.taredroid

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.provider.Settings
import android.view.View
import android.widget.TextView
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.button.MaterialButton
import com.google.android.material.chip.Chip
import com.google.android.material.chip.ChipGroup
import java.util.concurrent.Executors

class MainActivity : AppCompatActivity() {

    private val executor = Executors.newSingleThreadExecutor()
    private val allItems = mutableListOf<DroidScanItem>()
    private var selectedCategory: DroidCategory? = null
    private var pendingDeleteIds: Set<String> = emptySet()

    private lateinit var gauge: StorageGaugeView
    private lateinit var diskSummaryText: TextView
    private lateinit var statusText: TextView
    private lateinit var emptyHint: TextView
    private lateinit var chipGroup: ChipGroup
    private lateinit var actionBar: View
    private lateinit var selectedCountText: TextView
    private lateinit var selectedBytesText: TextView
    private lateinit var scanButton: MaterialButton
    private lateinit var adapter: ScanAdapter

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { results ->
        if (results.values.any { it }) {
            runScan()
        } else {
            statusText.text = "Media permission denied. Tap Smart Scan to try again."
        }
    }

    private val trashLauncher = registerForActivityResult(
        ActivityResultContracts.StartIntentSenderForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            val removedBytes = allItems.filter { it.id in pendingDeleteIds }.sumOf { it.sizeBytes }
            allItems.removeAll { it.id in pendingDeleteIds }
            pendingDeleteIds = emptySet()
            refreshUI()
            refreshStorageGauge()
            statusText.text = "Moved ${ByteFormatter.format(removedBytes)} to Trash."
        } else {
            pendingDeleteIds = emptySet()
            statusText.text = "Cleanup cancelled."
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        gauge = findViewById(R.id.storageGauge)
        diskSummaryText = findViewById(R.id.diskSummaryText)
        statusText = findViewById(R.id.statusText)
        emptyHint = findViewById(R.id.emptyHint)
        chipGroup = findViewById(R.id.categoryChips)
        actionBar = findViewById(R.id.actionBar)
        selectedCountText = findViewById(R.id.selectedCountText)
        selectedBytesText = findViewById(R.id.selectedBytesText)
        scanButton = findViewById(R.id.scanButton)

        val list: RecyclerView = findViewById(R.id.itemsList)
        adapter = ScanAdapter { updateActionBar() }
        list.layoutManager = LinearLayoutManager(this)
        list.adapter = adapter

        scanButton.setOnClickListener { ensurePermissionsAndScan() }
        findViewById<MaterialButton>(R.id.appStorageButton).setOnClickListener {
            // Opens Android's official Storage settings so users can clear app caches safely without root.
            startActivity(Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS))
        }
        findViewById<MaterialButton>(R.id.cleanButton).setOnClickListener { moveSelectedToTrash() }

        refreshStorageGauge()
        statusText.text = "Tap Smart Scan to inspect storage on-device"
    }

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
    }

    private fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO)
        } else {
            arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
    }

    private fun ensurePermissionsAndScan() {
        val perms = requiredPermissions()
        val granted = perms.all {
            ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
        }
        if (granted) {
            runScan()
        } else {
            permissionLauncher.launch(perms)
        }
    }

    private fun runScan() {
        scanButton.isEnabled = false
        statusText.text = "Scanning media & exact SHA-256 duplicates..."
        executor.execute {
            val found = DeviceScanner.scan(applicationContext)
            runOnUiThread {
                allItems.clear()
                allItems.addAll(found)
                scanButton.isEnabled = true
                refreshStorageGauge()
                rebuildChips()
                refreshUI()
                val total = allItems.sumOf { it.sizeBytes }
                statusText.text = if (found.isEmpty()) {
                    "No heavy files or exact duplicates found."
                } else {
                    "Found ${ByteFormatter.format(total)} across ${found.size} item(s)"
                }
            }
        }
    }

    private fun refreshStorageGauge() {
        val snap = DeviceScanner.storageSnapshot()
        gauge.usedFraction = snap.usedFraction
        val reclaimable = allItems.sumOf { it.sizeBytes }
        gauge.centerValue = ByteFormatter.format(reclaimable)
        gauge.centerLabel = "reviewable"
        diskSummaryText.text = "${ByteFormatter.format(snap.availableBytes)} free of ${ByteFormatter.format(snap.totalBytes)}"
    }

    private fun rebuildChips() {
        chipGroup.removeAllViews()
        val allChip = Chip(this).apply {
            text = "All (${allItems.size})"
            isCheckable = true
            isChecked = selectedCategory == null
            setOnClickListener {
                selectedCategory = null
                refreshUI()
            }
        }
        chipGroup.addView(allChip)

        for (cat in DroidCategory.values()) {
            val count = allItems.count { it.category == cat }
            if (count == 0) continue
            val chip = Chip(this).apply {
                text = "${cat.label} ($count)"
                isCheckable = true
                isChecked = selectedCategory == cat
                setOnClickListener {
                    selectedCategory = if (selectedCategory == cat) null else cat
                    refreshUI()
                }
            }
            chipGroup.addView(chip)
        }
    }

    private fun refreshUI() {
        val filtered = if (selectedCategory == null) allItems else allItems.filter { it.category == selectedCategory }
        adapter.submit(filtered)
        emptyHint.visibility = if (filtered.isEmpty()) View.VISIBLE else View.GONE
        updateActionBar()
    }

    private fun updateActionBar() {
        val selected = allItems.filter { it.isSelected }
        if (selected.isEmpty()) {
            actionBar.visibility = View.GONE
        } else {
            actionBar.visibility = View.VISIBLE
            selectedCountText.text = "${selected.size} selected"
            selectedBytesText.text = ByteFormatter.format(selected.sumOf { it.sizeBytes })
        }
    }

    private fun moveSelectedToTrash() {
        val selected = allItems.filter { it.isSelected }
        if (selected.isEmpty()) return
        val uris = selected.map { it.uri }
        pendingDeleteIds = selected.map { it.id }.toSet()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val pi = MediaStore.createTrashRequest(contentResolver, uris, true)
            trashLauncher.launch(IntentSenderRequest.Builder(pi.intentSender).build())
        } else {
            // Android 8–10 fallback: remove via ContentResolver.
            var freed = 0L
            for (item in selected) {
                if (contentResolver.delete(item.uri, null, null) > 0) {
                    freed += item.sizeBytes
                    allItems.removeAll { it.id == item.id }
                }
            }
            pendingDeleteIds = emptySet()
            refreshUI()
            refreshStorageGauge()
            statusText.text = "Deleted ${ByteFormatter.format(freed)}."
        }
    }
}
