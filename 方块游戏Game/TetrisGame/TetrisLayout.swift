//
//  TetrisLayout.swift
//  方块游戏Game
//
//  统一网格与单元格尺寸，保证 HomeView 与 GameView 视觉一致
//

import CoreGraphics

enum TetrisLayout {
    static let cols = 10
    static let gameRows = 20

    /// 左右总间距（与 ContentView 首页 .padding(.horizontal, 16) 一致）
    static let horizontalPadding: CGFloat = 32

    /// 基于屏幕宽度计算统一单元格边长，HomeView 与 GameView 共用
    static func cellSize(screenWidth: CGFloat) -> CGFloat {
        (screenWidth - horizontalPadding) / CGFloat(cols)
    }

    /// 单格内方块边长（略小于 cell 以留出缝隙）
    static let cellInnerRatio: CGFloat = 0.92

    /// 内块边长 = cellSize * cellInnerRatio
    static func innerBlockSize(cellSize: CGFloat) -> CGFloat {
        cellSize * cellInnerRatio
    }
}
