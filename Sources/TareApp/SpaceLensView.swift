import SwiftUI
import TareCore

struct SpaceLensView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var hoverState = SpaceLensHoverState()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header + breadcrumb controls
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Space Lens")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(TareFormat.abbreviatedPath(appState.spaceLensRootPath))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(TareTheme.cyan)
                }
                Spacer()
                if appState.spaceLensRootPath != FileManager.default.homeDirectoryForCurrentUser.path {
                    Button {
                        let parent = URL(fileURLWithPath: appState.spaceLensRootPath).deletingLastPathComponent().path
                        appState.buildSpaceLens(at: parent)
                    } label: {
                        Label("Up", systemImage: "arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surfaceElevated))
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    appState.buildSpaceLens(at: FileManager.default.homeDirectoryForCurrentUser.path)
                } label: {
                    Label("Home", systemImage: "house")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surfaceElevated))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            if appState.isBuildingLens {
                VStack(spacing: 12) {
                    Spacer()
                    ProgressView()
                        .tint(TareTheme.emerald)
                    Text("Mapping real APFS allocated sizes...")
                        .font(.system(size: 13))
                        .foregroundStyle(TareTheme.slate)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else if let root = appState.spaceLensNode {
                HStack(alignment: .top, spacing: 20) {
                    // DaisyDisk-inspired Sunburst chart
                    GlassCard {
                        VStack {
                            ZStack {
                                SunburstCanvas(
                                    root: root,
                                    hoveredID: hoverState.hoveredNode?.id,
                                    onHover: { hoverState.hoveredNode = $0 },
                                    onSelect: { node in
                                        if node.isDirectory && !node.path.contains("#other") {
                                            appState.buildSpaceLens(at: node.path)
                                        }
                                    }
                                )
                                .frame(width: 340, height: 340)

                                VStack(spacing: 4) {
                                    let active = hoverState.hoveredNode ?? root
                                    Text(TareFormat.bytes(active.sizeBytes))
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(active.name)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(TareTheme.slate)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: 110)
                                }
                                .allowsHitTesting(false)
                            }
                            Text("Click any ring slice to drill in · Hover to inspect")
                                .font(.system(size: 11))
                                .foregroundStyle(TareTheme.slate)
                                .padding(.top, 6)
                        }
                    }

                    // OmniDiskSweeper-inspired descending list
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Largest Items")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(TareFormat.bytes(root.sizeBytes))
                                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(TareTheme.cyan)
                            }

                            ScrollView {
                                VStack(spacing: 6) {
                                    ForEach(Array(root.children.enumerated()), id: \.element.id) { index, child in
                                        let color = TareTheme.lensPalette[index % TareTheme.lensPalette.count]
                                        let frac = root.sizeBytes > 0 ? Double(child.sizeBytes) / Double(root.sizeBytes) : 0
                                        HStack(spacing: 10) {
                                            Circle().fill(color).frame(width: 9, height: 9)
                                            Button {
                                                if child.isDirectory && !child.path.contains("#other") {
                                                    appState.buildSpaceLens(at: child.path)
                                                }
                                            } label: {
                                                HStack {
                                                    Text(child.name)
                                                        .font(.system(size: 12.5, weight: .medium))
                                                        .foregroundStyle(.white)
                                                        .lineLimit(1)
                                                    if child.isDirectory && !child.path.contains("#other") {
                                                        Image(systemName: "chevron.right")
                                                            .font(.system(size: 9))
                                                            .foregroundStyle(TareTheme.slate)
                                                    }
                                                }
                                            }
                                            .buttonStyle(.plain)

                                            Spacer()

                                            Text("\(Int((frac * 100).rounded()))%")
                                                .font(.system(size: 11, design: .monospaced))
                                                .foregroundStyle(TareTheme.slate)
                                                .frame(width: 34, alignment: .trailing)
                                            Text(TareFormat.bytes(child.sizeBytes))
                                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(.white)
                                                .frame(width: 78, alignment: .trailing)

                                            if !child.path.contains("#other") {
                                                Button {
                                                    appState.revealInFinder(child.path)
                                                } label: {
                                                    Image(systemName: "folder")
                                                        .font(.system(size: 11))
                                                        .foregroundStyle(TareTheme.slate)
                                                }
                                                .buttonStyle(.plain)
                                                .help("Reveal in Finder")
                                            }
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(hoverState.hoveredNode?.id == child.id ? Color.white.opacity(0.08) : Color.white.opacity(0.02))
                                        )
                                        .onHover { isOver in
                                            hoverState.hoveredNode = isOver ? child : (hoverState.hoveredNode?.id == child.id ? nil : hoverState.hoveredNode)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: 400)
                }
                .padding(.horizontal, 24)
            } else {
                Spacer()
            }
            Spacer(minLength: 10)
        }
    }
}

final class SpaceLensHoverState: ObservableObject {
    @Published var hoveredNode: SpaceLensNode?
}

private struct SunburstSlice: Identifiable {
    let id: String
    let node: SpaceLensNode
    let startAngle: Double
    let endAngle: Double
    let innerRadiusRatio: CGFloat
    let outerRadiusRatio: CGFloat
    let color: Color
}

private struct SunburstCanvas: View {
    let root: SpaceLensNode
    let hoveredID: String?
    let onHover: (SpaceLensNode?) -> Void
    let onSelect: (SpaceLensNode) -> Void

    private var slices: [SunburstSlice] {
        guard root.sizeBytes > 0 else { return [] }
        var result: [SunburstSlice] = []
        var angle = -Double.pi / 2

        for (idx, child) in root.children.enumerated() {
            let sweep = (Double(child.sizeBytes) / Double(root.sizeBytes)) * (2 * Double.pi)
            guard sweep > 0.015 else { continue }
            let color = TareTheme.lensPalette[idx % TareTheme.lensPalette.count]
            let end = angle + sweep
            result.append(SunburstSlice(
                id: child.id,
                node: child,
                startAngle: angle,
                endAngle: end,
                innerRadiusRatio: 0.42,
                outerRadiusRatio: 0.72,
                color: color
            ))

            if !child.children.isEmpty && child.sizeBytes > 0 {
                var subAngle = angle
                for (subIdx, sub) in child.children.enumerated() {
                    let subSweep = (Double(sub.sizeBytes) / Double(child.sizeBytes)) * sweep
                    guard subSweep > 0.02 else { continue }
                    let subEnd = subAngle + subSweep
                    result.append(SunburstSlice(
                        id: sub.id,
                        node: sub,
                        startAngle: subAngle,
                        endAngle: subEnd,
                        innerRadiusRatio: 0.74,
                        outerRadiusRatio: 0.96,
                        color: color.opacity(subIdx.isMultiple(of: 2) ? 0.72 : 0.48)
                    ))
                    subAngle = subEnd
                }
            }
            angle = end
        }
        return result
    }

    var body: some View {
        let computed = slices
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let maxRadius = size / 2

            Canvas { ctx, _ in
                for slice in computed {
                    let innerR = maxRadius * slice.innerRadiusRatio
                    let outerR = maxRadius * slice.outerRadiusRatio
                    var path = Path()
                    path.addArc(center: center, radius: outerR, startAngle: .radians(slice.startAngle), endAngle: .radians(slice.endAngle), clockwise: false)
                    path.addArc(center: center, radius: innerR, startAngle: .radians(slice.endAngle), endAngle: .radians(slice.startAngle), clockwise: true)
                    path.closeSubpath()

                    let isHovered = hoveredID == slice.id
                    ctx.fill(path, with: .color(isHovered ? slice.color : slice.color.opacity(0.86)))
                    ctx.stroke(path, with: .color(TareTheme.background), lineWidth: 1.5)
                }
            }
            .onContinuousHover { phase in
                switch phase {
                case .active(let loc):
                    onHover(hitTest(point: loc, center: center, maxRadius: maxRadius, slices: computed)?.node)
                case .ended:
                    onHover(nil)
                }
            }
            .onTapGesture { loc in
                if let hit = hitTest(point: loc, center: center, maxRadius: maxRadius, slices: computed) {
                    onSelect(hit.node)
                }
            }
        }
    }

    private func hitTest(point: CGPoint, center: CGPoint, maxRadius: CGFloat, slices: [SunburstSlice]) -> SunburstSlice? {
        let dx = point.x - center.x
        let dy = point.y - center.y
        let radius = hypot(dx, dy)
        let ratio = radius / maxRadius
        var angle = atan2(dy, dx)
        if angle < -Double.pi / 2 {
            angle += 2 * Double.pi
        }
        return slices.first { slice in
            ratio >= slice.innerRadiusRatio &&
            ratio <= slice.outerRadiusRatio &&
            angle >= slice.startAngle &&
            angle <= slice.endAngle
        }
    }
}
