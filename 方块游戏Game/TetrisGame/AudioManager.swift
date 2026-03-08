//
//  AudioManager.swift
//  方块游戏Game
//
//  负责 BGM 与音效：默认界面/游戏中音量、暂停恢复、倒计时/消行/失败
//

import AVFoundation
import Foundation

/// 音效与 BGM 管理：BGM 双档音量与暂停/恢复，倒计时/消行/失败音效
@MainActor
final class AudioManager {

    private var bgmPlayer: AVAudioPlayer?
    private var countdownPlayer: AVAudioPlayer?
    private var clearPlayer: AVAudioPlayer?
    private var failPlayer: AVAudioPlayer?

    private let homeVolume: Float = 0.3
    private let playingVolume: Float = 0.2

    private enum BGMState {
        case stopped
        case home      // 30%
        case playing   // 20%
    }
    private var bgmState: BGMState = .stopped

    init() {
        // 在 Xcode 预览（含真机预览）中跳过音频初始化，避免预览无法运行
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            return
        }
        configureAudioSession()
        prepareBGM()
        prepareEffects()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func prepareBGM() {
        guard let url = Bundle.main.url(forResource: "BGM", withExtension: "mp3") else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.prepareToPlay()
            bgmPlayer = player
        } catch {}
    }

    private func prepareEffects() {
        ["countdown", "clear", "fail"].enumerated().forEach { _, name in
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
            do {
                let p = try AVAudioPlayer(contentsOf: url)
                p.numberOfLoops = 0
                p.prepareToPlay()
                switch name {
                case "countdown": countdownPlayer = p
                case "clear": clearPlayer = p
                case "fail": failPlayer = p
                default: break
                }
            } catch {}
        }
    }

    // MARK: - BGM

    /// 默认界面：BGM 音量 80%，若未在播则开始播放
    func playBGMAtHome() {
        bgmPlayer?.volume = homeVolume
        bgmPlayer?.play()
        bgmState = .home
    }

    /// 游戏中：BGM 音量 20%，若未在播则开始播放
    func playBGMAtPlaying() {
        bgmPlayer?.volume = playingVolume
        bgmPlayer?.play()
        bgmState = .playing
    }

    /// 暂停 BGM（暂停界面时调用）
    func pauseBGM() {
        bgmPlayer?.pause()
        bgmState = .stopped
    }

    /// 恢复 BGM：按当前状态恢复（home 80% / playing 20%）
    func resumeBGM(asPlaying: Bool) {
        if asPlaying {
            bgmPlayer?.volume = playingVolume
            bgmPlayer?.play()
            bgmState = .playing
        } else {
            bgmPlayer?.volume = homeVolume
            bgmPlayer?.play()
            bgmState = .home
        }
    }

    /// 停止 BGM
    func stopBGM() {
        bgmPlayer?.stop()
        bgmPlayer?.currentTime = 0
        bgmState = .stopped
    }

    // MARK: - 音效

    /// 倒计时状态播放（每次 3、2、1 各调用一次；先停止再播避免重叠/重复）
    func playCountdown() {
        countdownPlayer?.stop()
        countdownPlayer?.currentTime = 0
        countdownPlayer?.play()
    }

    /// 消行时播放
    func playClear() {
        clearPlayer?.currentTime = 0
        clearPlayer?.play()
    }

    /// 游戏结束时播放一次
    func playFail() {
        failPlayer?.currentTime = 0
        failPlayer?.play()
    }
}
