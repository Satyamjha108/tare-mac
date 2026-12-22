import SwiftUI
import TareCore

struct AIAuditorView: View {
    @EnvironmentObject private var appState: AppState

    private var audit: OllamaAuditReport { appState.ollamaAudit }
    private var lmItems: [ScanItem] {
        appState.items.filter { $0.category == .aiModels && !$0.id.hasPrefix("ollama:") }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI Auditor")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Diffs visible Ollama models against hidden runner manifests & orphan blobs with zero-overlap proof.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(TareTheme.slate)
                    }
                    Spacer()
                    Button {
                        appState.ollamaAudit = OllamaAuditor.audit()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                            Text("Re-audit")
                        }
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surfaceElevated))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(TareTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Ollama storage bar card
                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Ollama Blob Graph", systemImage: "point.3.connected.trianglepath.dotted")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text(TareFormat.bytes(audit.totalDiskBytes))
                                .font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                        }

                        if audit.totalDiskBytes > 0 {
                            GeometryReader { geo in
                                HStack(spacing: 2) {
                                    let total = max(1, Double(audit.totalDiskBytes))
                                    if audit.activeModelBytes > 0 {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(TareTheme.emerald)
                                            .frame(width: geo.size.width * (Double(audit.activeModelBytes) / total))
                                    }
                                    if audit.hiddenDuplicateBytes > 0 {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(TareTheme.amber)
                                            .frame(width: max(6, geo.size.width * (Double(audit.hiddenDuplicateBytes) / total)))
                                    }
                                    if audit.orphanBlobBytes > 0 {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(TareTheme.coral)
                                            .frame(width: max(6, geo.size.width * (Double(audit.orphanBlobBytes) / total)))
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                            .frame(height: 14)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                            HStack(spacing: 20) {
                                Label("Active Models: \(TareFormat.bytes(audit.activeModelBytes))", systemImage: "circle.fill")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(TareTheme.emerald)
                                Label("Hidden Duplicates: \(TareFormat.bytes(audit.hiddenDuplicateBytes))", systemImage: "circle.fill")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(TareTheme.amber)
                                Label("Orphan Blobs: \(TareFormat.bytes(audit.orphanBlobBytes))", systemImage: "circle.fill")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(TareTheme.coral)
                            }
                        } else {
                            Text("No Ollama models directory found at ~/.ollama/models.")
                                .font(.system(size: 12.5))
                                .foregroundStyle(TareTheme.slate)
                        }
                    }
                }

                // Manifest list
                if !audit.manifests.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Manifests (\(audit.manifests.count))")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            ForEach(audit.manifests) { m in
                                HStack(spacing: 12) {
                                    Image(systemName: m.isHiddenInternal ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                                        .foregroundStyle(m.isHiddenInternal ? TareTheme.amber : TareTheme.emerald)
                                        .font(.system(size: 15))
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(m.displayName)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(.white)
                                            BadgePill(
                                                text: m.isHiddenInternal ? "HIDDEN COPY" : "ACTIVE MODEL",
                                                color: m.isHiddenInternal ? TareTheme.amber : TareTheme.emerald
                                            )
                                            if let format = m.format {
                                                BadgePill(text: format.uppercased(), color: TareTheme.cyan)
                                            }
                                        }
                                        Text("\(m.uniqueBlobCount) unique blobs · \(m.sharedBlobCount) shared · modified \(TareFormat.shortRelativeDate(m.lastModified))")
                                            .font(.system(size: 11))
                                            .foregroundStyle(TareTheme.slate)
                                    }
                                    Spacer()
                                    Text(TareFormat.bytes(m.totalBytes))
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white)
                                }
                                .padding(.vertical, 6)
                                Divider().overlay(TareTheme.border)
                            }
                        }
                    }
                }

                // Orphan blobs
                if !audit.orphanBlobs.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Unreferenced Orphan Blobs (\(audit.orphanBlobs.count) · \(TareFormat.bytes(audit.orphanBlobBytes)))")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            ForEach(audit.orphanBlobs.prefix(12)) { blob in
                                HStack {
                                    Text(blob.name)
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundStyle(TareTheme.slate)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(TareFormat.bytes(blob.sizeBytes))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(TareTheme.coral)
                                }
                            }
                        }
                    }
                }

                // LM Studio & Hugging Face
                if !lmItems.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Other Local AI Runtimes")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            ForEach(lmItems) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.white)
                                        Text(item.subtitle)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(TareTheme.slate)
                                    }
                                    Spacer()
                                    Text(TareFormat.bytes(item.sizeBytes))
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
    }
}
