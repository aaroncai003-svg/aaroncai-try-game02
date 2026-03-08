//
//  ClassicTheme.swift
//  方块游戏Game
//
//  科技风配色：科技蓝、科技黄及七种方块色
//

import SwiftUI

/// 主题：七种方块颜色，当前为科技风（蓝/黄系）
struct ClassicTheme: Sendable {

    /// 方块颜色数组，按类型索引使用
    let blockColors: [Color]

    init(blockColors: [Color] = Self.techBlockColors) {
        self.blockColors = blockColors
    }

    /// 科技风七色：科技蓝、科技黄及衍生色
    static let techBlockColors: [Color] = [
        Color(red: 0.9, green: 0.35, blue: 0.3),    // 红橙
        Color(red: 0.2, green: 0.8, blue: 0.5),    // 青绿
        Color(red: 0.0, green: 0.55, blue: 1.0),    // 科技蓝
        Color(red: 1.0, green: 0.78, blue: 0.0),    // 科技黄
        Color(red: 1.0, green: 0.6, blue: 0.2),    // 琥珀
        Color(red: 0.3, green: 0.5, blue: 1.0),    // 中蓝
        Color(red: 0.2, green: 0.85, blue: 0.9),   // 青
    ]

    /// 共享单例，便于全局使用
    static let shared = ClassicTheme()
}
