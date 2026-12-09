import XCTest
@testable import PluginBookletMaker

/// 使用帮助的场景表必须自洽：分组不重不漏、每个场景都是三步加一条提示。
final class BookletImportHelpTests: XCTestCase {

    func testEveryTopicAppearsInExactlyOneSection() {
        let listed = BookletImportHelp.Section.allCases.flatMap(\.topics)
        XCTAssertEqual(
            Set(listed.map(\.id)),
            Set(BookletImportHelp.Topic.allCases.map(\.id)),
            "分组里的场景必须恰好覆盖全部场景"
        )
        XCTAssertEqual(listed.count, BookletImportHelp.Topic.allCases.count, "场景不能重复出现")
    }

    func testEverySectionHasTopics() {
        for section in BookletImportHelp.Section.allCases {
            XCTAssertFalse(section.topics.isEmpty, "\(section.id) 分组为空")
            XCTAssertFalse(section.title.isEmpty)
        }
    }

    func testEveryTopicHasThreeStepsAndATip() {
        for topic in BookletImportHelp.Topic.allCases {
            XCTAssertEqual(topic.steps.count, 3, "\(topic.id) 的步骤数应为 3")
            XCTAssertTrue(topic.steps.allSatisfy { !$0.isEmpty }, "\(topic.id) 有空步骤")
            XCTAssertFalse(topic.tip.isEmpty, "\(topic.id) 缺少提示")
            XCTAssertFalse(topic.title.isEmpty, "\(topic.id) 缺少标题")
            XCTAssertFalse(topic.systemImage.isEmpty, "\(topic.id) 缺少图标")
        }
    }

    /// 排障页不放「打开 PDF」，其余场景都提供。
    func testOnlyTroubleshootingTopicsHideTheImporter() {
        for topic in BookletImportHelp.Topic.allCases {
            let isTroubleshooting = BookletImportHelp.Section.troubleshooting.topics.contains(topic)
            XCTAssertEqual(topic.offersOpenPDF, !isTroubleshooting, "\(topic.id) 的按钮配置与分组不符")
        }
    }
}
