import Foundation

/// A workspace tool that operates on the shared current PDF document.
enum PDFTool: String, CaseIterable, Identifiable {
    case booklet
    case split
    case merge

    var id: String { rawValue }

    /// UI display order for the rail's tool picker.
    ///
    /// "Split PDF" is listed before "Make Booklet" so the split
    /// entry sits above the booklet entry in the rail.
    static let displayOrder: [PDFTool] = [.merge, .split, .booklet]

    var title: String {
        switch self {
        case .booklet:
            // 沿用「Make Booklet」工具名：其译文（中文「制作小册子」）描述的是
            // 工具动作；「Booklet Maker」在产品目录里是品牌名，全语言不做本地化。
            BookletLocalization.string("Make Booklet")
        case .split:
            BookletLocalization.string("Split PDF")
        case .merge:
            BookletLocalization.string("Merge PDF")
        }
    }

    var subtitle: String {
        switch self {
        case .booklet:
            BookletLocalization.string("Duplex imposition and binding")
        case .split:
            BookletLocalization.string("Split after specified pages")
        case .merge:
            BookletLocalization.string("Combine files in your chosen order")
        }
    }

    var systemImage: String {
        switch self {
        case .booklet: "book.closed"
        case .split: "scissors"
        case .merge: "arrow.triangle.merge"
        }
    }
}
