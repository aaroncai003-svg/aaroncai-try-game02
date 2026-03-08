//
//  Tetromino.swift
//  方块游戏Game
//
//  七种经典方块形状（I, O, T, S, Z, J, L）及旋转状态（显式坐标，避免缺块）
//

import Foundation

/// 七种经典方块类型
enum TetrominoType: Int, CaseIterable, Sendable {
    case I, O, T, S, Z, J, L
}

// MARK: - 形状定义（4×4 网格内格子的 (row,col)，每状态恰好 4 格）

extension TetrominoType {

    /// 在 ClassicTheme.blockColors 中的索引
    var colorIndex: Int {
        switch self {
        case .Z: return 0
        case .S: return 1
        case .J: return 2
        case .O: return 3
        case .L: return 4
        case .T: return 5
        case .I: return 6
        }
    }

    /// 每种方块顺时针的 4 个旋转状态，每状态为 4 个 (row, col)，在 4×4 网格内
    var rotationCells: [[(Int, Int)]] {
        switch self {
        case .I:
            return [
                [(1,0),(1,1),(1,2),(1,3)],
                [(0,2),(1,2),(2,2),(3,2)],
                [(2,0),(2,1),(2,2),(2,3)],
                [(0,1),(1,1),(2,1),(3,1)],
            ]
        case .O:
            let o: [(Int,Int)] = [(0,1),(0,2),(1,1),(1,2)]
            return [o, o, o, o]
        case .T:
            return [
                [(0,1),(1,0),(1,1),(1,2)],
                [(0,1),(1,1),(1,2),(2,1)],
                [(1,0),(1,1),(1,2),(2,1)],
                [(0,1),(1,0),(1,1),(2,1)],
            ]
        case .S:
            return [
                [(0,1),(0,2),(1,0),(1,1)],
                [(0,0),(1,0),(1,1),(2,1)],
                [(1,1),(1,2),(2,0),(2,1)],
                [(0,1),(1,1),(1,2),(2,2)],
            ]
        case .Z:
            return [
                [(0,0),(0,1),(1,1),(1,2)],
                [(0,2),(1,1),(1,2),(2,1)],
                [(1,0),(1,1),(2,1),(2,2)],
                [(0,1),(1,0),(1,1),(2,0)],
            ]
        case .J:
            return [
                [(0,0),(1,0),(1,1),(1,2)],
                [(0,1),(0,2),(1,1),(2,1)],
                [(1,0),(1,1),(1,2),(2,2)],
                [(0,1),(1,1),(2,0),(2,1)],
            ]
        case .L:
            // 标准 L：竖条在左、拐在右下；避免顶行单格在右边界导致显示异常
            return [
                [(0,0),(1,0),(2,0),(2,1)],
                [(0,0),(0,1),(0,2),(1,0)],
                [(0,0),(0,1),(1,1),(2,1)],
                [(0,2),(1,0),(1,1),(1,2)],
            ]
        }
    }
}

/// 当前下落中的方块
struct FallingPiece: Sendable {
    let type: TetrominoType
    var rotationIndex: Int
    var row: Int
    var col: Int

    var colorIndex: Int { type.colorIndex }

    /// 当前旋转状态下 4 个格子在场地中的 (row, col)
    var cells: [(row: Int, col: Int)] {
        let states = type.rotationCells
        let idx = rotationIndex % states.count
        return states[idx].map { (r0, c0) in (row + r0, col + c0) }
    }

    func nextRotationIndex() -> Int {
        (rotationIndex + 1) % type.rotationCells.count
    }
}
