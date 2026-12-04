import XCTest
@testable import PluginBookletMaker

/// 折叠演示的时间轴与播放控制。
///
/// 这些断言对应的都是用户反馈「看不明白」的具体成因：步骤标签与画面
/// 错位、演示停不下来、减弱动态效果时只剩一张白纸。
final class BookletFoldTimelineTests: XCTestCase {

    // MARK: - Timeline

    /// 四个步骤必须首尾相接地铺满整条时间轴。
    ///
    /// 留空隙会让某一刻没有任何步骤高亮；重叠会让 `at(_:)` 的归属取决于
    /// 枚举顺序，改动时无从察觉。
    func testPhasesTileTheWholeTimeline() {
        let phases = BookletFoldPhase.allCases
        XCTAssertEqual(phases.first?.start, 0, "演示必须从第一步开始")
        XCTAssertEqual(
            phases.last?.end,
            BookletFoldTimeline.length,
            "最后一步必须一直铺到演示结尾"
        )
        for (previous, next) in zip(phases, phases.dropFirst()) {
            XCTAssertEqual(
                previous.end,
                next.start,
                "\(previous) 与 \(next) 之间出现了空隙或重叠"
            )
        }
    }

    /// 步骤区间的左端点必须落在时间轴的各个动画节点上。
    ///
    /// 「翻开封面」这一段原先完全没有对应步骤，画面已经在翻页、标签却还
    /// 停在「装订」——这正是用户看不懂的地方。
    func testPhaseBoundariesMatchAnimationNodes() {
        XCTAssertEqual(BookletFoldPhase.print.end, BookletFoldTimeline.foldStart)
        XCTAssertEqual(BookletFoldPhase.fold.end, BookletFoldTimeline.stapleStart)
        XCTAssertEqual(BookletFoldPhase.staple.end, BookletFoldTimeline.openStart)
        XCTAssertEqual(BookletFoldPhase.open.end, BookletFoldTimeline.length)
    }

    func testPhaseLookupUsesHalfOpenRanges() {
        XCTAssertEqual(BookletFoldPhase.at(0), .print)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.foldStart), .fold)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.stapleStart), .staple)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.openStart), .open)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.length), .open)
    }

    func testPhaseLookupClampsOutOfRangeTime() {
        XCTAssertEqual(BookletFoldPhase.at(-5), .print)
        XCTAssertEqual(BookletFoldPhase.at(999), .open)
    }

    /// 演示播完必须停在结论帧上，不能自己重置回起点。
    func testTimelineClampsInsteadOfLooping() {
        XCTAssertEqual(BookletFoldTimeline.clamp(-1), 0)
        XCTAssertEqual(BookletFoldTimeline.clamp(999), BookletFoldTimeline.length)
        XCTAssertEqual(
            BookletFoldTimeline.clamp(BookletFoldTimeline.length + 3),
            BookletFoldTimeline.length
        )
    }

    /// 四步缺一不可：少了「翻开」这一步，2/7 跨页就没有任何标签对应。
    func testEveryPhaseHasItsOwnTitleAndCaption() {
        let titles = Set(BookletFoldPhase.allCases.map(\.titleKey))
        let captions = Set(BookletFoldPhase.allCases.map(\.captionKey))
        XCTAssertEqual(titles.count, BookletFoldPhase.allCases.count)
        XCTAssertEqual(captions.count, BookletFoldPhase.allCases.count)
    }

    // MARK: - Playback

    @MainActor
    func testPlaybackAdvancesAndStopsAtTheEnd() {
        let playback = BookletFoldPlayback()
        playback.play(from: 0, to: BookletFoldTimeline.length)
        XCTAssertTrue(playback.isPlaying)

        let now = Date()
        XCTAssertEqual(playback.time(at: now.addingTimeInterval(1)), 1, accuracy: 0.3)
        XCTAssertEqual(
            playback.time(at: now.addingTimeInterval(60)),
            BookletFoldTimeline.length,
            "播到结尾后必须停住，而不是继续走或回到开头"
        )
    }

    @MainActor
    func testPauseFreezesThePlayhead() {
        let playback = BookletFoldPlayback()
        playback.play(from: 0, to: BookletFoldTimeline.length)
        let now = Date()
        playback.pause(at: now.addingTimeInterval(2))

        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.playhead, 2, accuracy: 0.3)
        XCTAssertEqual(
            playback.time(at: now.addingTimeInterval(60)),
            playback.playhead,
            "暂停后画面不应再随时间变化"
        )
    }

    /// 点步骤只播这一步，停在它的落定画面上，方便反复看某一步。
    @MainActor
    func testJumpingToAStepPlaysOnlyThatStep() {
        let playback = BookletFoldPlayback()
        playback.jump(to: .fold)

        XCTAssertTrue(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.fold.start)
        XCTAssertEqual(
            playback.time(at: Date().addingTimeInterval(60)),
            BookletFoldPhase.fold.settledTime
        )
    }

    /// 停在某一步末尾时，高亮必须仍是这一步。
    ///
    /// 区间左闭右开，若正好停在右端，用户点了「对折」却看到「装订」被选中。
    @MainActor
    func testSettledTimeKeepsTheTappedStepHighlighted() {
        for phase in BookletFoldPhase.allCases {
            XCTAssertEqual(
                BookletFoldPhase.at(phase.settledTime),
                phase,
                "停在 \(phase) 末尾时高亮跑到了下一步"
            )
        }
    }

    /// 减弱动态效果时不自动播放，起点是印好的纸张而不是一张白纸。
    @MainActor
    func testReduceMotionStartsOnThePrintedSheetAndStaysStill() {
        let playback = BookletFoldPlayback()
        playback.reduceMotion = true
        playback.start()

        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.print.settledTime)
        XCTAssertGreaterThan(playback.playhead, 0, "起点不能是空白纸面")
    }

    /// 减弱动态效果时点步骤直接落到该步的落定画面。
    @MainActor
    func testReduceMotionJumpLandsOnTheStepEndState() {
        let playback = BookletFoldPlayback()
        playback.reduceMotion = true
        playback.jump(to: .open)

        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.open.settledTime)
        XCTAssertTrue(playback.hasFinished)
    }

    @MainActor
    func testToggleReplaysFromTheStartAfterFinishing() {
        let playback = BookletFoldPlayback()
        playback.play(from: BookletFoldTimeline.length, to: BookletFoldTimeline.length)

        XCTAssertFalse(playback.isPlaying)
        XCTAssertTrue(playback.hasFinished)

        playback.toggle()
        XCTAssertTrue(playback.isPlaying)
        XCTAssertEqual(playback.playhead, 0, "播完后按播放键必须从头重播")
    }

    @MainActor
    func testStartDoesNotRestartOnceThereIsProgress() {
        let playback = BookletFoldPlayback()
        playback.start()
        playback.pause(at: Date().addingTimeInterval(2))
        let paused = playback.playhead

        playback.start()
        XCTAssertFalse(playback.isPlaying, "重新出现时不应自动重播")
        XCTAssertEqual(playback.playhead, paused, "重新出现时不应把进度重置回起点")
    }
}
