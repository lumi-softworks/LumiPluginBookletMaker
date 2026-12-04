import Foundation

// MARK: - Fold Showcase Timeline

/// 折叠演示的时间轴。
///
/// 演示与首页卡片上的四步一一对应：原 PDF → 转换为 A4 → 双面打印 → 对折装订。
/// 步骤边界就是画面上真正发生切换的时刻，标签与画面因此不会各说各话。
/// 时间单位为秒；演示只播一遍并停在结尾，不循环。
enum BookletFoldTimeline {

    // MARK: 步骤 1 · 原 PDF

    /// 8 页依次出现在 4×2 网格里。
    static let firstPageAppearStart: TimeInterval = 0.12
    static let pageAppearStagger: TimeInterval = 0.13
    static let pageAppearDuration: TimeInterval = 0.36

    // MARK: 步骤 2 · 转换为 A4

    /// 两张空白 A4 淡入，8 页按重排后的次序飞进正面槽位。
    static let imposeStart: TimeInterval = 1.8
    static let sheetsAppearEnd: TimeInterval = 2.15
    static let firstFlyStart: TimeInterval = 2.1
    static let flyStagger: TimeInterval = 0.2
    static let flyDuration: TimeInterval = 0.7

    /// 落在背面的 4 页在落位时淡出——它们印在纸的另一面。
    static let hiddenFadeDelay: TimeInterval = 0.3
    static let hiddenFadeDuration: TimeInterval = 0.4

    /// 空槽位的虚线框在对应的页落位时消失。
    static let hintFadeDelay: TimeInterval = 0.4
    static let hintFadeDuration: TimeInterval = 0.3

    /// 翻面之前，纸张正面换成自己的墨迹，散页同时淡出。
    static let frontInkStart: TimeInterval = 4.42
    static let frontInkEnd: TimeInterval = 4.6
    static let loosePagesGoneEnd: TimeInterval = 4.85

    // MARK: 步骤 3 · 双面打印

    static let duplexStart: TimeInterval = 4.6
    static let flipToBackStart: TimeInterval = 4.7
    static let flipToFrontStart: TimeInterval = 6.2
    static let flipStagger: TimeInterval = 0.15
    static let flipDuration: TimeInterval = 0.7
    static let backInkDelay: TimeInterval = 0.05
    static let backInkDuration: TimeInterval = 0.6

    /// 「双面打印」的落定时刻：两张纸都已翻到背面、打印机还在。
    ///
    /// 这一步的区间末尾纸已经翻回正面，画面与「转换为 A4」一模一样，说明文字
    /// 却在讲背面——用户看了只会更困惑。所以点这一步时停在背面，翻回正面留给
    /// 继续播放。
    static let duplexSettled: TimeInterval = 6.1

    // MARK: 步骤 4 · 对折装订

    static let bindStart: TimeInterval = 7.2
    /// 两张纸叠到同一位置，随后换成由 4 张纸页组成的小册子。
    static let mergeEnd: TimeInterval = 7.7
    static let foldStart: TimeInterval = 7.9
    static let foldEnd: TimeInterval = 8.8
    static let stapleStart: TimeInterval = 8.85
    static let stapleEnd: TimeInterval = 9.2

    /// 装订完成后依次翻 4 张纸页，从封面一路翻到封底。
    static let firstTurnStart: TimeInterval = 9.35
    static let turnStagger: TimeInterval = 1.0
    static let turnDuration: TimeInterval = 0.6

    /// 演示总长：最后一张纸页翻完，露出封底。
    static let length: TimeInterval = 13.2

    static func clamp(_ time: TimeInterval) -> TimeInterval {
        min(max(time, 0), length)
    }

    /// 第 `page` 页（1-based）出现在网格里的起始时间。
    static func pageAppearStart(page: Int) -> TimeInterval {
        firstPageAppearStart + Double(page - 1) * pageAppearStagger
    }

    /// 重排后第 `order` 个出发的页（0-based）开始飞向槽位的时间。
    static func flyStart(order: Int) -> TimeInterval {
        firstFlyStart + Double(order) * flyStagger
    }

    /// 第 `index` 次翻页（0-based）的起止时间。
    static func turnRange(_ index: Int) -> Range<TimeInterval> {
        let start = firstTurnStart + Double(index) * turnStagger
        return start ..< (start + turnDuration)
    }
}

// MARK: - Fold Showcase Phase

/// 演示的四个步骤，与首页卡片上的四步一一对应。
enum BookletFoldPhase: Int, CaseIterable, Identifiable, Sendable {
    /// 原 PDF：8 页散页。
    case source
    /// 转换为 A4：重排到两张 A4 的正面。
    case impose
    /// 双面打印：翻到背面再翻回来。
    case duplex
    /// 对折装订：折叠、装订，然后从第 1 页翻到第 8 页。
    case bind

    var id: Int { rawValue }

    var stepNumber: Int { rawValue + 1 }

    var range: Range<TimeInterval> {
        switch self {
        case .source: return 0 ..< BookletFoldTimeline.imposeStart
        case .impose: return BookletFoldTimeline.imposeStart ..< BookletFoldTimeline.duplexStart
        case .duplex: return BookletFoldTimeline.duplexStart ..< BookletFoldTimeline.bindStart
        case .bind: return BookletFoldTimeline.bindStart ..< BookletFoldTimeline.length
        }
    }

    var start: TimeInterval { range.lowerBound }

    var end: TimeInterval { range.upperBound }

    /// 这一步的落定画面：点这一步时动画停在哪里。
    ///
    /// 默认停在区间右端之内，标签与说明仍属于这一步；「双面打印」例外，见
    /// ``BookletFoldTimeline/duplexSettled``。
    var settledTime: TimeInterval {
        switch self {
        case .duplex: return BookletFoldTimeline.duplexSettled
        case .source, .impose, .bind: return max(start, end - 0.001)
        }
    }

    static func at(_ time: TimeInterval) -> BookletFoldPhase {
        let clamped = BookletFoldTimeline.clamp(time)
        return allCases.last { clamped >= $0.start } ?? .source
    }

    /// 与首页卡片共用同一组标题，动效与静态示意图因此对得上。
    var titleKey: String {
        switch self {
        case .source: return "PDF"
        case .impose: return "To A4"
        case .duplex: return "Duplex"
        case .bind: return "Fold"
        }
    }

    var captionKey: String {
        switch self {
        case .source:
            return "The original PDF has 8 pages, in order from page 1 to page 8."
        case .impose:
            return "Reorder the 8 pages onto 2 A4 sheets: sheet 1 front has pages 8 and 1, sheet 2 front has pages 6 and 3."
        case .duplex:
            return "Print the backs too: sheet 1 back has pages 2 and 7, sheet 2 back has pages 4 and 5."
        case .bind:
            return "Stack the two sheets, fold and staple. Flip through it: pages 1 to 8 read in order."
        }
    }
}
