//
//  TetrisCellView.swift
//  方块游戏Game
//
//  方块最小单元格组件，统一配色与发光样式，供 HomeView 与 GameView 共用
//

import SwiftUI

/// 单格方块视图：使用 ClassicTheme 配色，支持发光描边
struct TetrisCellView: View {
    /// 颜色在 ClassicTheme.blockColors 中的索引（0~6）
    let colorIndex: Int
    /// 是否显示发光效果
    let glow: Bool

    private var color: Color {
        let theme = ClassicTheme.shared
        guard colorIndex >= 0, colorIndex < theme.blockColors.count else {
            return theme.blockColors[0]
        }
        return theme.blockColors[colorIndex]
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(color)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(glow ? color.opacity(0.9) : color.opacity(0.5), lineWidth: 1)
            )
            .shadow(color: glow ? color.opacity(0.6) : .clear, radius: 4)
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.3)
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                TetrisCellView(colorIndex: i, glow: true)
                    .frame(width: 24, height: 24)
            }
        }
    }
    .padding()
}
