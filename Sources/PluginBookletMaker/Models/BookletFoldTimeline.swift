import Foundation

// MARK: - Fold Showcase Timeline

/// 折叠演示的时间轴。
///
/// 步骤标签与画面共用这一份常量。标签与画面各算各的时间，正是用户反馈
/// 「看不明白」的直接原因——画面已经在翻开封面，标签还停在「装订」，
/// 而整段演示里最关键的一拍（2/7 跨页）根本没有对应步骤。
enum BookletFoldTimeline {

    /// 空白 A4 上依次印出页 8 与页 1。
    static let printEnd: TimeInterval = 1.2
    /// 右半幅绕中线翻到左半幅上。
    static let foldStart: TimeInterval = 1.2
    static let foldEnd: TimeInterval = 2.4
    /// 折好的纸张收成一本小册子。
    static let morphStart: TimeInterval = 2.9
    static let morphEnd: TimeInterval = 3.22
    /// 两颗订书钉咬进书脊。
    static let stapleStart: TimeInterval = 3.5
    static let stapleEnd: TimeInterval = 4.05
    /// 封面绕书脊翻开，露出 2/7 跨页。
    static let openStart: TimeInterval = 4.4
    static let openEnd: TimeInterval = 5.9
    /// 翻开落定，页 2 的角标补上。
    static let settleEnd: TimeInterval = 6.2

    /// 演示总长。播完停在跨页上不再循环：循环会在用户读完之前把画面
    /// 重置回起点，而跨页正是唯一能说明「为什么要重排页序」的一帧。
    static var length: TimeInterval { settleEnd }

    /// 把任意时间夹到演示区间内。
    static func clamp(_ time: TimeInterval) -> TimeInterval {
        min(max(time, 0), length)
    }
}

// MARK: - Fold Showcase Phase

/// 折叠演示的四个步骤，与画面时间轴一一对应。
enum BookletFoldPhase: Int, CaseIterable, Identifiable, Sendable {
    case print
    case fold
    case staple
    case open

    var id: Int { rawValue }

    /// 1-based 步骤序号，界面上显示在步骤标签里。
    var stepNumber: Int { rawValue + 1 }

    /// 本步骤占用的时间段；首尾相接，不留空隙。
    var range: Range<TimeInterval> {
        switch self {
        case .print:
            return 0 ..< BookletFoldTimeline.foldStart
        case .fold:
            return BookletFoldTimeline.foldStart ..< BookletFoldTimeline.stapleStart
        case .staple:
            return BookletFoldTimeline.stapleStart ..< BookletFoldTimeline.openStart
        case .open:
            return BookletFoldTimeline.openStart ..< BookletFoldTimeline.length
        }
    }

    var start: TimeInterval { range.lowerBound }

    /// 本步骤的落定画面：点一下步骤就停在这里。
    var end: TimeInterval { range.upperBound }

    /// 点步骤时停在这里：比区间右端早一帧。
    ///
    /// 区间是左闭右开的，若正好停在右端，高亮会跳到下一步——用户点了
    /// 「对折」，看到的却是「装订」被选中。
    var settledTime: TimeInterval { max(start, end - 0.001) }

    /// 任意时间落在哪个步骤。区间左闭右开，恰好落在步骤末尾时归下一步。
    static func at(_ time: TimeInterval) -> BookletFoldPhase {
        let clamped = BookletFoldTimeline.clamp(time)
        return allCases.last { clamped >= $0.start } ?? .print
    }

    var titleKey: String {
        switch self {
        case .print: return "Print"
        case .fold: return "Fold in half"
        case .staple: return "Staple"
        case .open: return "Open"
        }
    }

    /// 步骤说明：直接说出画面上正在发生什么，以及页码为什么这样排。
    var captionKey: String {
        switch self {
        case .print:
            return "Print both sides. Page 8 and page 1 share the front of one sheet."
        case .fold:
            return "Fold the sheet in half along the center line."
        case .staple:
            return "Staple the folded edge. It becomes the spine."
        case .open:
            return "Open the cover: pages 2 and 7 now sit side by side."
        }
    }
}
