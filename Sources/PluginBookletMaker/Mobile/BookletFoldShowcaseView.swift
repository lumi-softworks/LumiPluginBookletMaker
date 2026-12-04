#if os(iOS)
import SwiftUI
import UIKit

// MARK: - Full-Screen Fold Showcase

/// 点首页「动效」后铺满全屏的折叠演示。
///
/// 想看动效说明用户想弄清楚「一张 A4 怎么变成一本小册子」。演示因此
/// 做成可控制的四步：播一遍停在 2/7 跨页上（页序为什么这样排，一眼可见），
/// 步骤标签可点、可暂停、可重播，每一步都配一句说明。原先的循环播放
/// 停不下来，且超过一半时间里标签高亮的是「装订」，用户无从对照。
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
                        animatedStage(sheetWidth: min(max(geometry.size.width - 72, 120), 440))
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
    private func animatedStage(sheetWidth: CGFloat) -> some View {
        let pageHeight = sheetWidth * 210 / 297
        return TimelineView(.animation(paused: !playback.isPlaying)) { context in
            let time = playback.time(at: context.date)
            let phase = BookletFoldPhase.at(time)
            VStack(spacing: 0) {
                BookletFoldScene(
                    time: time,
                    images: thumbnails.images,
                    pageHeight: pageHeight
                )
                .frame(width: sheetWidth + 40, height: pageHeight + 48)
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

/// A4 张沿中线折成小册子的动效。
///
/// 时间轴由 `BookletFoldTimeline` 给出，画面只负责把某个时刻画出来：
/// 印刷 → 翻折 → 装订 → 翻开封面露出 2/7 跨页。所有尺寸都由 `pageHeight`
/// 推导，细节（圆角、纸厚、页码角标）按 `scale` 同步缩放。
struct BookletFoldScene: View {
    let time: TimeInterval
    let images: [Int: UIImage]
    var pageHeight: CGFloat = 128

    private var scale: CGFloat { pageHeight / 128 }
    private var pageWidth: CGFloat { pageHeight * DemoStoryStyle.pageAspectRatio }
    private var sheetWidth: CGFloat { pageHeight * 297 / 210 }
    private var sheetPadding: CGFloat { 4.5 * scale }
    /// 动效里两页紧贴（不留中缝）：翻过去的一页要正好盖住另一页。
    private var cellWidth: CGFloat { (sheetWidth - sheetPadding * 2) / 2 }
    private var cellHeight: CGFloat { pageHeight - sheetPadding * 2 }
    /// 纸张四周留一点空间给 3D 旋转时的透视投影。
    private var sceneWidth: CGFloat { sheetWidth + 7 * scale }
    private var sceneHeight: CGFloat { pageHeight + 10 * scale }

    private var foldAngle: Double {
        179 * ramp(BookletFoldTimeline.foldStart, BookletFoldTimeline.foldEnd)
    }

    private var sheetOpacity: Double {
        1 - ramp(BookletFoldTimeline.morphStart, BookletFoldTimeline.morphEnd)
    }

    private var sheetScale: Double {
        1 - 0.08 * ramp(BookletFoldTimeline.morphStart, BookletFoldTimeline.morphEnd)
    }

    /// 成品先居中展示；翻开的过程中整本向右漂半页，让摊开的跨页正好居中。
    private var bookDrift: CGFloat {
        pageWidth / 2 * ramp(BookletFoldTimeline.openStart, BookletFoldTimeline.openEnd)
    }

    private var bookOpacity: Double {
        ramp(BookletFoldTimeline.morphEnd - 0.05, BookletFoldTimeline.morphEnd + 0.22)
    }

    private var bookScale: Double {
        0.94 + 0.06 * ramp(BookletFoldTimeline.morphEnd - 0.05, BookletFoldTimeline.morphEnd + 0.22)
    }

    /// 订书钉从细到实地「咬」进书脊；两针错开一点，像真的按了两下。
    private func stapleBar(start: TimeInterval, end: TimeInterval) -> some View {
        let progress = ramp(start, end)
        return Capsule(style: .continuous)
            .fill(Color(white: 0.45))
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.45), lineWidth: 0.4 * scale)
            }
            .frame(width: 2.6 * scale, height: 9 * scale)
            .scaleEffect(0.55 + 0.45 * progress)
            .opacity(progress)
            .shadow(color: .black.opacity(0.22), radius: 0.5 * scale, y: 0.4 * scale)
    }

    /// 封面先微微掀起，再绕书脊（两张纸接缝处）向左翻 180°，
    /// 露出背面的页 2。
    private var coverOpenAngle: Double {
        let lift = ramp(BookletFoldTimeline.openStart, BookletFoldTimeline.openStart + 0.5)
        let swing = ramp(BookletFoldTimeline.openStart + 0.5, BookletFoldTimeline.openEnd)
        return 9 * lift + 169 * swing
    }

    private var pageTwoChipOpacity: Double {
        ramp(BookletFoldTimeline.openEnd - 0.15, BookletFoldTimeline.settleEnd - 0.05)
    }

    var body: some View {
        ZStack {
            sheet
                .opacity(sheetOpacity)
                .scaleEffect(sheetScale)

            bookAssembly
                .offset(x: bookDrift)
        }
        .frame(width: sceneWidth, height: sceneHeight)
    }

    private var bookAssembly: some View {
        ZStack {
            paperStack
                .opacity(bookOpacity)
                .scaleEffect(bookScale)

            // 翻开封面后露出的右页（页 7）；闭合时被封面完全盖住。
            pageCell(page: 7)
                .frame(width: pageWidth, height: pageHeight)
                .opacity(bookOpacity)

            cover
                .frame(width: pageWidth, height: pageHeight)
                .rotation3DEffect(
                    .degrees(-coverOpenAngle),
                    axis: (x: 0, y: 1, z: 0),
                    anchor: .leading,
                    perspective: 0.4
                )
                .opacity(bookOpacity)
                .scaleEffect(bookScale)

            // 页 2 是封面纸背，自带角标会被镜像，等翻开落定后再叠一个正的。
            PageNumberChip(number: 2, scale: scale)
                .padding(2 * scale)
                .frame(width: pageWidth, height: pageHeight, alignment: .bottomLeading)
                .offset(x: -pageWidth)
                .opacity(pageTwoChipOpacity)

            staples
                .offset(x: -pageWidth / 2)
        }
    }

    /// 印刷阶段先铺一整张 A4 纸并画出中线，让「这是一张纸、要沿中线对折」
    /// 先被看见；折叠开始后淡出，避免右侧留下一块空白纸面让人以为
    /// 还有一页没翻过去。
    private var sheet: some View {
        ZStack(alignment: .topLeading) {
            sheetPaper

            pageCell(page: 8, ink: leftInk)
                .frame(width: cellWidth, height: cellHeight)
                .offset(x: sheetPadding, y: sheetPadding)

            foldableCell
                .frame(width: cellWidth, height: cellHeight)
                .rotation3DEffect(
                    .degrees(-foldAngle),
                    axis: (x: 0, y: 1, z: 0),
                    anchor: .leading,
                    perspective: 0.4
                )
                .offset(x: sheetPadding + cellWidth, y: sheetPadding)

            // 中线要压在两页之上才看得见；翻折一开始就快速淡出，避免跟着
            // 正在旋转的纸页一起「浮」在空中。
            centerFoldLine
                .frame(width: sheetWidth, height: pageHeight)
                .opacity(foldLineOpacity)
        }
        // 两个子视图都只有半张纸宽（另一半靠 offset 摆位），
        // 用 leading 对齐才是从纸张左边开始铺，否则整张纸会被右移半格。
        .frame(width: sheetWidth, height: pageHeight, alignment: .topLeading)
    }

    private var sheetPaper: some View {
        RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
            .fill(Color.white)
            .frame(width: sheetWidth, height: pageHeight)
            .overlay {
                RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.8 * scale)
            }
            .shadow(color: .black.opacity(0.12), radius: 2 * scale, y: scale)
            .opacity(sheetPaperOpacity)
    }

    private var sheetPaperOpacity: Double {
        1 - ramp(BookletFoldTimeline.foldStart, BookletFoldTimeline.foldStart + 0.35)
    }

    private var foldLineOpacity: Double {
        1 - ramp(BookletFoldTimeline.foldStart, BookletFoldTimeline.foldStart + 0.18)
    }

    private var centerFoldLine: some View {
        GeometryReader { geometry in
            Path { path in
                path.move(to: CGPoint(x: geometry.size.width / 2, y: 5 * scale))
                path.addLine(
                    to: CGPoint(
                        x: geometry.size.width / 2,
                        y: geometry.size.height - 5 * scale
                    )
                )
            }
            .stroke(
                BookletMobileStyle.accent.opacity(0.75),
                style: StrokeStyle(lineWidth: 1.2 * scale, dash: [3 * scale, 2.5 * scale])
            )
        }
    }

    /// 两页先后印到纸上，避免开场一秒多的空白等待。
    private var leftInk: Double { ramp(0.2, 0.75) }
    private var rightInk: Double { ramp(0.55, 1.1) }

    private var foldableCell: some View {
        ZStack {
            pageCell(page: 1, ink: rightInk)
                .opacity(foldAngle < 90 ? 1 : 0)
            // 页 1 的纸背是页 2（A4 背面右半幅），翻过去后正好朝上。
            // 3D 旋转会把背面镜像显示，这里先水平翻转抵消。
            backFace(page: 2)
                .scaleEffect(x: -1, y: 1)
                .opacity(foldAngle < 90 ? 0 : 1)
        }
        .shadow(color: .black.opacity(0.16), radius: 1.4 * scale, y: 0.7 * scale)
    }

    /// 成品书脊侧的纸堆厚度，翻开后成为右页下方的叠纸边。
    private var paperStack: some View {
        ZStack {
            paperLayer.offset(x: 2.4 * scale, y: 1.6 * scale)
            paperLayer.offset(x: 1.2 * scale, y: 0.8 * scale)
        }
    }

    private var paperLayer: some View {
        RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
            .fill(Color.white)
            .frame(width: pageWidth, height: pageHeight)
            .overlay {
                RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.12), lineWidth: 0.8 * scale)
            }
    }

    private var cover: some View {
        ZStack {
            pageCell(page: 1)
                .opacity(coverOpenAngle < 90 ? 1 : 0)
            backFace(page: 2)
                .scaleEffect(x: -1, y: 1)
                .opacity(coverOpenAngle < 90 ? 0 : 1)
        }
        .shadow(color: .black.opacity(0.14), radius: 2.6 * scale, y: 1.3 * scale)
    }

    private var staples: some View {
        let start = BookletFoldTimeline.stapleStart
        let end = BookletFoldTimeline.stapleEnd
        return VStack(spacing: pageHeight * 0.5) {
            stapleBar(start: start, end: start + (end - start) * 0.55)
            stapleBar(start: start + (end - start) * 0.45, end: end)
        }
    }

    /// `ink` 让印刷阶段的纸页内容淡入：纸本身已经在 `sheetPaper` 上，
    /// 这里淡入的是墨迹、描边与页码角标。
    private func pageCell(page: Int, ink: Double = 1) -> some View {
        ZStack {
            Color.white
            if let image = images[page] {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3 * scale, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.8 * scale)
        }
        .overlay(alignment: .bottomTrailing) {
            PageNumberChip(number: page, scale: scale)
                .padding(2 * scale)
        }
        .shadow(color: .black.opacity(0.12), radius: 2 * scale, y: scale)
        .opacity(ink)
    }

    /// 纸背不带页码角标——翻面后角标会被镜像。
    private func backFace(page: Int) -> some View {
        ZStack {
            Color.white
            if let image = images[page] {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3 * scale, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.8 * scale)
        }
    }

    private func ramp(_ start: TimeInterval, _ end: TimeInterval) -> Double {
        let now = BookletFoldTimeline.clamp(time)
        guard end > start else { return now >= end ? 1 : 0 }
        let progress = min(max((now - start) / (end - start), 0), 1)
        return progress * progress * (3 - 2 * progress)
    }
}
#endif
