import Combine
import Foundation

/// 折叠演示的播放控制。
///
/// 演示原先是一个停不下来的循环：用户看不懂时既不能暂停，也不能单独
/// 重看某一步。这里把播放状态抽出来，让「播一遍停在结论上」「点步骤看
/// 这一步」「暂停 / 重播」都成为可断言的行为。
@MainActor
final class BookletFoldPlayback: ObservableObject {

    /// 画面时间：暂停时等于 `playhead`，播放时按真实时间推进并夹在 `stopAt`。
    @Published private(set) var playhead: TimeInterval = 0
    @Published private(set) var isPlaying = false

    /// 本次播放的终点。点某个步骤只播那一步，播放键则播到结尾。
    private(set) var stopAt: TimeInterval = BookletFoldTimeline.length

    /// 减弱动态效果时不做补间：点步骤直接落到该步的落定画面。
    var reduceMotion = false

    private var anchor = Date()
    private var finishTask: Task<Void, Never>?

    /// 演示是否已经播到结尾（此时播放键变成「重播」）。
    var hasFinished: Bool {
        !isPlaying && playhead >= BookletFoldTimeline.length - 0.001
    }

    /// 取某一时刻的画面时间。
    func time(at now: Date) -> TimeInterval {
        guard isPlaying else { return BookletFoldTimeline.clamp(playhead) }
        let elapsed = now.timeIntervalSince(anchor)
        return BookletFoldTimeline.clamp(min(playhead + elapsed, stopAt))
    }

    /// 首次进入时自动播一遍；减弱动态效果时停在 8 页散页上，不自动播放。
    func start() {
        guard !isPlaying, playhead == 0 else { return }
        if reduceMotion {
            playhead = BookletFoldPhase.source.settledTime
            return
        }
        play(from: 0, to: BookletFoldTimeline.length)
    }

    /// 从 `start` 播到 `end` 后停住。
    func play(from start: TimeInterval, to end: TimeInterval = BookletFoldTimeline.length) {
        finishTask?.cancel()
        let target = BookletFoldTimeline.clamp(end)
        playhead = BookletFoldTimeline.clamp(start)
        stopAt = target
        anchor = Date()

        let remaining = target - playhead
        guard remaining > 0 else {
            isPlaying = false
            return
        }

        isPlaying = true
        finishTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            self.playhead = target
            self.isPlaying = false
        }
    }

    func pause(at now: Date = Date()) {
        finishTask?.cancel()
        finishTask = nil
        playhead = time(at: now)
        isPlaying = false
    }

    /// 播放键：暂停 / 继续，播到结尾后变成重播。
    func toggle(at now: Date = Date()) {
        if isPlaying {
            pause(at: now)
            return
        }
        let start = hasFinished ? 0 : playhead
        play(from: start, to: BookletFoldTimeline.length)
    }

    /// 点某个步骤：播这一步的动效并停在它的落定画面。
    func jump(to phase: BookletFoldPhase) {
        if reduceMotion {
            finishTask?.cancel()
            finishTask = nil
            playhead = phase.settledTime
            isPlaying = false
            return
        }
        play(from: phase.start, to: phase.settledTime)
    }
}
