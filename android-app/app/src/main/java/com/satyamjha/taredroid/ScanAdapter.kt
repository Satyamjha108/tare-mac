package com.satyamjha.taredroid

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.CheckBox
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.card.MaterialCardView

class ScanAdapter(
    private val onToggle: (DroidScanItem) -> Unit
) : RecyclerView.Adapter<ScanAdapter.Holder>() {

    private var data: List<DroidScanItem> = emptyList()

    fun submit(items: List<DroidScanItem>) {
        data = items
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val view = LayoutInflater.from(parent.context).inflate(R.layout.item_scan, parent, false)
        return Holder(view)
    }

    override fun getItemCount(): Int = data.size

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val item = data[position]
        holder.title.text = item.title
        holder.subtitle.text = item.subtitle
        holder.size.text = ByteFormatter.format(item.sizeBytes)
        holder.checkbox.setOnCheckedChangeListener(null)
        holder.checkbox.isChecked = item.isSelected

        val strokeColor = if (item.isSelected) {
            ContextCompat.getColor(holder.card.context, R.color.accent_lime)
        } else {
            ContextCompat.getColor(holder.card.context, R.color.stroke_subtle)
        }
        holder.card.strokeColor = strokeColor

        val toggleAction = {
            item.isSelected = !item.isSelected
            notifyItemChanged(holder.bindingAdapterPosition)
            onToggle(item)
        }
        holder.card.setOnClickListener { toggleAction() }
        holder.checkbox.setOnClickListener {
            item.isSelected = holder.checkbox.isChecked
            holder.card.strokeColor = if (item.isSelected) {
                ContextCompat.getColor(holder.card.context, R.color.accent_lime)
            } else {
                ContextCompat.getColor(holder.card.context, R.color.stroke_subtle)
            }
            onToggle(item)
        }
    }

    class Holder(view: View) : RecyclerView.ViewHolder(view) {
        val card: MaterialCardView = view.findViewById(R.id.itemCard)
        val checkbox: CheckBox = view.findViewById(R.id.itemCheckbox)
        val title: TextView = view.findViewById(R.id.itemTitle)
        val subtitle: TextView = view.findViewById(R.id.itemSubtitle)
        val size: TextView = view.findViewById(R.id.itemSize)
    }
}
