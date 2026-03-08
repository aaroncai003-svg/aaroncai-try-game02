//
//  GameState.swift
//  方块游戏Game
//
//  游戏状态枚举
//

import Foundation

/// 俄罗斯方块游戏状态
enum GameState: String, CaseIterable, Sendable {

    /// 默认首页/主菜单
    case home

    /// 倒计时中（开局前 3、2、1）
    case countingDown

    /// 对局进行中
    case playing

    /// 已暂停
    case paused

    /// 本局结束
    case gameOver
}
