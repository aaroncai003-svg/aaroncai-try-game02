//
//  HistoryManager.swift
//  方块游戏Game
//
//  使用 UserDefaults 管理得分记录与最高分
//

import Foundation

/// 得分历史管理器：保存记录、读取历史、获取最高分
final class HistoryManager: Sendable {

    private let defaults: UserDefaults
    private let recordsKey = "TetrisGame.ScoreRecords"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - 保存与读取

    /// 保存一条得分记录（追加到历史并同步写入）
    /// - Parameter record: 要保存的得分记录
    func save(record: ScoreRecord) {
        var list = loadRecords()
        list.append(record)
        saveRecords(list)
    }

    /// 读取全部得分记录，按日期倒序（最新在前）
    /// - Returns: 所有已保存的得分记录
    func loadRecords() -> [ScoreRecord] {
        guard let data = defaults.data(forKey: recordsKey) else { return [] }
        let list = (try? decoder.decode([ScoreRecord].self, from: data)) ?? []
        return list.sorted { $0.date > $1.date }
    }

    /// 读取最高分记录（得分最高的一条；若有多条同分则取日期最新）
    /// - Returns: 最高分记录，无记录时返回 nil
    func highestScoreRecord() -> ScoreRecord? {
        loadRecords()
            .max { $0.score < $1.score || ($0.score == $1.score && $0.date < $1.date) }
    }

    /// 清空所有得分记录（便于测试或重置）
    func clearAll() {
        defaults.removeObject(forKey: recordsKey)
    }

    // MARK: - Private

    private func saveRecords(_ records: [ScoreRecord]) {
        guard let data = try? encoder.encode(records) else { return }
        defaults.set(data, forKey: recordsKey)
    }
}
