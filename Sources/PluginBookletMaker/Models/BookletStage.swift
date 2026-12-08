import Foundation

// MARK: - Booklet Stage

/// Booklet 工具的纵向流程阶段。
///
/// 顺序固定：版式 → 拼版预览 → 纸张选择 → 裁切线 → 装订效果 → 总览 → 导出。
/// 版式决定后面每一步的拼版结果，因此单独成一步并配效果图，不埋在参数面板里。
enum BookletStage: String, CaseIterable, Identifiable, Sendable {
    case layout
    case printLayout
    case paperSelection
    case cuttingMarks
    case bindingEffect
    case review
    case export

    var id: String { rawValue }

    var title: String {
        switch self {
        case .layout: BookletLocalization.string("Layout")
        case .printLayout: BookletLocalization.string("Print Layout")
        case .paperSelection: BookletLocalization.string("Options")
        case .cuttingMarks: BookletLocalization.string("Cut Marks")
        case .bindingEffect: BookletLocalization.string("Binding")
        case .review: BookletLocalization.string("Review")
        case .export: BookletLocalization.string("Export")
        }
    }

    var systemImage: String {
        switch self {
        case .layout: "rectangle.split.2x1"
        case .printLayout: "doc.on.doc"
        case .paperSelection: "rectangle.portrait.on.rectangle.portrait"
        case .cuttingMarks: "scissors"
        case .bindingEffect: "book.closed"
        case .review: "checkmark.circle"
        case .export: "square.and.arrow.up"
        }
    }

    /// 阶段序号（1-based），用于可访问性排序与步骤指示。
    var stepNumber: Int {
        switch self {
        case .layout: 1
        case .printLayout: 2
        case .paperSelection: 3
        case .cuttingMarks: 4
        case .bindingEffect: 5
        case .review: 6
        case .export: 7
        }
    }

    func isAfter(_ other: BookletStage) -> Bool {
        stepNumber > other.stepNumber
    }
}
