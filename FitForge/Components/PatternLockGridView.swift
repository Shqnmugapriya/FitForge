import SwiftUI

/// Pure geometry and intermediate-node helper for the 3×3 Pattern Lock grid.
enum PatternGridHelper {
    /// Returns an intermediate node index when moving in a straight line across a center dot (e.g., 0 -> 2 yields 1, 0 -> 8 yields 4).
    static func intermediateNode(from start: Int, to end: Int) -> Int? {
        guard (0..<9).contains(start), (0..<9).contains(end), start != end else {
            return nil
        }
        let startRow = start / 3
        let startCol = start % 3
        let endRow = end / 3
        let endCol = end % 3

        let rowDiff = abs(startRow - endRow)
        let colDiff = abs(startCol - endCol)

        let crossesRow = (rowDiff == 2 && colDiff == 0)
        let crossesCol = (colDiff == 2 && rowDiff == 0)
        let crossesDiagonal = (rowDiff == 2 && colDiff == 2)

        guard crossesRow || crossesCol || crossesDiagonal else {
            return nil
        }

        let midRow = (startRow + endRow) / 2
        let midCol = (startCol + endCol) / 2
        return midRow * 3 + midCol
    }

    static func nodeCenter(for index: Int, in size: CGSize) -> CGPoint {
        let row = CGFloat(index / 3)
        let col = CGFloat(index % 3)
        let padding: CGFloat = 34
        let usableWidth = max(1, size.width - padding * 2)
        let usableHeight = max(1, size.height - padding * 2)
        let stepX = usableWidth / 2
        let stepY = usableHeight / 2
        return CGPoint(
            x: padding + col * stepX,
            y: padding + row * stepY
        )
    }
}

/// Interactive 3×3 Android-style Pattern Lock grid with adaptive Denim Latte styling and accessible tap mode.
struct PatternLockGridView: View {
    @Binding var selectedNodes: [Int]
    var isError: Bool = false
    var isDisabled: Bool = false
    var onNodeAdded: (() -> Void)? = nil
    var onPatternCompleted: ([Int]) -> Void

    @State private var currentDragLocation: CGPoint?
    @State private var isAccessibleTapMode: Bool = false

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    private let gridSize: CGFloat = 264
    private let hitRadius: CGFloat = 32

    private var activeLineColor: Color {
        if isError { return Theme.errorStatus }
        return Theme.adaptiveColor(light: "456B8A", dark: "C6A58D")
    }

