#if os(iOS)
import SwiftUI
import UIKit

// MARK: - Full-Screen Fold Showcase

/// 点首页「动效」后铺满全屏的折叠演示。
///
/// 想看动效说明用户想弄清楚「一个 PDF 怎么变成小册子」。演示因此做成可控制的
/// 四步，与首页卡片上的四步一一对应：原 PDF → 转换为 A4 → 双面打印 → 对折装订。
/// 播一遍停在封底上（页序为什么这样排，翻一遍就明白），步骤标签可点、可暂停、
/// 可重播，每一步都配一句说明。原先的循环播放停不下来，且超过一半时间里标签
/// 高亮的是「装订」，用户无从对照。
struct BookletFoldShowcaseView: View {
    let onClose: () -> Void

    @StateObject private var thumbnails = BookletDemoPageThumbnails.shared
    @StateObject private var playback = BookletFoldPlayback()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var didStart = false

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        Spacer(minLength: 12)
                        // 首次布局宽度为 0 时会得到负宽，先夹到合理区间。
                        animatedStage(sceneWidth: min(max(geometry.size.width - 48, 160), 440))
                        // 开了「减弱动态效果」就没有连续动画可播，播放键会变成
                        // 一个点了就违背该设置的按钮；四个步骤标签已经够用。
                        if !reduceMotion {
                            playPauseButton
                                .padding(.top, 18)
                        }
                        Spacer(minLength: 12)
                    }
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background(BookletMobileStyle.canvas.ignoresSafeArea())
            .navigationTitle(BookletLocalization.string("Fold animation"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(BookletLocalization.string("Close"), action: onClose)
                        .accessibilityIdentifier("booklet.showcase.close")
                }
            }
        }
        .tint(BookletMobileStyle.accent)
        .onAppear {
            thumbnails.prepare()
            guard !didStart else { return }
            didStart = true
            playback.reduceMotion = reduceMotion
            playback.start()
        }
    }

    /// 画面、步骤标签与说明都跟着时间走，所以一起放进 TimelineView；
    /// 播放键只依赖播放状态，放在外面，暂停时也能刷新标题。
    private func animatedStage(sceneWidth: CGFloat) -> some View {
        let scale = sceneWidth / BookletFoldScene.designWidth
        return TimelineView(.animation(paused: !playback.isPlaying)) { context in
            let time = playback.time(at: context.date)
            let phase = BookletFoldPhase.at(time)
            VStack(spacing: 0) {
                BookletFoldScene(time: time, images: thumbnails.images, scale: scale)
                    .padding(14)
                    .background(
                        BookletMobileStyle.softAccent,
                        in: RoundedRectangle(cornerRadius: 28, style: .continuous)
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(BookletLocalization.string(phase.captionKey))
                    .accessibilityIdentifier("booklet.showcase.stage")

                stepChips(phase)
                    .padding(.top, 18)

                explanation(phase)
                    .padding(.top, 16)
            }
        }
    }

    /// 四步标签：正在演示哪一步，哪一步就高亮；点一下单独看这一步。
    private func stepChips(_ phase: BookletFoldPhase) -> some View {
        HStack(spacing: 8) {
            ForEach(BookletFoldPhase.allCases) { item in
                let isActive = item == phase
                Button {
                    playback.jump(to: item)
                } label: {
                    HStack(spacing: 5) {
                        Text("\(item.stepNumber)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(isActive ? BookletMobileStyle.accent : .white)
                            .frame(width: 15, height: 15)
                            .background(
                                isActive ? Color.white : BookletMobileStyle.accent.opacity(0.55),
                                in: Circle()
                            )
                        Text(BookletLocalization.string(item.titleKey))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isActive ? Color.white : BookletMobileStyle.accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isActive ? BookletMobileStyle.accent : BookletMobileStyle.accent.opacity(0.12))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("booklet.showcase.step.\(item.stepNumber)")
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .animation(.easeInOut(duration: 0.2), value: phase)
    }

    private func explanation(_ phase: BookletFoldPhase) -> some View {
        VStack(spacing: 8) {
            Text(BookletLocalization.string("How the pages come together"))
                .font(.headline)
            Text(BookletLocalization.string(phase.captionKey))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .animation(.easeInOut(duration: 0.2), value: phase)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: 560)
        .accessibilityIdentifier("booklet.showcase.text")
    }

    private var playPauseButton: some View {
        Button {
            playback.toggle()
        } label: {
            Label(playPauseTitle, systemImage: playPauseIcon)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(BookletMobileStyle.accent.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(BookletMobileStyle.accent)
        .accessibilityIdentifier("booklet.showcase.playPause")
    }

    private var playPauseTitle: String {
        if playback.isPlaying { return BookletLocalization.string("Pause") }
        return BookletLocalization.string(playback.hasFinished ? "Replay" : "Play")
    }

    private var playPauseIcon: String {
        if playback.isPlaying { return "pause.fill" }
        return playback.hasFinished ? "arrow.counterclockwise" : "play.fill"
    }
}

// MARK: - Fold Scene

/// 一个 PDF 变成小册子的全过程，只负责把 `BookletFoldTimeline` 上的某一刻画出来。
///
/// 画面分三段：8 页散页 → 两张 A4（正反两面）→ 4 张纸页的小册子。
/// 场景按 320×250 的设计稿坐标摆位，所有尺寸乘以 `scale`，因此纸页比例与
/// 真实纸张一致，圆角、描边、页码角标同步缩放。
struct BookletFoldScene: View {
    let time: TimeInterval
    let images: [Int: UIImage]
    var scale: CGFloat = 1

    static let designWidth: CGFloat = 320
    static let designHeight: CGFloat = 250

    /// 设计稿尺寸（pt）。
    private enum Design {
        static let pageWidth: CGFloat = 60
        static let pageHeight: CGFloat = 85
        static let sheetPadding: CGFloat = 3
        static let halfWidth: CGFloat = 63
        static let sheetHeight: CGFloat = 91
        static let sheetWidth: CGFloat = 126
        static let gridX: CGFloat = 26.5
        static let gridY: CGFloat = 35.5
        static let gridGap: CGFloat = 9
        static let sheet1X: CGFloat = 24
        static let sheet2X: CGFloat = 170
        static let sheetY: CGFloat = 88
        /// 对折后小册子停在场景中央偏右；翻开时整本左移，摊开的跨页正好居中。
        static let foldedBookX: CGFloat = 97
        static let foldedBookY: CGFloat = 79.5
        static let sheetLabelY: CGFloat = 184
        static let bookLabelY: CGFloat = 196
        static let printerX: CGFloat = 60
        static let printerY: CGFloat = 206
        static let printerWidth: CGFloat = 200
        static let printerHeight: CGFloat = 30
        static let perspective: CGFloat = 0.4
    }

    /// 标签与打印机的出现时刻（秒），与画面节点对齐。
    private enum Cue {
        static let pdfTagIn: TimeInterval = 0.1
        static let pdfTagInEnd: TimeInterval = 0.4
        /// PDF 标签一直留到散页开始飞走：第 1 步的落定画面要靠它说明「这是原 PDF」。
        static let pdfTagOut: TimeInterval = 1.95
        static let pdfTagOutEnd: TimeInterval = 2.2
        static let frontIn: TimeInterval = 3.4
        static let frontInEnd: TimeInterval = 3.8
        static let frontOut: TimeInterval = 4.7
        static let frontOutEnd: TimeInterval = 5.15
        static let backIn: TimeInterval = 5.25
        static let backInEnd: TimeInterval = 5.5
        /// 背面标签必须撑过「双面打印」的落定画面，否则停下的那一刻就没有「背面」二字。
        static let backOut: TimeInterval = BookletFoldTimeline.duplexSettled + 0.05
        static let backOutEnd: TimeInterval = backOut + 0.3
        static let frontAgainIn: TimeInterval = 6.95
        static let allOutEnd: TimeInterval = 7.5
        static let printerInEnd: TimeInterval = 4.9
        static let printerOut: TimeInterval = 7.0
    }

    /// 散页飞向槽位的先后次序（0-based）。
    private static let flyOrder: [Int: Int] = [8: 0, 1: 1, 2: 2, 7: 3, 6: 4, 3: 5, 4: 6, 5: 7]

    /// 印在纸背面的 4 页：落位后淡出，正面留下的是另外 4 页。
    private static let hiddenPages: Set<Int> = [2, 7, 4, 5]

    /// 重排后每页落在哪张纸的哪个槽位（设计稿坐标）。
    private static let slotPositions: [Int: CGPoint] = [
        8: CGPoint(x: Design.sheet1X + Design.sheetPadding, y: Design.sheetY + Design.sheetPadding),
        1: CGPoint(x: Design.sheet1X + Design.halfWidth, y: Design.sheetY + Design.sheetPadding),
        6: CGPoint(x: Design.sheet2X + Design.sheetPadding, y: Design.sheetY + Design.sheetPadding),
        3: CGPoint(x: Design.sheet2X + Design.halfWidth, y: Design.sheetY + Design.sheetPadding),
        2: CGPoint(x: Design.sheet1X + Design.halfWidth, y: Design.sheetY + Design.sheetPadding),
        7: CGPoint(x: Design.sheet1X + Design.sheetPadding, y: Design.sheetY + Design.sheetPadding),
        4: CGPoint(x: Design.sheet2X + Design.halfWidth, y: Design.sheetY + Design.sheetPadding),
        5: CGPoint(x: Design.sheet2X + Design.sheetPadding, y: Design.sheetY + Design.sheetPadding),
    ]

    /// 两张 A4 正反两面的页码：第 1 张正面 [8|1]、背面 [2|7]，第 2 张正面 [6|3]、背面 [4|5]。
    private static let sheetPages: [SheetPages] = [
        SheetPages(frontLeft: 8, frontRight: 1, backLeft: 2, backRight: 7),
        SheetPages(frontLeft: 6, frontRight: 3, backLeft: 4, backRight: 5),
    ]

    private struct SheetPages: Sendable {
        let frontLeft: Int
        let frontRight: Int
        let backLeft: Int
        let backRight: Int
    }

    /// 小册子的 4 张纸页。折到右半后面的是左半的两张，所以 `side` 决定绕哪条边转。
    private static let leaves: [Leaf] = [
        Leaf(id: 0, side: .right, frontPage: 1, backPage: 2, frontInset: 0, backInset: 3),
        Leaf(id: 1, side: .right, frontPage: 3, backPage: 4, frontInset: 0, backInset: 3),
        Leaf(id: 2, side: .left, frontPage: 6, backPage: 5, frontInset: 3, backInset: 0),
        Leaf(id: 3, side: .left, frontPage: 8, backPage: 7, frontInset: 3, backInset: 0),
    ]

    private struct Leaf: Identifiable {
        let id: Int
        let side: Side
        let frontPage: Int
        let backPage: Int
        /// 页面在半张纸里的左边距：贴书脊的一侧不留白。
        let frontInset: CGFloat
        let backInset: CGFloat

        enum Side { case left, right }
    }

    // MARK: - 尺寸

    private var pageWidth: CGFloat { Design.pageWidth * scale }
    private var pageHeight: CGFloat { Design.pageHeight * scale }
    private var halfWidth: CGFloat { Design.halfWidth * scale }
    private var sheetWidth: CGFloat { Design.sheetWidth * scale }
    private var sheetHeight: CGFloat { Design.sheetHeight * scale }
    private var sheetPadding: CGFloat { Design.sheetPadding * scale }

    private var now: TimeInterval { BookletFoldTimeline.clamp(time) }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .topLeading) {
            printer
            // 第 2 张先画：叠到第 1 张后面。
            sheet(1)
            sheet(0)
            ForEach(1...SampleStory.pageCount, id: \.self) { loosePage($0) }
            book
            sheetLabels
            bookLabel
            pdfTag
        }
        .frame(width: Self.designWidth * scale, height: Self.designHeight * scale, alignment: .topLeading)
    }

    // MARK: - 步骤 1 / 2 · 散页

    /// 8 页先在网格里排好，再按重排后的次序飞进两张 A4 的正面槽位。
    private func loosePage(_ page: Int) -> some View {
        let appearStart = BookletFoldTimeline.pageAppearStart(page: page)
        let appear = ease(appearStart, appearStart + BookletFoldTimeline.pageAppearDuration)
        let flyStart = BookletFoldTimeline.flyStart(order: Self.flyOrder[page] ?? 0)
        let fly = ease(flyStart, flyStart + BookletFoldTimeline.flyDuration)
        let hiddenFadeStart = flyStart + BookletFoldTimeline.hiddenFadeDelay
        let hidden = Self.hiddenPages.contains(page)
            ? 1 - seg(hiddenFadeStart, hiddenFadeStart + BookletFoldTimeline.hiddenFadeDuration)
            : 1
        let gone = 1 - seg(BookletFoldTimeline.frontInkEnd, BookletFoldTimeline.loosePagesGoneEnd)
        let grid = Self.gridPosition(page)
        let slot = Self.slotPositions[page] ?? grid

        return pageCell(page)
            .frame(width: pageWidth, height: pageHeight)
            .scaleEffect(0.6 + 0.4 * appear)
            .opacity(appear * hidden * gone)
            .offset(x: lerp(grid.x, slot.x, fly) * scale, y: lerp(grid.y, slot.y, fly) * scale)
            .zIndex(Self.hiddenPages.contains(page) ? 0 : 1)
    }

    private static func gridPosition(_ page: Int) -> CGPoint {
        let index = page - 1
        return CGPoint(
            x: Design.gridX + CGFloat(index % 4) * (Design.pageWidth + Design.gridGap),
            y: Design.gridY + CGFloat(index / 4) * (Design.pageHeight + Design.gridGap)
        )
    }

    // MARK: - 步骤 2 / 3 · 两张 A4

    private func sheet(_ index: Int) -> some View {
        let appear = ease(BookletFoldTimeline.imposeStart, BookletFoldTimeline.sheetsAppearEnd)
        let merge = ease(BookletFoldTimeline.bindStart, BookletFoldTimeline.mergeEnd)
        let toBackStart = BookletFoldTimeline.flipToBackStart + Double(index) * BookletFoldTimeline.flipStagger
        let toFrontStart = BookletFoldTimeline.flipToFrontStart + Double(index) * BookletFoldTimeline.flipStagger
        let toBack = ease(toBackStart, toBackStart + BookletFoldTimeline.flipDuration)
        let toFront = ease(toFrontStart, toFrontStart + BookletFoldTimeline.flipDuration)
        let angle = 180 * (toBack + toFront)
        let showsFront = cos(angle * .pi / 180) > 0
        let pages = Self.sheetPages[index]
        let x = index == 0 ? Design.sheet1X : lerp(Design.sheet2X, Design.sheet1X, merge)

        return ZStack(alignment: .topLeading) {
            sheetFace(left: pages.frontLeft, right: pages.frontRight, front: true, index: index)
                .opacity(showsFront ? appear : 0)
            sheetFace(left: pages.backLeft, right: pages.backRight, front: false, index: index)
                .scaleEffect(x: -1, y: 1)
                .opacity(showsFront ? 0 : appear)
        }
        .frame(width: sheetWidth, height: sheetHeight, alignment: .topLeading)
        .rotation3DEffect(
            .degrees(angle),
            axis: (x: 0, y: 1, z: 0),
            anchor: .center,
            perspective: Design.perspective
        )
        .offset(x: x * scale, y: Design.sheetY * scale)
        .opacity(now < BookletFoldTimeline.mergeEnd ? 1 : 0)
    }

    /// 一张 A4 的一个面：两个槽位（虚线框 + 页面）与中线。
    private func sheetFace(left: Int, right: Int, front: Bool, index: Int) -> some View {
        let ink: Double
        if front {
            ink = seg(BookletFoldTimeline.frontInkStart, BookletFoldTimeline.frontInkEnd)
        } else {
            let start = BookletFoldTimeline.flipToBackStart
                + Double(index) * BookletFoldTimeline.flipStagger
                + BookletFoldTimeline.backInkDelay
            ink = seg(start, start + BookletFoldTimeline.backInkDuration)
        }

        return ZStack(alignment: .topLeading) {
            sheetPaper
            slot(page: left, ink: ink, hint: front ? hintOpacity(left) : 1)
                .offset(x: sheetPadding, y: sheetPadding)
            slot(page: right, ink: ink, hint: front ? hintOpacity(right) : 1)
                .offset(x: halfWidth, y: sheetPadding)
            centerSeam
        }
        .frame(width: sheetWidth, height: sheetHeight, alignment: .topLeading)
    }

    /// 空槽位的虚线框：对应的页落位时消失。
    private func hintOpacity(_ page: Int) -> Double {
        let start = BookletFoldTimeline.flyStart(order: Self.flyOrder[page] ?? 0)
            + BookletFoldTimeline.hintFadeDelay
        return 1 - seg(start, start + BookletFoldTimeline.hintFadeDuration)
    }

    private func slot(page: Int, ink: Double, hint: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2.5 * scale, style: .continuous)
                .strokeBorder(
                    BookletMobileStyle.accent.opacity(0.35),
                    style: StrokeStyle(lineWidth: scale, dash: [2.5 * scale, 2 * scale])
                )
                .overlay {
                    Text("\(page)")
                        .font(.system(size: 9 * scale, weight: .bold))
                        .foregroundStyle(BookletMobileStyle.accent.opacity(0.38))
                }
                .opacity(hint)

            pageCell(page, shadow: false)
                .opacity(ink)
        }
        .frame(width: pageWidth, height: pageHeight)
    }

    private var sheetPaper: some View {
        RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
            .fill(Color.white)
            .overlay {
                RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.7 * scale)
            }
            .frame(width: sheetWidth, height: sheetHeight)
            .shadow(color: .black.opacity(0.12), radius: 1.6 * scale, y: 0.8 * scale)
    }

    /// 中线：告诉用户「这张纸要沿这里对折」。
    private var centerSeam: some View {
        Path { path in
            path.move(to: CGPoint(x: sheetWidth / 2, y: 4 * scale))
            path.addLine(to: CGPoint(x: sheetWidth / 2, y: sheetHeight - 4 * scale))
        }
        .stroke(
            BookletMobileStyle.accent.opacity(0.55),
            style: StrokeStyle(lineWidth: 1.2 * scale, dash: [3 * scale, 2.5 * scale])
        )
        .frame(width: sheetWidth, height: sheetHeight)
    }

    private var sheetLabels: some View {
        let front = seg(Cue.frontIn, Cue.frontInEnd) * (1 - seg(Cue.frontOut, Cue.frontOutEnd))
            + seg(Cue.frontAgainIn, BookletFoldTimeline.bindStart)
            * (1 - seg(BookletFoldTimeline.bindStart, Cue.allOutEnd))
        let back = seg(Cue.backIn, Cue.backInEnd) * (1 - seg(Cue.backOut, Cue.backOutEnd))

        return ZStack(alignment: .topLeading) {
            ForEach(0..<2, id: \.self) { index in
                ZStack {
                    Text(BookletLocalization.string("Sheet %lld · front", index + 1))
                        .opacity(front)
                    Text(BookletLocalization.string("Sheet %lld · back", index + 1))
                        .foregroundStyle(BookletMobileStyle.accent)
                        .opacity(back)
                }
                .font(.system(size: 9 * scale, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: sheetWidth)
                .offset(
                    x: (index == 0 ? Design.sheet1X : Design.sheet2X) * scale,
                    y: Design.sheetLabelY * scale
                )
            }
        }
    }

    private var pdfTag: some View {
        Text("PDF")
            .font(.system(size: 8 * scale, weight: .bold))
            .tracking(0.4 * scale)
            .foregroundStyle(.white)
            .padding(.horizontal, 6 * scale)
            .frame(height: 15 * scale)
            .background(
                BookletMobileStyle.paperInk,
                in: RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
            )
            .offset(x: 26 * scale, y: 10 * scale)
            .opacity(seg(Cue.pdfTagIn, Cue.pdfTagInEnd) * (1 - seg(Cue.pdfTagOut, Cue.pdfTagOutEnd)))
    }

    // MARK: - 步骤 3 · 打印机

    /// 打印机只在「双面打印」这一步出现，「转换为 A4」时不出现。
    private var printer: some View {
        RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [deviceFillTop, deviceFillBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 2.5 * scale, style: .continuous)
                    .fill(deviceSlot)
                    .frame(height: 5 * scale)
                    .padding(.horizontal, 16 * scale)
                    .padding(.top, 5 * scale)
            }
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(BookletMobileStyle.accent)
                    .frame(width: 5 * scale, height: 5 * scale)
                    .padding(.trailing, 12 * scale)
                    .padding(.top, 15 * scale)
                    .opacity(0.35 + 0.65 * abs(sin(now * 7)))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                    .strokeBorder(deviceEdge, lineWidth: 0.7 * scale)
            }
            .frame(width: Design.printerWidth * scale, height: Design.printerHeight * scale)
            .shadow(color: .black.opacity(0.14), radius: 3 * scale, y: scale)
            .offset(x: Design.printerX * scale, y: Design.printerY * scale)
            .opacity(
                seg(BookletFoldTimeline.duplexStart, Cue.printerInEnd)
                    * (1 - seg(Cue.printerOut, BookletFoldTimeline.bindStart))
            )
    }

    // MARK: - 步骤 4 · 小册子

    /// 两张纸叠起来 → 对折 → 装订 → 从封面一路翻到封底。
    private var book: some View {
        let fold = ease(BookletFoldTimeline.foldStart, BookletFoldTimeline.foldEnd)
        let turns = Self.leaves.map { leaf -> Double in
            let range = BookletFoldTimeline.turnRange(leaf.id)
            return ease(range.lowerBound, range.upperBound)
        }
        let bookScale = CGFloat(1 + 0.3 * fold)
        // 合上时小册子占右半；翻开后跨页居中；全部翻完只剩封底，重新居中。
        var left = lerp(Design.sheet1X, Design.foldedBookX - Design.halfWidth / 2 * bookScale, fold)
        left = lerp(left, Design.foldedBookX, turns[0])
        left = lerp(left, Design.foldedBookX + Design.halfWidth / 2 * bookScale, turns[3])
        let top = lerp(Design.sheetY, Design.foldedBookY, fold)

        return ZStack(alignment: .topLeading) {
            ForEach(Self.leaves) { leaf in
                leafView(leaf, fold: fold, turn: turns[leaf.id])
            }
            centerSeam
                .opacity(1 - seg(BookletFoldTimeline.foldStart, BookletFoldTimeline.foldStart + 0.2))
            staples
        }
        .frame(width: sheetWidth, height: sheetHeight, alignment: .topLeading)
        .scaleEffect(bookScale)
        .offset(x: left * scale, y: top * scale)
        .opacity(now >= BookletFoldTimeline.mergeEnd ? 1 : 0)
    }

    private func leafView(_ leaf: Leaf, fold: Double, turn: Double) -> some View {
        // 左半的两张绕书脊向右折到右半后面，右半的两张翻页时绕书脊向左翻。
        let angle = -180 * ((leaf.side == .left ? fold : 0) + turn)
        let showsFront = cos(angle * .pi / 180) > 0

        return ZStack(alignment: .topLeading) {
            leafFace(page: leaf.frontPage, inset: leaf.frontInset, spineOnLeading: leaf.side == .right)
                .opacity(showsFront ? 1 : 0)
            leafFace(page: leaf.backPage, inset: leaf.backInset, spineOnLeading: leaf.side == .left)
                .scaleEffect(x: -1, y: 1)
                .opacity(showsFront ? 0 : 1)
        }
        .frame(width: halfWidth, height: sheetHeight, alignment: .topLeading)
        .rotation3DEffect(
            .degrees(angle),
            axis: (x: 0, y: 1, z: 0),
            anchor: leaf.side == .right ? .leading : .trailing,
            perspective: Design.perspective
        )
        .offset(x: (leaf.side == .right ? Design.halfWidth : 0) * scale, y: 0)
        .zIndex(leafZIndex(leaf, fold: fold, turn: turn))
    }

    /// 半张纸的一个面：纸 + 页面。
    private func leafFace(page: Int, inset: CGFloat, spineOnLeading: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            leafPaper(spineOnLeading: spineOnLeading)
            pageCell(page, shadow: false)
                .frame(width: pageWidth, height: pageHeight)
                .offset(x: inset * scale, y: sheetPadding)
        }
        .frame(width: halfWidth, height: sheetHeight, alignment: .topLeading)
    }

    /// 书脊侧不出边线、也不圆角：摊开时两页要连成一张跨页。
    private func leafPaper(spineOnLeading: Bool) -> some View {
        let radius = 3 * scale
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: spineOnLeading ? 0 : radius,
            bottomLeadingRadius: spineOnLeading ? 0 : radius,
            bottomTrailingRadius: spineOnLeading ? radius : 0,
            topTrailingRadius: spineOnLeading ? 0 : radius,
            style: .continuous
        )
        return shape
            .fill(Color.white)
            .overlay {
                shape.strokeBorder(Color.black.opacity(0.16), lineWidth: 0.7 * scale)
            }
            .overlay(alignment: spineOnLeading ? .leading : .trailing) {
                Color.white.frame(width: 1.2 * scale)
            }
            .frame(width: halfWidth, height: sheetHeight)
            .shadow(color: .black.opacity(0.12), radius: 1.6 * scale, y: 0.8 * scale)
    }

    /// SwiftUI 没有真正的 3D 排序，用 zIndex 模拟纸页的上下关系：
    /// 还在右边时自上而下 A>B>C>D；翻到左边后自上而下 D>C>B>A。
    /// 正在翻的那张必须盖在两叠纸之上，否则会被下面那张切掉。
    private func leafZIndex(_ leaf: Leaf, fold: Double, turn: Double) -> Double {
        if turn > 0 && turn < 1 { return 10 }
        switch leaf.id {
        case 0: return lerp(0, -6, turn)
        case 1: return lerp(-2, -4, turn)
        case 2: return lerp(-2 - 2 * fold, -2, turn)
        default: return lerp(-6 * fold, 0, turn)
        }
    }
    private var staples: some View {
        let progress = seg(BookletFoldTimeline.stapleStart, BookletFoldTimeline.stapleEnd)
        return ZStack(alignment: .topLeading) {
            stapleBar
                .frame(width: 2.8 * scale, height: 12 * scale)
                .offset(x: (Design.halfWidth - 1.4) * scale, y: 20 * scale)
            stapleBar
                .frame(width: 2.8 * scale, height: 12 * scale)
                .offset(x: (Design.halfWidth - 1.4) * scale, y: 59 * scale)
        }
        .frame(width: sheetWidth, height: sheetHeight, alignment: .topLeading)
        .opacity(progress)
        .zIndex(5)
    }

    private var stapleBar: some View {
        RoundedRectangle(cornerRadius: 1.2 * scale, style: .continuous)
            .fill(Color(white: 0.56))
            .shadow(color: .black.opacity(0.25), radius: scale, y: 0.5 * scale)
    }

    /// 翻到哪一跨页，标签就写哪一页。
    private var bookLabel: some View {
        Text(spreadLabel)
            .font(.system(size: 9 * scale, weight: .semibold))
            .foregroundStyle(BookletMobileStyle.accent)
            .frame(width: Self.designWidth * scale)
            .offset(x: 0, y: Design.bookLabelY * scale)
            .opacity(
                seg(
                    BookletFoldTimeline.stapleStart + 0.15,
                    BookletFoldTimeline.stapleEnd + 0.2
                )
            )
    }

    private var spreadLabel: String {
        for index in stride(from: Self.leaves.count - 1, through: 0, by: -1) {
            let start = BookletFoldTimeline.turnRange(index).lowerBound + 0.3
            guard now >= start else { continue }
            if index == Self.leaves.count - 1 {
                return BookletLocalization.string("Page %lld · back cover", SampleStory.pageCount)
            }
            return BookletLocalization.string("Pages %lld–%lld", index * 2 + 2, index * 2 + 3)
        }
        return BookletLocalization.string("Booklet · cover")
    }

    // MARK: - 纸页

    private func pageCell(_ page: Int, shadow: Bool = true) -> some View {
        ZStack {
            Color.white
            if let image = images[page] {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 2.5 * scale, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 2.5 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.6 * scale)
        }
        .overlay(alignment: .bottomTrailing) {
            PageNumberChip(number: page, scale: scale)
                .padding(2 * scale)
        }
        .shadow(color: .black.opacity(shadow ? 0.12 : 0), radius: 2 * scale, y: scale)
    }

    // MARK: - 时间与插值

    /// 线性进度：0 起步，到 `end` 封顶。
    private func seg(_ start: TimeInterval, _ end: TimeInterval) -> Double {
        guard end > start else { return now >= end ? 1 : 0 }
        return min(max((now - start) / (end - start), 0), 1)
    }

    /// 与原型一致的 easeInOutCubic。
    private func ease(_ start: TimeInterval, _ end: TimeInterval) -> Double {
        let progress = seg(start, end)
        return progress < 0.5
            ? 4 * progress * progress * progress
            : 1 - pow(-2 * progress + 2, 3) / 2
    }

    private func lerp(_ from: CGFloat, _ to: CGFloat, _ progress: Double) -> CGFloat {
        from + (to - from) * CGFloat(progress)
    }

    private func lerp(_ from: Double, _ to: Double, _ progress: Double) -> Double {
        from + (to - from) * progress
    }

    // MARK: - 设备配色

    private var deviceFillTop: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(white: 0.28, alpha: 1)
                : UIColor(red: 0.914, green: 0.914, blue: 0.925, alpha: 1)
        })
    }

    private var deviceFillBottom: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(white: 0.2, alpha: 1)
                : UIColor(red: 0.824, green: 0.824, blue: 0.847, alpha: 1)
        })
    }

    private var deviceSlot: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(white: 0.42, alpha: 1)
                : UIColor(white: 0.56, alpha: 1)
        })
    }

    private var deviceEdge: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.14)
                : UIColor.black.withAlphaComponent(0.14)
        })
    }
}
#endif
