import XCTest
@testable import PluginBookletMaker

/// 折叠演示的时间轴与播放控制。
///
/// 这些断言对应的都是用户反馈「看不明白」的具体成因：步骤标签与画面
/// 错位、演示停不下来、减弱动态效果时只剩一张白纸，以及原先把 2/7 当成
/// 结论帧（8 页小册子真正读到的是 1 → 2|3 → 4|5 → 6|7 → 8）。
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
    /// 画面在翻面时标签若还停在「转换为 A4」，用户就无从对照；反过来，
    /// 标签换了而画面没动也一样。
    func testPhaseBoundariesMatchAnimationNodes() {
        XCTAssertEqual(BookletFoldPhase.source.end, BookletFoldTimeline.imposeStart)
        XCTAssertEqual(BookletFoldPhase.impose.end, BookletFoldTimeline.duplexStart)
        XCTAssertEqual(BookletFoldPhase.duplex.end, BookletFoldTimeline.bindStart)
        XCTAssertEqual(BookletFoldPhase.bind.end, BookletFoldTimeline.length)
    }

    func testPhaseLookupUsesHalfOpenRanges() {
        XCTAssertEqual(BookletFoldPhase.at(0), .source)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.imposeStart), .impose)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.duplexStart), .duplex)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.bindStart), .bind)
        XCTAssertEqual(BookletFoldPhase.at(BookletFoldTimeline.length), .bind)
    }

    func testPhaseLookupClampsOutOfRangeTime() {
        XCTAssertEqual(BookletFoldPhase.at(-5), .source)
        XCTAssertEqual(BookletFoldPhase.at(999), .bind)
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

    /// 四步缺一不可：少了「对折装订」这一步，页序为什么这样排就没有任何标签对应。
    func testEveryPhaseHasItsOwnTitleAndCaption() {
        let titles = Set(BookletFoldPhase.allCases.map(\.titleKey))
        let captions = Set(BookletFoldPhase.allCases.map(\.captionKey))
        XCTAssertEqual(titles.count, BookletFoldPhase.allCases.count)
        XCTAssertEqual(captions.count, BookletFoldPhase.allCases.count)
    }

    /// 演示与首页卡片的四步一一对应：标题用同一组 key。
    func testPhaseTitlesMatchTheWelcomeCardSteps() {
        XCTAssertEqual(
            BookletFoldPhase.allCases.map(\.titleKey),
            ["PDF", "To A4", "Duplex", "Fold"]
        )
    }

    /// 第四步内部的节奏必须是「合拢 → 对折 → 装订 → 翻页」，顺序乱了画面就讲不通。
    func testBindStepRunsMergeFoldStapleThenFlip() {
        let timeline = BookletFoldTimeline.self
        XCTAssertLessThan(timeline.bindStart, timeline.mergeEnd)
        XCTAssertLessThanOrEqual(timeline.mergeEnd, timeline.foldStart)
        XCTAssertLessThan(timeline.foldStart, timeline.foldEnd)
        XCTAssertLessThanOrEqual(timeline.foldEnd, timeline.stapleStart)
        XCTAssertLessThan(timeline.stapleStart, timeline.stapleEnd)
        XCTAssertLessThanOrEqual(timeline.stapleEnd, timeline.firstTurnStart)
    }

    /// 四次翻页首尾相接、互不重叠，并且全部落在演示结尾之前。
    ///
    /// 重叠会让两张纸页同时在翻，用户看不清页码；越界则最后一张翻不完。
    func testTurnRangesAreSequentialAndFinishBeforeTheEnd() {
        let ranges = (0..<4).map(BookletFoldTimeline.turnRange)
        XCTAssertEqual(ranges.first?.lowerBound, BookletFoldTimeline.firstTurnStart)
        for (previous, next) in zip(ranges, ranges.dropFirst()) {
            XCTAssertLessThanOrEqual(
                previous.upperBound,
                next.lowerBound,
                "翻页之间必须留出看清页码的停顿"
            )
        }
        XCTAssertLessThanOrEqual(ranges.last?.upperBound ?? .infinity, BookletFoldTimeline.length)
    }

    /// 散页飞向槽位的次序必须覆盖全部 8 页，且在翻面之前全部落位。
    func testEveryPageGetsItsOwnFlySlot() {
        let starts = (0..<8).map(BookletFoldTimeline.flyStart(order:))
        XCTAssertEqual(Set(starts).count, 8, "8 页必须各有各的出发时间")
        XCTAssertEqual(starts.min(), BookletFoldTimeline.firstFlyStart)
        XCTAssertLessThanOrEqual(
            (starts.max() ?? 0) + BookletFoldTimeline.flyDuration,
            BookletFoldTimeline.frontInkStart,
            "全部散页必须在正面墨迹淡入之前落位"
        )
    }

    /// 印在背面的页在落位时淡出，不能盖住正面的页。
    func testHiddenPagesFadeBeforeTheFlyLands() {
        XCTAssertLessThanOrEqual(
            BookletFoldTimeline.hiddenFadeDelay + BookletFoldTimeline.hiddenFadeDuration,
            BookletFoldTimeline.flyDuration
        )
    }

    /// 「双面打印」的落定画面必须是背面。
    ///
    /// 区间末尾纸已经翻回正面，画面与「转换为 A4」一模一样、说明却在讲背面，
    /// 用户看了只会更困惑——这正是「看不明白」的主要来源，因此把落定时刻
    /// 钉在「两张纸都翻到背面」与「开始翻回正面」之间。
    func testDuplexSettlesWhileBothSheetsShowTheirBacks() {
        let timeline = BookletFoldTimeline.self
        let lastFlipToBackEnd = timeline.flipToBackStart
            + timeline.flipStagger
            + timeline.flipDuration
        XCTAssertGreaterThan(
            timeline.duplexSettled,
            lastFlipToBackEnd,
            "落定时第 2 张纸还没翻到背面"
        )
        XCTAssertLessThan(
            timeline.duplexSettled,
            timeline.flipToFrontStart,
            "落定时纸已经开始翻回正面"
        )
        XCTAssertEqual(BookletFoldPhase.duplex.settledTime, timeline.duplexSettled)
    }

    /// 第 1 步的落定画面必须已经排满 8 页。
    func testSourceSettlesWithEveryPageOnScreen() {
        let lastPageReady = BookletFoldTimeline.pageAppearStart(page: 8)
            + BookletFoldTimeline.pageAppearDuration
        XCTAssertGreaterThan(BookletFoldPhase.source.settledTime, lastPageReady)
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
        playback.jump(to: .impose)

        XCTAssertTrue(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.impose.start)
        XCTAssertEqual(
            playback.time(at: Date().addingTimeInterval(60)),
            BookletFoldPhase.impose.settledTime
        )
    }

    /// 停在某一步末尾时，高亮必须仍是这一步。
    ///
    /// 区间左闭右开，若正好停在右端，用户点了「对折装订」却看到别的步骤被选中。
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

    /// 减弱动态效果时不自动播放，起点是排好的 8 页散页而不是一张白纸。
    @MainActor
    func testReduceMotionStartsOnTheLoosePagesAndStaysStill() {
        let playback = BookletFoldPlayback()
        playback.reduceMotion = true
        playback.start()

        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.source.settledTime)
        XCTAssertGreaterThan(playback.playhead, 0, "起点不能是空白纸面")
    }

    /// 减弱动态效果时点步骤直接落到该步的落定画面。
    @MainActor
    func testReduceMotionJumpLandsOnTheStepEndState() {
        let playback = BookletFoldPlayback()
        playback.reduceMotion = true
        playback.jump(to: .bind)

        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.playhead, BookletFoldPhase.bind.settledTime)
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
