import UIKit
import XCTest

/// 首页「制作小册子」卡片与全屏折叠演示。
///
/// 卡片由两部分组成：标题行（`welcome.bookletTool`）与示意图。示意图右上角
/// 的「动效」按钮把折叠演示铺满全屏（`booklet.showcase.*`），按钮必须独立
/// 可点，不能被卡片主体的点击吞掉；点示意图本身则进入工具页。
///
/// 折叠演示原先是一个停不下来的循环，且超过一半时间里标签高亮的是
/// 「装订」——画面却已经在翻开封面，用户因此反馈看不明白。这里的用例
/// 逐条守住改后的行为：四步与首页卡片一一对应、步骤可点、播完停在封底、
/// 可暂停。
final class BookletMakerMobileWelcomeIllustrationUITests: BookletMakerMobileUITestCase {

    /// 演示播完后的说明文案（第四步「对折装订」）。
    private static let finalCaption = "Stack the two sheets, fold and staple. Flip through it: pages 1 to 8 read in order."

    /// 四个步骤的序号、说明文案与播完后的播放键标题（英文源语言）。
    ///
    /// 最后一步的落定画面就是整段演示的结尾，所以播放键是「重播」；
    /// 其余三步停在半路，播放键是「播放」。
    private static let steps: [(number: Int, caption: String, settledTitle: String)] = [
        (1, "The original PDF has 8 pages, in order from page 1 to page 8.", "Play"),
        (2, "Reorder the 8 pages onto 2 A4 sheets: sheet 1 front has pages 8 and 1, sheet 2 front has pages 6 and 3.", "Play"),
        (3, "Print the backs too: sheet 1 back has pages 2 and 7, sheet 2 back has pages 4 and 5.", "Play"),
        (4, "Stack the two sheets, fold and staple. Flip through it: pages 1 to 8 read in order.", "Replay"),
    ]

    override func setUpWithError() throws {
        try super.setUpWithError()
        XCTAssertTrue(
            element("welcome.bookletTool").waitForExistence(timeout: 20),
            "首页未出现。\(app.debugDescription)"
        )
    }

    /// 点「动效」打开全屏演示，点「关闭」回到首页。
    func testShowcaseButtonOpensFullScreenAndCloses() {
        openShowcase()

        XCTAssertTrue(
            element("booklet.showcase.text").exists,
            "全屏演示缺少说明文字。\(app.debugDescription)"
        )

        element("booklet.showcase.close").tap()
        XCTAssertTrue(
            waitForDisappearance(of: element("booklet.showcase.close")),
            "关闭后全屏演示仍在。\(app.debugDescription)"
        )
        XCTAssertTrue(
            element("welcome.bookletTool").exists,
            "关闭后应回到首页。\(app.debugDescription)"
        )
    }

    /// 演示自动播一遍后停在封底上，不再循环。
    ///
    /// 循环会在用户读完之前把画面重置回起点；从封面一路翻到封底是唯一能
    /// 说明「为什么页序要这样重排」的过程，播完必须停住。
    func testShowcaseStopsOnTheBackCoverInsteadOfLooping() throws {
        try skipIfReduceMotion()
        openShowcase()

        XCTAssertTrue(
            waitForPlayPauseTitle("Replay", timeout: 25),
            "演示没有播完。\(app.debugDescription)"
        )
        XCTAssertTrue(
            waitForStageCaption(Self.finalCaption, timeout: 5),
            "播完后应停在「对折装订」这一步。\(app.debugDescription)"
        )
        assertStageHolds(named: "showcase-final-back-cover")
    }

    /// 点某个步骤只播这一步，并停在它的落定画面上。
    ///
    /// 「停在落定画面」是这次修复的核心：原先标签与画面各算各的时间，
    /// 点「对折」后高亮会跳到「装订」。四个步骤逐一验证，顺带把每一步
    /// 的画面留成附件，供人工核对。
    func testEachStepPlaysOnlyItselfAndHolds() throws {
        try skipIfReduceMotion()
        openShowcase()
        // 先暂停自动播放，避免它盖过「点步骤只播这一步」的断言。
        XCTAssertTrue(
            waitForPlayPauseTitle("Pause", timeout: 5),
            "打开后演示应自动播放。\(app.debugDescription)"
        )
        element("booklet.showcase.playPause").tap()
        XCTAssertTrue(
            waitForPlayPauseTitle("Play", timeout: 5),
            "暂停后播放键应变成「播放」。\(app.debugDescription)"
        )

        var previous: XCUIScreenshot?
        for step in Self.steps {
            let chip = element("booklet.showcase.step.\(step.number)")
            chip.tap()

            XCTAssertTrue(
                waitForPlayPauseTitle("Pause", timeout: 5),
                "点第 \(step.number) 步后应开始播放这一步。\(app.debugDescription)"
            )
            XCTAssertTrue(
                waitForPlayPauseTitle(step.settledTitle, timeout: 12),
                "第 \(step.number) 步应只播这一步就停，不能一路播到结尾。\(app.debugDescription)"
            )
            XCTAssertTrue(
                waitForStageCaption(step.caption, timeout: 5),
                "第 \(step.number) 步播完后说明文字不对。\(app.debugDescription)"
            )
            XCTAssertTrue(
                chip.isSelected,
                "第 \(step.number) 步播完后高亮的仍是别的步骤。\(app.debugDescription)"
            )
            let settled = assertStageHolds(named: "showcase-step-\(step.number)")

            // 每一步的落定画面必须和上一步不同。第 3 步曾经停在翻回正面之后，
            // 画面与第 2 步一模一样、说明却在讲背面，用户因此反馈看不明白。
            if let previous {
                XCTAssertNotEqual(
                    previous.pngRepresentation,
                    settled.pngRepresentation,
                    "第 \(step.number) 步的落定画面与上一步完全相同，等于没讲新东西。"
                )
            }
            previous = settled
        }
    }

