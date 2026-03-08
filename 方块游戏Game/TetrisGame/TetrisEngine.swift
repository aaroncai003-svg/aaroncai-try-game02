//
//  TetrisEngine.swift
//  方块游戏Game
//
//  俄罗斯方块核心引擎：网格、下落、移动、旋转、消行、结束判定、计时
//

import Foundation

/// 俄罗斯方块核心引擎（10×20 网格，七种方块，移动/旋转/消行/结束判定/计时）
final class TetrisEngine: @unchecked Sendable {

    // MARK: - 常量

    static let cols = 10
    static let rows = 20
    static let spawnCol = 3
    static let spawnRow = 0

    /// 每消一行的基础分；四行（Tetris）额外倍数
    private static let scorePerLine = 100
    private static let tetrisLineBonus = 4

    // MARK: - 回调

    /// 每消除一行时调用一次，用于播放 clear.mp3
    var onLineClear: (() -> Void)?

    // MARK: - 状态

    /// 已固定的格子：行优先，nil 为空，0~6 为颜色索引
    private var grid: [Int?]
    /// 当前下落中的方块
    private var current: FallingPiece?
    /// 下一个将出现的类型（用于预览，可选）
    private var nextType: TetrominoType?
    /// 当前得分
    private(set) var score: Int = 0
    /// 本局已消除行数
    private(set) var linesCleared: Int = 0
    /// 是否已游戏结束（堆积到顶）
    private(set) var isGameOver: Bool = false
    /// 本局开始时间，用于计算时长
    private var gameStartTime: Date?

    // MARK: - 公开只读访问

    /// 当前游戏时长（秒）
    var gameDurationInSeconds: TimeInterval {
        guard let start = gameStartTime else { return 0 }
        return Date().timeIntervalSince(start)
    }

    /// 获取指定格子的颜色索引，nil 表示空；若在当前方块范围内则返回当前方块颜色
    func colorIndex(atRow row: Int, col: Int) -> Int? {
        if let p = current {
            for (r, c) in p.cells where r == row && c == col {
                return p.colorIndex
            }
        }
        let idx = row * Self.cols + col
        guard row >= 0, row < Self.rows, col >= 0, col < Self.cols else { return nil }
        return grid[idx]
    }

    /// 当前下落方块（只读）
    var currentPiece: FallingPiece? { current }

    /// 下一个方块类型（只读）
    var nextPieceType: TetrominoType? { nextType }

    // MARK: - 初始化与重置

    init() {
        self.grid = [Int?](repeating: nil, count: Self.cols * Self.rows)
    }

    /// 开始新一局：清空场地、重置得分、记录开始时间、生成第一个方块
    func startNewGame() {
        grid = [Int?](repeating: nil, count: Self.cols * Self.rows)
        score = 0
        linesCleared = 0
        isGameOver = false
        gameStartTime = Date()
        nextType = TetrominoType.allCases.randomElement()
        spawnNext()
    }

    /// 生成下一个方块并置于顶部；若生成位置被占则判定为 gameOver
    private func spawnNext() {
        let type = nextType ?? TetrominoType.allCases.randomElement()!
        nextType = TetrominoType.allCases.randomElement()!

        let piece = FallingPiece(
            type: type,
            rotationIndex: 0,
            row: Self.spawnRow,
            col: Self.spawnCol
        )
        if overlaps(piece) {
            isGameOver = true
            current = nil
            return
        }
        current = piece
    }

    // MARK: - 碰撞检测

    private func isValid(_ row: Int, _ col: Int) -> Bool {
        row >= 0 && row < Self.rows && col >= 0 && col < Self.cols
    }

    private func gridAt(row: Int, col: Int) -> Int? {
        guard isValid(row, col) else { return -1 } // 越界视为占用
        return grid[row * Self.cols + col]
    }

    /// 判断该形状是否与边界或已固定格子重叠
    private func overlaps(_ piece: FallingPiece) -> Bool {
        for (r, c) in piece.cells {
            if !isValid(r, c) { return true }
            if gridAt(row: r, col: c) != nil { return true }
        }
        return false
    }

    // MARK: - 动作

    /// 左移一格
    func moveLeft() -> Bool {
        guard let p = current, !isGameOver else { return false }
        let next = FallingPiece(type: p.type, rotationIndex: p.rotationIndex, row: p.row, col: p.col - 1)
        if overlaps(next) { return false }
        current = next
        return true
    }

    /// 右移一格
    func moveRight() -> Bool {
        guard let p = current, !isGameOver else { return false }
        let next = FallingPiece(type: p.type, rotationIndex: p.rotationIndex, row: p.row, col: p.col + 1)
        if overlaps(next) { return false }
        current = next
        return true
    }

    /// 加速下坠一格；若无法下坠则锁定并消行、生成下一个
    func softDrop() -> Bool {
        guard let p = current, !isGameOver else { return false }
        let next = FallingPiece(type: p.type, rotationIndex: p.rotationIndex, row: p.row + 1, col: p.col)
        if overlaps(next) {
            lockAndClear()
            return false
        }
        current = next
        return true
    }

    /// 顺时针旋转
    func rotate() -> Bool {
        guard let p = current, !isGameOver else { return false }
        let next = FallingPiece(
            type: p.type,
            rotationIndex: p.nextRotationIndex(),
            row: p.row,
            col: p.col
        )
        if overlaps(next) { return false }
        current = next
        return true
    }

    /// 锁定当前方块到网格，消行并计分，再生成下一个；若锁定后触顶则 gameOver 在 spawnNext 中设置
    private func lockAndClear() {
        guard let p = current else { return }
        for (r, c) in p.cells where isValid(r, c) {
            grid[r * Self.cols + c] = p.colorIndex
        }
        current = nil

        var rowsToRemove: [Int] = []
        for row in (0..<Self.rows).reversed() {
            var full = true
            for col in 0..<Self.cols {
                if grid[row * Self.cols + col] == nil {
                    full = false
                    break
                }
            }
            if full { rowsToRemove.append(row) }
        }

        for row in rowsToRemove.sorted(by: >) {
            grid.removeSubrange(row * Self.cols..<(row + 1) * Self.cols)
            grid.insert(contentsOf: [Int?](repeating: nil, count: Self.cols), at: 0)
            linesCleared += 1
            onLineClear?()
        }

        if !rowsToRemove.isEmpty {
            let n = rowsToRemove.count
            let lineScore = n == Self.tetrisLineBonus
                ? Self.scorePerLine * n * 2
                : Self.scorePerLine * n
            score += lineScore
        }

        spawnNext()
    }

    /// 硬落：直接落到最低可行位置并锁定
    func hardDrop() {
        guard var p = current, !isGameOver else { return }
        while true {
            let next = FallingPiece(type: p.type, rotationIndex: p.rotationIndex, row: p.row + 1, col: p.col)
            if overlaps(next) { break }
            p = next
        }
        current = p
        lockAndClear()
    }
}
