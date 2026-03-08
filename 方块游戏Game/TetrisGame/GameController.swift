//
//  GameController.swift
//  方块游戏Game
//
//  游戏状态与引擎的协调：状态切换、倒计时、保存记录
//

import Combine
import Foundation
import SwiftUI

/// 协调 GameState、TetrisEngine、HistoryManager，供 ContentView 绑定
@MainActor
final class GameController: ObservableObject {

    @Published private(set) var gameState: GameState = .home
    @Published var isBGMMuted: Bool = false
    @Published private(set) var countdownValue: Int = 3
    @Published private(set) var scoreForDisplay: Int = 0
    @Published private(set) var isGameOver: Bool = false
    /// 每次引擎状态变化时更新，驱动网格重绘（左右移/旋转/下落）
    @Published private(set) var gridRefreshId = UUID()

    let engine = TetrisEngine()
    private let historyManager = HistoryManager()
    private let audioManager = AudioManager()
    private var countdownTask: Task<Void, Never>?
    private var dropTask: Task<Void, Never>?
    private let dropInterval: TimeInterval = 0.6

    var highestScore: Int {
        historyManager.highestScoreRecord()?.score ?? 0
    }

    var currentScore: Int { engine.score }
    var gameDuration: TimeInterval { engine.gameDurationInSeconds }

    init() {
        engine.onLineClear = { [weak self] in
            Task { @MainActor in
                self?.audioManager.playClear()
                self?.objectWillChange.send()
            }
        }
    }

    // MARK: - 状态切换

    func enterHome() {
        stopTimers()
        gameState = .home
        if !isBGMMuted { audioManager.playBGMAtHome() }
        objectWillChange.send()
    }

    func startNewGame() {
        guard gameState != .countingDown else { return }
        stopTimers()
        audioManager.pauseBGM()
        engine.startNewGame()
        gameState = .countingDown
        countdownValue = 3
        isGameOver = false
        scoreForDisplay = 0
        objectWillChange.send()
        startCountdown()
    }

    func setPaused(_ paused: Bool) {
        if paused {
            gameState = .paused
            stopTimers()
        } else {
            gameState = .playing
            startDropTimer()
        }
        objectWillChange.send()
    }

    func resumeFromPause() {
        setPaused(false)
    }

    func restartFromPauseOrOver() {
        startNewGame()
    }

    func exitToHome() {
        stopTimers()
        gameState = .home
        if !isBGMMuted { audioManager.playBGMAtHome() }
        objectWillChange.send()
    }

    /// 首页展示时调用，确保 BGM 以 80% 音量播放（首次进入或从历史返回）
    func playBGMForHomeIfNeeded() {
        if gameState == .home, !isBGMMuted {
            audioManager.playBGMAtHome()
        }
    }

    /// 切换 BGM 静音：静音时停止 BGM，取消静音时按当前界面恢复播放
    func toggleBGM() {
        isBGMMuted.toggle()
        if isBGMMuted {
            audioManager.stopBGM()
        } else {
            if gameState == .home {
                audioManager.playBGMAtHome()
            } else if gameState == .playing || gameState == .countingDown {
                audioManager.playBGMAtPlaying()
            }
        }
        objectWillChange.send()
    }

    // MARK: - 游戏中同步显示

    func syncFromEngine() {
        scoreForDisplay = engine.score
        isGameOver = engine.isGameOver
        gridRefreshId = UUID()
        if isGameOver {
            stopTimers()
            if gameState != .gameOver {
                audioManager.playFail()
                saveCurrentRecord()
                gameState = .gameOver
            }
        }
        objectWillChange.send()
    }

    private func saveCurrentRecord() {
        let record = ScoreRecord(
            date: Date(),
            duration: engine.gameDurationInSeconds,
            score: engine.score
        )
        historyManager.save(record: record)
    }

    // MARK: - 倒计时（使用 Task 避免 Swift 6 Timer @Sendable 捕获问题）

    private func startCountdown() {
        countdownTask = Task { @MainActor in
            // 严格只播放 1 次倒计时音效：仅在第一次显示「3」时播放
            var didPlayCountdown = false
            for tick in [3, 2, 1] {
                guard !Task.isCancelled else { return }
                countdownValue = tick
                objectWillChange.send()
                if !didPlayCountdown {
                    didPlayCountdown = true
                    audioManager.playCountdown()
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            guard !Task.isCancelled else { return }
            gameState = .playing
            gridRefreshId = UUID()
            startDropTimer()
            objectWillChange.send()
        }
    }

    // MARK: - 自动下落（使用 Task 避免 Swift 6 Timer @Sendable 捕获问题）

    private func startDropTimer() {
        dropTask?.cancel()
        dropTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(dropInterval * 1_000_000_000))
                guard !Task.isCancelled, gameState == .playing else { break }
                _ = engine.softDrop()
                syncFromEngine()
            }
        }
    }

    private func stopTimers() {
        countdownTask?.cancel()
        countdownTask = nil
        dropTask?.cancel()
        dropTask = nil
    }

    // MARK: - 历史

    func loadHistoryRecords() -> [ScoreRecord] {
        historyManager.loadRecords()
    }
}
