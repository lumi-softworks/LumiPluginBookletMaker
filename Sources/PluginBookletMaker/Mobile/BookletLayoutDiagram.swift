#if os(iOS)
import BookletMakerCore
import SwiftUI

/// 版式效果图：左边是 8 页示例印出来的纸面，右边是折好的成品。
///
/// 固定用 8 页示例而不是用户当前文档——这一步要回答的是「三种版式各自
/// 是什么效果」，示例页数固定才能把差别讲清楚；用户自己文档的真实结果
/// 由下一步的拼版预览负责。纸页用内置示例绘本的真实页面加页码角标，
/// 与首页卡片的画法一致。
struct BookletLayoutDiagram: View {
    let layout: LayoutMode
    var signaturePageCount: Int = 4

    @StateObject private var thumbnails = BookletDemoPageThumbnails.shared

    /// 示例页数：8 页刚好让三种版式的差别一目了然。
    private static let samplePageCount = 8

    private enum Design {
        static let cellHeight: CGFloat = 52
        static var cellWidth: CGFloat { cellHeight * DemoStoryStyle.pageAspectRatio }
        static let cellSpacing: CGFloat = 2
        static let sheetPadding: CGFloat = 3
        static let columnSpacing: CGFloat = 8
        static let rowSpacing: CGFloat = 6
        static let labelSpacing: CGFloat = 3
        static let arrowSpacing: CGFloat = 10
        /// 成品小册子比纸面上的单页大一圈，折叠结果才看得清。
        static let resultScale: CGFloat = 1.15
        static var sheetWidth: CGFloat {
            cellWidth * 2 + cellSpacing + sheetPadding * 2
        }
    }

    private var sampleSettings: BookletSettings {
        BookletSettings(
            layout: layout,
            signaturePageCount: signaturePageCount,
            padBlankPage: false,
            addCutMarks: false
        )
    }

    /// 示例文档印出来的全部物理纸。
    private var sheets: [PhysicalSheet] {
        BookletLayoutEngine.buildPhysicalSheets(
            inputPageCount: Self.samplePageCount,
            settings: sampleSettings
        )
    }

    /// 画出来的打印面：分册版式只画第一册，否则后面的册子只是重复。
    private var drawnSides: [OutputSheet] {
        let sides = sheets.flatMap(\.outputSides)
        guard layout == .signatureFold, let first = sheets.first else { return sides }
        return sides.filter { $0.signatureIndex == first.signatureIndex }
    }

    private var signatureCount: Int {
        BookletLayoutEngine.signatureCount(
            inputPageCount: Self.samplePageCount,
            pagesPerSignature: signaturePageCount
        )
    }

    var body: some View {
        HStack(spacing: Design.arrowSpacing) {
            sheetsGrid
            Image(systemName: "arrow.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(BookletMobileStyle.accent.opacity(0.5))
            result
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { thumbnails.prepare() }
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(true)
    }

    // MARK: - Sheets

    private var sheetsGrid: some View {
        VStack(alignment: .leading, spacing: Design.rowSpacing) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(alignment: .top, spacing: Design.columnSpacing) {
                    ForEach(rows[rowIndex], id: \.index) { side in
                        miniSheet(side)
                    }
                }
            }
        }
    }

    /// 每行两张纸面：4 个面排成 2×2，再多就挤不下了。
    private var rows: [[OutputSheet]] {
        stride(from: 0, to: drawnSides.count, by: 2).map { start in
            Array(drawnSides[start ..< min(start + 2, drawnSides.count)])
        }
    }

    private func miniSheet(_ side: OutputSheet) -> some View {
        VStack(spacing: Design.labelSpacing) {
            sheetPaper(side)

            Text(side.side == .front
                 ? BookletLocalization.string("Front")
                 : BookletLocalization.string("Back"))
                .font(.system(size: 8.5, weight: .medium))
                .foregroundStyle(.secondary)
                // 标签必须与纸面同宽且不折行：纸面是固定尺寸，标签若按剩余宽度
                // 排版，第二列会被压到不足一个单词的宽度而折成「Bac / k」。
                .frame(width: Design.sheetWidth)
                .lineLimit(1)
        }
    }

    /// 一张印好的纸面：两页并排，白纸加细边与投影。
    private func sheetPaper(_ side: OutputSheet) -> some View {
        HStack(spacing: Design.cellSpacing) {
            pageCell(side.leftPage)
            pageCell(side.rightPage)
        }
        .padding(Design.sheetPadding)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .strokeBorder(Color.black.opacity(0.14), lineWidth: 0.6)
        }
        .shadow(color: .black.opacity(0.1), radius: 1.2, y: 0.6)
    }

    private func pageCell(_ page: Int) -> some View {
        ZStack {
            Color.white
            if page > 0, let image = thumbnails.images[page] {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: Design.cellWidth, height: Design.cellHeight)
        .clipShape(RoundedRectangle(cornerRadius: 1.5, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .strokeBorder(Color.black.opacity(0.16), lineWidth: 0.5)
        }
        .overlay(alignment: .bottomTrailing) {
            if page > 0 {
                PageNumberChip(number: page, scale: 0.95)
                    .padding(1)
            }
        }
    }

    // MARK: - Result

    @ViewBuilder
    private var result: some View {
        switch layout {
        case .bookletFold:
            finishedBooklet
        case .signatureFold:
            ZStack(alignment: .topLeading) {
                ForEach(0 ..< max(signatureCount, 1), id: \.self) { index in
                    finishedBooklet
                        .offset(x: CGFloat(index) * 4, y: CGFloat(index) * 5)
                }
            }
            .padding(.trailing, CGFloat(max(signatureCount - 1, 0)) * 4)
            .padding(.bottom, CGFloat(max(signatureCount - 1, 0)) * 5)
        case .simplePair:
            ZStack(alignment: .topLeading) {
                ForEach(sheets.indices, id: \.self) { index in
                    sheetPaper(sheets[index].front)
                        .offset(x: CGFloat(index) * 2.5, y: CGFloat(index) * 3)
                }
            }
            .padding(.trailing, CGFloat(max(sheets.count - 1, 0)) * 2.5)
            .padding(.bottom, CGFloat(max(sheets.count - 1, 0)) * 3)
        }
    }

    private var finishedBooklet: some View {
        MiniFinishedBooklet(
            image: thumbnails.images[1],
            pageWidth: Design.cellWidth * Design.resultScale,
            pageHeight: Design.cellHeight * Design.resultScale,
            scale: 0.85
        )
    }
}
#endif
