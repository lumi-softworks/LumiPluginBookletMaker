#if os(iOS)
import CoreGraphics
import Foundation
import XCTest
@testable import PluginBookletMaker

/// 外部传入文档（分享表单 / 打开方式）的移动端行为。
@MainActor
final class BookletMakerMobileFeatureIncomingTests: XCTestCase {

    func testIncomingDocumentImportsAndAsksForATool() async throws {
        let url = try makeSourcePDF(pageCount: 4)
        defer { try? FileManager.default.removeItem(at: url) }
        let feature = BookletMakerMobileFeature()
        defer { feature.closeDocument() }

        await feature.handleIncomingDocument(url)

        XCTAssertFalse(feature.isDemo)
        XCTAssertEqual(feature.pageCount, 4)
        XCTAssertEqual(feature.workspace.phase, .ready)
        XCTAssertTrue(feature.isChoosingToolForIncomingDocument)
    }

    func testChoosingAToolForTheIncomingDocumentSwitchesTheWorkspace() async throws {
        let url = try makeSourcePDF(pageCount: 4)
        defer { try? FileManager.default.removeItem(at: url) }
        let feature = BookletMakerMobileFeature()
        defer { feature.closeDocument() }

        await feature.handleIncomingDocument(url)
        feature.chooseToolForIncomingDocument(.split)

        XCTAssertEqual(feature.selectedTool, .split)
        XCTAssertFalse(feature.isChoosingToolForIncomingDocument)
    }

    func testIncomingDocumentReplacesTheRunningSession() async throws {
        let first = try makeSourcePDF(pageCount: 2, name: "first")
        let second = try makeSourcePDF(pageCount: 5, name: "second")
        defer {
            try? FileManager.default.removeItem(at: first)
            try? FileManager.default.removeItem(at: second)
        }
        let feature = BookletMakerMobileFeature()
        defer { feature.closeDocument() }

        await feature.handleIncomingDocument(first)
        feature.chooseToolForIncomingDocument(.split)
        await feature.handleIncomingDocument(second)

        XCTAssertEqual(feature.pageCount, 5)
        // 上一次会话选中的工具不能带进新的外部文档。
        XCTAssertEqual(feature.selectedTool, .booklet)
        XCTAssertTrue(feature.isChoosingToolForIncomingDocument)
    }

    func testUnreadableIncomingDocumentDoesNotAskForATool() async {
        let feature = BookletMakerMobileFeature()
        defer { feature.closeDocument() }
        let missingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("missing-\(UUID().uuidString).pdf")

        await feature.handleIncomingDocument(missingURL)

        XCTAssertNotNil(feature.sessionErrorMessage)
        XCTAssertFalse(feature.isChoosingToolForIncomingDocument)
    }

    // MARK: - Helpers

    private func makeSourcePDF(pageCount: Int, name: String = "source") throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(name)-\(UUID().uuidString).pdf")
        let data = NSMutableData()
        var mediaBox = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw NSError(domain: "BookletMakerMobileFeatureIncomingTests", code: 1)
        }
        for _ in 0..<pageCount {
            context.beginPDFPage(nil)
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(mediaBox)
            context.endPDFPage()
        }
        context.closePDF()
        try (data as Data).write(to: url, options: .atomic)
        return url
    }
}
#endif