    private var activeNodeCenterColor: Color {
        if isError { return Theme.errorStatus }
        return Theme.adaptiveColor(light: "6386A5", dark: "C6A58D")
    }

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.cornerRadiusLarge, style: .continuous)
                    .fill(Theme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerRadiusLarge, style: .continuous)
                            .strokeBorder(
                                isError ? Theme.errorStatus.opacity(0.6) : Theme.borderColor,
                                lineWidth: 1
                            )
                    )

                Canvas { context, size in
                    drawPatternPath(in: &context, size: size)
                }
                .allowsHitTesting(false)

                if isAccessibleTapMode || voiceOverEnabled {
                    accessibleTapGrid
                } else {
                    dragNodesOverlay
                }
            }
            .frame(width: gridSize, height: gridSize)
            .contentShape(Rectangle())
            .gesture(
                (isAccessibleTapMode || voiceOverEnabled || isDisabled)
                    ? nil
                    : dragGesture
            )
            .disabled(isDisabled)
            .opacity(isDisabled ? 0.5 : 1.0)

            HStack(spacing: 12) {
                Button {
                    isAccessibleTapMode.toggle()
                    selectedNodes = []
                    currentDragLocation = nil
                } label: {
                    Label(
                        isAccessibleTapMode ? "Switch to Swipe Mode" : "Tap Mode (Accessible)",
                        systemImage: isAccessibleTapMode ? "hand.draw.fill" : "hand.tap.fill"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isAccessibleTapMode ? "Switch to swipe pattern mode" : "Switch to accessible tap pattern mode")

                if (isAccessibleTapMode || voiceOverEnabled) && !selectedNodes.isEmpty {
                    Button("Clear") {
                        selectedNodes = []
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)

                    Button("Submit") {
                        let result = selectedNodes
                        onPatternCompleted(result)
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.interactiveText)
                }
            }
        }
    }

    private var dragNodesOverlay: some View {
        GeometryReader { proxy in
            ForEach(0..<9, id: \.self) { index in
                let center = PatternGridHelper.nodeCenter(for: index, in: proxy.size)
                nodeView(index: index)
                    .position(center)
            }
        }
    }

    private var accessibleTapGrid: some View {
        GeometryReader { proxy in
            ForEach(0..<9, id: \.self) { index in
                let center = PatternGridHelper.nodeCenter(for: index, in: proxy.size)
                Button {
                    appendNodeIfNeeded(index)
                } label: {
                    nodeView(index: index)
                }
                .buttonStyle(.plain)
                .position(center)
                .accessibilityLabel("Pattern dot \(index + 1)")
                .accessibilityValue(selectedNodes.contains(index) ? "Selected" : "Not selected")
            }
        }
    }

    private func nodeView(index: Int) -> some View {
        let isSelected = selectedNodes.contains(index)
        let orderNumber = selectedNodes.firstIndex(of: index).map { $0 + 1 }

        return ZStack {
            Circle()
                .fill(isSelected ? activeLineColor.opacity(0.18) : Theme.elevatedBackground)
                .frame(width: 44, height: 44)
                .overlay(
                    Circle()
                        .strokeBorder(
                            isSelected ? activeLineColor : Theme.borderColor,
                            lineWidth: isSelected ? 2.0 : 1.2
                        )
                )

            Circle()
                .fill(isSelected ? activeNodeCenterColor : Theme.secondaryText.opacity(0.65))
                .frame(width: isSelected ? 16 : 10, height: isSelected ? 16 : 10)

            if let orderNumber, isAccessibleTapMode || voiceOverEnabled {
                Text("\(orderNumber)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.white)
                    .padding(4)
                    .background(Circle().fill(Theme.deepDenim))
                    .offset(x: 16, y: -16)
            }
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                let boxSize = CGSize(width: gridSize, height: gridSize)
                currentDragLocation = value.location
                if let hitIndex = hitNodeIndex(at: value.location, in: boxSize) {
                    appendNodeIfNeeded(hitIndex)
                }
            }
            .onEnded { _ in
                currentDragLocation = nil
                if !selectedNodes.isEmpty {
                    let completed = selectedNodes
                    onPatternCompleted(completed)
                }
            }
    }

    private func hitNodeIndex(at point: CGPoint, in size: CGSize) -> Int? {
        for index in 0..<9 {
            let center = PatternGridHelper.nodeCenter(for: index, in: size)
            let dx = point.x - center.x
            let dy = point.y - center.y
            if hypot(dx, dy) <= hitRadius {
                return index
            }
        }
        return nil
    }

    private func appendNodeIfNeeded(_ node: Int) {
        guard !selectedNodes.contains(node) else { return }
        if let last = selectedNodes.last,
           let mid = PatternGridHelper.intermediateNode(from: last, to: node),
           !selectedNodes.contains(mid) {
            selectedNodes.append(mid)
            onNodeAdded?()
        }
        selectedNodes.append(node)
        onNodeAdded?()
    }

    private func drawPatternPath(in context: inout GraphicsContext, size: CGSize) {
        guard !selectedNodes.isEmpty else { return }

        var path = Path()
        let firstPoint = PatternGridHelper.nodeCenter(for: selectedNodes[0], in: size)
        path.move(to: firstPoint)

        for node in selectedNodes.dropFirst() {
            path.addLine(to: PatternGridHelper.nodeCenter(for: node, in: size))
        }

        if let currentDragLocation {
            path.addLine(to: currentDragLocation)
        }

        context.stroke(
            path,
            with: .color(activeLineColor.opacity(0.85)),
            style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
        )
    }
}
