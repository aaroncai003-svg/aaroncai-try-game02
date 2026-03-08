//
//  ScoreRecord.swift
//  方块游戏Game
//
//  俄罗斯方块得分记录模型
//

import Foundation

/// 单局得分记录，用于历史与最高分
struct ScoreRecord: Codable, Equatable, Sendable {

    /// 对局日期
    let date: Date

    /// 对局时长（秒）
    let duration: TimeInterval

    /// 得分
    let score: Int

    init(date: Date = Date(), duration: TimeInterval, score: Int) {
        self.date = date
        self.duration = duration
        self.score = score
    }
}
