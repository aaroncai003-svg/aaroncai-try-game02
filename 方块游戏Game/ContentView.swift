//
//  ContentView.swift
//  方块游戏Game
//
//  根据 GameState 切换：默认界面、历史得分、游戏中（含倒计时/暂停/结束蒙层）
//

import SwiftUI

// MARK: - 主视图

struct ContentView: View {
    @StateObject private var controller = GameController()
    @State private var showingHistory = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundGradient
                    .ignoresSafeArea()

                switch controller.gameState {
                case .home:
                    homeView
                case .countingDown, .playing, .paused, .gameOver:
                    gamePlayView(screenWidth: geo.size.width, safeAreaTop: geo.safeAreaInsets.top)
                }
            }
        }
        .sheet(isPresented: $showingHistory) {
            HistoryScoreView(
                records: controller.loadHistoryRecords(),
                highestScore: controller.highestScore,
                onDismiss: { showingHistory = false }
            )
        }
        .onAppear {
            // 延迟一帧再播 BGM，避免启动时音频会话与首帧渲染冲突导致异常退出
            DispatchQueue.main.async {
                controller.playBGMForHomeIfNeeded()
            }
        }
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [TechTheme.backgroundTop, TechTheme.backgroundBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - 默认界面（首页）

    private var homeView: some View {
        GeometryReader { geo in
            let cellSize = TetrisLayout.cellSize(screenWidth: geo.size.width)
            let reservedH: CGFloat = 28 * 3 + 60 + 140
            let availableH = max(0, geo.size.height - reservedH)
            let previewRows = min(TetrisLayout.gameRows, max(12, Int(availableH / cellSize)))
            let previewHeight = CGFloat(previewRows) * cellSize

            VStack(spacing: 28) {
                Spacer()
                ZStack(alignment: .top) {
                    // 标题组整体居中，与界面居中对齐
                    VStack(spacing: 4) {
                        Text("俄罗斯方块")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(TechTheme.primary)
                            .shadow(color: TechTheme.primary.opacity(0.8), radius: 8)
                        Text("经典版")
                            .font(.system(size: 16))
                            .foregroundStyle(TechTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    // 扬声器按钮固定在右侧
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            controller.toggleBGM()
                        } label: {
                            Image(systemName: controller.isBGMMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(controller.isBGMMuted ? .white.opacity(0.6) : TechTheme.primary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 4)
                }

                StaticBlocksArea(cellSize: cellSize, previewRows: previewRows)
                    .frame(width: CGFloat(TetrisLayout.cols) * cellSize, height: previewHeight)

                VStack(spacing: 16) {
                Button {
                    controller.startNewGame()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 18))
                        Text("开始游戏")
                            .font(.system(size: 18, weight: .semibold))
                    }
                    .foregroundStyle(TechTheme.textOnPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(TechTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: TechTheme.primary.opacity(0.5), radius: 8)
                }
                .buttonStyle(.plain)

                Button {
                    showingHistory = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 18))
                        Text("历史得分")
                            .font(.system(size: 18, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(TechTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - 游戏中界面（含蒙层）

    private func gamePlayView(screenWidth: CGFloat, safeAreaTop: CGFloat = 0) -> some View {
        ZStack {
            VStack(spacing: 0) {
                // 顶部：预留安全区，避免分数栏被刘海遮挡
                gameTopBar
                    .padding(.top, max(12, safeAreaTop))

                // 中间：网格区，占满剩余空间
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let rawCellSize = min(w / CGFloat(TetrisLayout.cols), h / CGFloat(TetrisLayout.gameRows))
                    let cellSize = max(14, rawCellSize)
                    TetrisGridView(engine: controller.engine, refreshId: controller.gridRefreshId, cellSize: cellSize)
                        .frame(width: cellSize * CGFloat(TetrisLayout.cols), height: cellSize * CGFloat(TetrisLayout.gameRows))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 20)

                // 底部：操作控制区
                gameControlButtons
                    .padding(.bottom, 28)
            }
            .background(backgroundGradient.ignoresSafeArea())

            if controller.gameState == .countingDown ||
               controller.gameState == .paused ||
               controller.gameState == .gameOver {
                overlayLayer
            }
        }
    }

    private var gameTopBar: some View {
        HStack {
            Button {
                controller.setPaused(true)
            } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .disabled(controller.gameState != .playing && controller.gameState != .countingDown)

            Spacer()
            Text("分数: \(controller.scoreForDisplay)")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .id(controller.scoreForDisplay)

            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("最高分数")
                    .font(.system(size: 12))
                    .foregroundStyle(TechTheme.primary)
                Text("\(controller.highestScore)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var gameControlButtons: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 40) {
                // 左侧：向左、向下、向右
                HStack(spacing: 12) {
                    ControlButton(icon: "arrow.left") {
                        _ = controller.engine.moveLeft()
                        controller.syncFromEngine()
                    }
                    ControlButton(icon: "arrow.down") {
                        _ = controller.engine.softDrop()
                        controller.syncFromEngine()
                    }
                    ControlButton(icon: "arrow.right") {
                        _ = controller.engine.moveRight()
                        controller.syncFromEngine()
                    }
                }
                .disabled(controller.gameState != .playing)

                // 右侧：旋转/变换方向
                Button {
                    _ = controller.engine.rotate()
                    controller.syncFromEngine()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(TechTheme.textOnSecondary)
                        .frame(width: 64, height: 64)
                        .background(TechTheme.secondary)
                        .clipShape(Circle())
                        .shadow(color: TechTheme.secondary.opacity(0.6), radius: 8)
                }
                .buttonStyle(.plain)
                .disabled(controller.gameState != .playing)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
    }

    /// 半透明蒙层，阻止点击下方按钮；其上再叠倒计时/暂停/结束弹窗
    private var overlayLayer: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { }

                if controller.gameState == .countingDown {
                    // 倒计时置于界面约三分之一高度处
                    VStack(spacing: 0) {
                        Spacer()
                            .frame(height: geo.size.height / 3)
                        CountdownOverlay(value: controller.countdownValue)
                        Spacer()
                    }
                } else if controller.gameState == .paused {
                    // 暂停弹窗上移，更舒适的视觉位置
                    VStack(spacing: 0) {
                        Spacer()
                            .frame(height: geo.size.height * 0.18)
                        PausedOverlay(
                            onResume: { controller.resumeFromPause() },
                            onRestart: { controller.restartFromPauseOrOver() },
                            onExit: { controller.exitToHome() }
                        )
                        Spacer()
                    }
                } else if controller.gameState == .gameOver {
                    // 结束弹窗上移，与暂停弹窗一致
                    VStack(spacing: 0) {
                        Spacer()
                            .frame(height: geo.size.height * 0.18)
                        GameOverOverlay(
                            score: controller.scoreForDisplay,
                            onRestart: { controller.restartFromPauseOrOver() },
                            onExit: { controller.exitToHome() }
                        )
                        Spacer()
                    }
                }
            }
        }
        .allowsHitTesting(true)
    }

}

// MARK: - 科技风配色（科技蓝、科技黄）

private enum TechTheme {
    static let primary = Color(red: 0.0, green: 0.55, blue: 1.0)       // 科技蓝
    static let secondary = Color(red: 1.0, green: 0.78, blue: 0.0)      // 科技黄
    static let textOnPrimary = Color.white
    static let textOnSecondary = Color(red: 0.08, green: 0.08, blue: 0.12)
    static let backgroundTop = Color(red: 0.04, green: 0.08, blue: 0.18)
    static let backgroundBottom = Color(red: 0.02, green: 0.05, blue: 0.12)
    static let cardBackground = Color(red: 0.12, green: 0.2, blue: 0.38)
    static let controlButtonBg = Color(red: 0.1, green: 0.18, blue: 0.32)
    static let overlayCard = Color(red: 0.06, green: 0.1, blue: 0.2)
    static let overlayStroke = Color(red: 0.0, green: 0.5, blue: 1.0)
}

// MARK: - 静态背景方块区（首页）- 统一 cellSize，复古演示图案

private struct StaticBlocksArea: View {
    let cellSize: CGFloat
    let previewRows: Int

    /// 根据行数生成底部堆叠的复古演示图案（10×previewRows 中仅填充底部若干行）
    private func demoBlockList() -> [(row: Int, col: Int, colorIndex: Int)] {
        let cols = TetrisLayout.cols
        let bottom = previewRows - 1
        var list: [(Int, Int, Int)] = []
        // 固定种子图案：O/L/T/J/S 等形状堆在底部，颜色 0~6
        let patterns: [(row: Int, col: Int, colorIndex: Int)] = [
            (bottom-1, 0, 3), (bottom-1, 1, 3), (bottom, 0, 3), (bottom, 1, 3),
            (bottom-2, 3, 4), (bottom-1, 3, 4), (bottom, 3, 4), (bottom, 4, 4),
            (bottom-1, 5, 5), (bottom-1, 6, 5), (bottom-1, 7, 5), (bottom, 6, 5),
            (bottom-2, 8, 2), (bottom-1, 8, 2), (bottom, 8, 2), (bottom, 9, 2),
            (bottom-1, 2, 1), (bottom, 2, 1),
        ]
        for p in patterns where p.row >= 0 && p.row < previewRows && p.col >= 0 && p.col < cols {
            list.append(p)
        }
        return list
    }

    var body: some View {
        let cols = TetrisLayout.cols
        let blockW = TetrisLayout.innerBlockSize(cellSize: cellSize)
        let pad = (cellSize - blockW) / 2
        let blockList = demoBlockList()

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12)
                .stroke(TechTheme.primary.opacity(0.5), lineWidth: 2)
                .frame(
                    width: CGFloat(cols) * cellSize,
                    height: CGFloat(previewRows) * cellSize
                )
            ForEach(Array(blockList.enumerated()), id: \.offset) { _, item in
                TetrisCellView(colorIndex: item.colorIndex, glow: true)
                    .frame(width: blockW, height: blockW)
                    .position(
                        x: pad + cellSize * (CGFloat(item.col) + 0.5),
                        y: pad + cellSize * (CGFloat(item.row) + 0.5)
                    )
            }
        }
        .frame(
            width: CGFloat(cols) * cellSize,
            height: CGFloat(previewRows) * cellSize
        )
    }
}

// MARK: - 游戏网格渲染（10×20，cellSize 由父级根据可用空间计算）

private struct TetrisGridView: View {
    let engine: TetrisEngine
    let refreshId: UUID
    /// 单格边长，由 GameView 的 GeometryReader 根据中间区域可用空间计算，确保不挤压底部操作区
    let cellSize: CGFloat

    var body: some View {
        let cols = TetrisLayout.cols
        let rows = TetrisLayout.gameRows
        let cellW = cellSize
        let blockW = TetrisLayout.innerBlockSize(cellSize: cellW)
        let pad = (cellW - blockW) / 2

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12)
                .stroke(TechTheme.primary.opacity(0.5), lineWidth: 2)
                .frame(width: cellW * CGFloat(cols), height: cellW * CGFloat(rows))
            ForEach(0..<rows, id: \.self) { row in
                ForEach(0..<cols, id: \.self) { col in
                    if let idx = engine.colorIndex(atRow: row, col: col),
                       idx >= 0, idx < ClassicTheme.shared.blockColors.count {
                        TetrisCellView(colorIndex: idx, glow: true)
                            .frame(width: max(2, blockW), height: max(2, blockW))
                            .position(
                                x: pad + cellW * (CGFloat(col) + 0.5),
                                y: pad + cellW * (CGFloat(row) + 0.5)
                            )
                    }
                }
            }
        }
        .frame(width: cellW * CGFloat(cols), height: cellW * CGFloat(rows))
        .contentShape(Rectangle())
        .id(refreshId)
    }
}

// MARK: - 底部控制按钮

private struct ControlButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(TechTheme.controlButtonBg)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 倒计时蒙层

private struct CountdownOverlay: View {
    let value: Int

    var body: some View {
        VStack(spacing: 16) {
            Text("倒计时")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(TechTheme.primary)
            Text("\(value)")
                .font(.system(size: 72, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 120, height: 120)
                .overlay(
                    Circle()
                        .stroke(TechTheme.primary, lineWidth: 4)
                        .shadow(color: TechTheme.primary.opacity(0.8), radius: 8)
                )
        }
    }
}

// MARK: - 暂停弹窗

private struct PausedOverlay: View {
    let onResume: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "pause.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(TechTheme.primary)
            Text("游戏暂停")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(TechTheme.primary)
            Text("点击继续，方块将再次下落")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.9))
            Button(action: onResume) {
                Text("继续游戏")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(TechTheme.textOnPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(TechTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            HStack(spacing: 16) {
                Button(action: onRestart) {
                    Text("重新开始")
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                Button(action: onExit) {
                    Text("退出")
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(28)
        .frame(maxWidth: 320)
        .background(TechTheme.overlayCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(TechTheme.overlayStroke.opacity(0.6), lineWidth: 2)
                .shadow(color: TechTheme.primary.opacity(0.4), radius: 12)
        )
    }
}

// MARK: - 游戏结束弹窗

private struct GameOverOverlay: View {
    let score: Int
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.fill")
                .font(.system(size: 56))
                .foregroundStyle(TechTheme.primary)
            Text("游戏结束")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)
            Text("本次得分：\(score)")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(TechTheme.primary, lineWidth: 2)
                )
            Button(action: onRestart) {
                Text("重新游戏")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(TechTheme.textOnPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(TechTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            Button(action: onExit) {
                Text("退出")
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(TechTheme.controlButtonBg)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding(28)
        .frame(maxWidth: 320)
        .background(TechTheme.overlayCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(TechTheme.overlayStroke.opacity(0.6), lineWidth: 2)
                .shadow(color: TechTheme.primary.opacity(0.4), radius: 12)
        )
    }
}

// MARK: - 历史得分页

struct HistoryScoreView: View {
    let records: [ScoreRecord]
    let highestScore: Int
    let onDismiss: () -> Void

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [TechTheme.backgroundTop, TechTheme.backgroundBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    highestScoreCard
                    recordsList
                }
                .padding()
            }
            .navigationTitle("历史得分")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(TechTheme.overlayCard, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("返回") {
                        onDismiss()
                    }
                    .foregroundStyle(TechTheme.primary)
                }
            }
        }
    }

    private var highestScoreCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 44))
                .foregroundStyle(TechTheme.secondary)
            Text("\(highestScore)")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(TechTheme.primary)
            Text("最高记录")
                .font(.system(size: 14))
                .foregroundStyle(TechTheme.primary.opacity(0.9))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            LinearGradient(
                colors: [TechTheme.primary.opacity(0.2), TechTheme.cardBackground],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var recordsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("日期")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("时长")
                    .frame(width: 80, alignment: .center)
                Text("分数")
                    .frame(width: 70, alignment: .trailing)
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(TechTheme.primary.opacity(0.9))

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(records.enumerated()), id: \.offset) { _, r in
                        HStack {
                            Text(Self.dateFormatter.string(from: r.date))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(durationString(r.duration))
                                .frame(width: 80, alignment: .center)
                            Text(formatScore(r.score))
                                .frame(width: 70, alignment: .trailing)
                                .foregroundStyle(TechTheme.primary)
                        }
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.vertical, 10)
                    }
                }
            }
        }
    }

    private func durationString(_ seconds: TimeInterval) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return "\(m)min\(s)s"
    }

    private func formatScore(_ score: Int) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        return nf.string(from: NSNumber(value: score)) ?? "\(score)"
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