    /// 暂停键能把画面定住，再点继续播放。
    func testPlayPauseButtonFreezesAndResumes() throws {
        try skipIfReduceMotion()
        openShowcase()
        let stage = element("booklet.showcase.stage")

        element("booklet.showcase.playPause").tap()
        let frozen = stage.screenshot()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertEqual(
            frozen.pngRepresentation,
            stage.screenshot().pngRepresentation,
            "暂停后画面仍在变化。"
        )
        XCTAssertEqual(
            text(of: element("booklet.showcase.playPause")),
            "Play",
            "暂停后播放键应变成「播放」。\(app.debugDescription)"
        )

        element("booklet.showcase.playPause").tap()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertNotEqual(
            frozen.pngRepresentation,
            stage.screenshot().pngRepresentation,
            "继续播放后画面没有推进。"
        )
    }

    /// 开了「减弱动态效果」时不能有连续动画：直接停在印好的 A4 上，不出现
    /// 播放键（点了就违背该设置），四个步骤仍然可以直接点开看落定画面。
    ///
    /// 模拟器默认没开这个设置，用例会被跳过；验证时用
    /// `simctl spawn <udid> defaults write com.apple.Accessibility ReduceMotionEnabled -int 1` 打开。
    func testReduceMotionShowsStaticStepsWithoutPlayButton() throws {
        try XCTSkipUnless(
            UIAccessibility.isReduceMotionEnabled,
            "模拟器未开启「减弱动态效果」"
        )

        openShowcase()

        XCTAssertFalse(
            element("booklet.showcase.playPause").exists,
            "减弱动态效果时不应出现播放键。\(app.debugDescription)"
        )
        XCTAssertTrue(
            waitForStageCaption(Self.steps[0].caption, timeout: 5),
            "应直接停在印好的 A4 上。\(app.debugDescription)"
        )
        assertStageHolds(named: "showcase-reduce-motion-print")

        element("booklet.showcase.step.4").tap()
        XCTAssertTrue(
            waitForStageCaption(Self.finalCaption, timeout: 5),
            "点第四步应直接落到跨页上。\(app.debugDescription)"
        )
        assertStageHolds(named: "showcase-reduce-motion-open")
    }

    /// 画面不能再对辅助功能完全隐藏：VoiceOver 用户至少要能听到当前步骤。
    func testStageExposesTheCurrentStepToAccessibility() {
        openShowcase()

        let stage = element("booklet.showcase.stage")
        XCTAssertTrue(stage.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertFalse(
            stage.label.isEmpty,
            "演示画面缺少辅助功能标签。\(app.debugDescription)"
        )
    }

    /// 点示意图主体（非标题行、非「动效」按钮）进入小册子引导页。
    func testTappingIllustrationOpensTool() {
        let open = element("welcome.bookletShowcase")
        XCTAssertTrue(open.waitForExistence(timeout: 10), app.debugDescription)

        // 示意图被 `accessibilityHidden(true)` 隐藏（内部全是装饰性小字），
        // 只能按坐标点击：按钮正下方即示意图中段。
        let screen = app.windows.firstMatch
        let target = screen.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: open.frame.maxY + 45))
        target.tap()

        // 引导页是 push 出来的，首页仍留在导航栈里（AX 树中可见但不可点），
        // 因此这里只断言目标页出现，不断言首页消失。
        XCTAssertTrue(
            element("guide.next").waitForExistence(timeout: 10),
            "点示意图后未进入小册子引导页。\(app.debugDescription)"
        )
    }

    // MARK: - Helpers

    /// 开了「减弱动态效果」时演示不自动播放、也没有播放键，依赖播放的用例
    /// 断言不到东西，由 ``testReduceMotionShowsStaticStepsWithoutPlayButton`` 接手。
    private func skipIfReduceMotion() throws {
        try XCTSkipIf(
            UIAccessibility.isReduceMotionEnabled,
            "已开启「减弱动态效果」，演示不播放"
        )
    }

    private func openShowcase() {
        let open = element("welcome.bookletShowcase")
        XCTAssertTrue(open.waitForExistence(timeout: 10), app.debugDescription)
        open.tap()
        XCTAssertTrue(
            element("booklet.showcase.close").waitForExistence(timeout: 10),
            "未打开全屏折叠演示。\(app.debugDescription)"
        )
    }

    /// 等待演示画面播到某一步的说明文案。
    private func waitForStageCaption(_ caption: String, timeout: TimeInterval) -> Bool {
        waitForLabel(caption, of: element("booklet.showcase.stage"), timeout: timeout)
    }

    /// 等待播放键变成某个标题（播放中「暂停」、播完「重播」、否则「播放」）。
    private func waitForPlayPauseTitle(_ title: String, timeout: TimeInterval) -> Bool {
        waitForLabel(title, of: element("booklet.showcase.playPause"), timeout: timeout)
    }

    private func waitForLabel(_ label: String, of element: XCUIElement, timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// 断言画面已经定住：隔一段时间再截一次，像素必须完全一致。
    @discardableResult
    private func assertStageHolds(named name: String) -> XCUIScreenshot {
        let stage = element("booklet.showcase.stage")
        let settled = stage.screenshot()
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertEqual(
            settled.pngRepresentation,
            stage.screenshot().pngRepresentation,
            "画面仍在变化——演示没有停在这一步的落定画面上。"
        )
        keep(settled, named: name)
        keep(XCUIScreen.main.screenshot(), named: "\(name)-screen")
        return settled
    }

    private func keep(_ screenshot: XCUIScreenshot, named name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
