import Foundation

/// 首页「使用帮助」里的导入场景。
///
/// 每个场景的文案都以字面量形式传给 `BookletLocalization.string`：
/// `BookletLocalizationCatalogTests` 靠扫描这种调用收集被引用的 key，
/// 用常量间接传 key 会让漏翻译静默通过。
///
/// 第三方 App 的菜单名（微信的「用其他应用打开」、网盘的「分享」）会随版本
/// 变化，落地前需在真机上核对；写不准的场景用「或」同时给出两种说法。
enum BookletImportHelp {
    enum Section: String, CaseIterable, Identifiable {
        case otherApps
        case otherWays
        case troubleshooting

        var id: String { rawValue }

        var title: String {
            switch self {
            case .otherApps: BookletLocalization.string("Import from other apps")
            case .otherWays: BookletLocalization.string("Other ways to import")
            case .troubleshooting: BookletLocalization.string("Troubleshooting")
            }
        }

        var topics: [Topic] {
            switch self {
            case .otherApps:
                [.weChat, .qq, .workApps, .baiduNetdisk, .otherCloudDrives, .mail, .browser, .files]
            case .otherWays:
                [.airDrop, .openInsideApp, .iPadDock]
            case .troubleshooting:
                [.missingFromShareSheet, .cannotOpenPDF]
            }
        }
    }

    enum Topic: String, CaseIterable, Identifiable {
        case weChat
        case qq
        case workApps
        case baiduNetdisk
        case otherCloudDrives
        case mail
        case browser
        case files
        case airDrop
        case openInsideApp
        case iPadDock
        case missingFromShareSheet
        case cannotOpenPDF

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .weChat, .qq: "message"
            case .workApps: "briefcase"
            case .baiduNetdisk, .otherCloudDrives: "icloud"
            case .mail: "envelope"
            case .browser: "safari"
            case .files: "folder"
            case .airDrop: "antenna.radiowaves.left.and.right"
            case .openInsideApp: "doc.badge.plus"
            case .iPadDock: "ipad"
            case .missingFromShareSheet: "questionmark.circle"
            case .cannotOpenPDF: "exclamationmark.triangle"
            }
        }

        /// 排障页只给「知道了」，其余场景都能直接拉起系统文件选择器。
        var offersOpenPDF: Bool {
            switch self {
            case .missingFromShareSheet, .cannotOpenPDF: false
            default: true
            }
        }

        var title: String {
            switch self {
            case .weChat: BookletLocalization.string("Import a PDF from WeChat")
            case .qq: BookletLocalization.string("Import a PDF from QQ")
            case .workApps: BookletLocalization.string("Import from DingTalk, Feishu and other work apps")
            case .baiduNetdisk: BookletLocalization.string("Import a PDF from Baidu Netdisk")
            case .otherCloudDrives: BookletLocalization.string("Import from other cloud drives")
            case .mail: BookletLocalization.string("Import a PDF from Mail")
            case .browser: BookletLocalization.string("Import a PDF downloaded in a browser")
            case .files: BookletLocalization.string("Import a PDF from the Files app")
            case .airDrop: BookletLocalization.string("Import with AirDrop")
            case .openInsideApp: BookletLocalization.string("Open a PDF inside BookletMaker")
            case .iPadDock: BookletLocalization.string("iPad: drag a PDF onto the Dock icon")
            case .missingFromShareSheet:
                BookletLocalization.string("“BookletMaker” is missing from the share sheet")
            case .cannotOpenPDF: BookletLocalization.string("BookletMaker cannot open this PDF")
            }
        }

        var steps: [String] {
            switch self {
            case .weChat:
                [
                    BookletLocalization.string("Open the PDF in WeChat, then tap “…” in the top right."),
                    BookletLocalization.string("Choose “Open in Another App” or “Share”."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .qq:
                [
                    BookletLocalization.string("Open the PDF in QQ, then tap “…” in the top right."),
                    BookletLocalization.string("Choose “Open in Another App” or “Share”."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .workApps:
                [
                    BookletLocalization.string("Open the PDF in the app, then tap “…” or the share button."),
                    BookletLocalization.string("Choose “Open in Another App” or “Share”."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .baiduNetdisk:
                [
                    BookletLocalization.string("Download the PDF in Baidu Netdisk, then open it."),
                    BookletLocalization.string(
                        "Tap “…” in the top right, then choose “Share” or “Open in Another App”."
                    ),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .otherCloudDrives:
                [
                    BookletLocalization.string("Open the Files app and go to your cloud drive."),
                    BookletLocalization.string("Press and hold the PDF, then tap “Share”."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .mail:
                [
                    BookletLocalization.string("Open the email and tap the PDF attachment."),
                    BookletLocalization.string("Tap the share button in the top right."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .browser:
                [
                    BookletLocalization.string("Download the PDF in Safari or another browser."),
                    BookletLocalization.string("Open the downloaded file from the browser's download list."),
                    BookletLocalization.string("Tap the share button and pick “BookletMaker”."),
                ]
            case .files:
                [
                    BookletLocalization.string("Open the Files app and find the PDF."),
                    BookletLocalization.string("Press and hold the PDF, then tap “Share”."),
                    BookletLocalization.string("Pick “BookletMaker” in the share sheet."),
                ]
            case .airDrop:
                [
                    BookletLocalization.string("Send the PDF to this device with AirDrop."),
                    BookletLocalization.string("If iOS asks which app to use, pick “BookletMaker”."),
                    BookletLocalization.string(
                        "Otherwise open the file from the Files app and share it to “BookletMaker”."
                    ),
                ]
            case .openInsideApp:
                [
                    BookletLocalization.string("Pick a tool on the home screen, then tap “Open PDF”."),
                    BookletLocalization.string("Choose the PDF in the system file picker."),
                    BookletLocalization.string("The workspace opens with your document ready."),
                ]
            case .iPadDock:
                [
                    BookletLocalization.string("Open the Files app next to BookletMaker."),
                    BookletLocalization.string("Drag the PDF onto the BookletMaker icon in the Dock."),
                    BookletLocalization.string("BookletMaker opens the file and asks what to do with it."),
                ]
            case .missingFromShareSheet:
                [
                    BookletLocalization.string("Scroll to the bottom of the share sheet and tap “More”."),
                    BookletLocalization.string("Tap “Edit” in the top right."),
                    BookletLocalization.string("Add “BookletMaker” to your favourites, then tap “Done”."),
                ]
            case .cannotOpenPDF:
                [
                    BookletLocalization.string("Check that the file is a PDF and opens in another app."),
                    BookletLocalization.string("If it is still in a cloud drive, download it first."),
                    BookletLocalization.string("If it is password protected, unlock it and share it again."),
                ]
            }
        }

        var tip: String {
            switch self {
            case .weChat:
                BookletLocalization.string(
                    "WeChat's built-in viewer cannot edit files, so open the PDF in another app first. BookletMaker then asks whether to split it or make a booklet."
                )
            case .qq:
                BookletLocalization.string(
                    "If QQ only offers a link, save the file first and open it from the Files app."
                )
            case .workApps:
                BookletLocalization.string(
                    "Files opened inside a work app are often read-only. Use “Open in Another App” so BookletMaker gets its own copy."
                )
            case .baiduNetdisk:
                BookletLocalization.string(
                    "If the menu only offers “Share link”, the file is still in the cloud. Download it first, then open it from the Files app."
                )
            case .otherCloudDrives:
                BookletLocalization.string(
                    "This works for iCloud Drive, OneDrive, Google Drive, Aliyun Drive and any drive that appears in the Files app."
                )
            case .mail:
                BookletLocalization.string(
                    "Share the attachment itself. A link to the email cannot be imported."
                )
            case .browser:
                BookletLocalization.string(
                    "If the browser opens its own viewer, use that viewer's share button."
                )
            case .files:
                BookletLocalization.string(
                    "You can also tap “Open PDF” inside BookletMaker and choose the file from the system picker."
                )
            case .airDrop:
                BookletLocalization.string(
                    "AirDrop keeps the original file name, so the imported document looks the same as on the other device."
                )
            case .openInsideApp:
                BookletLocalization.string(
                    "This is the quickest way when the file is already on this device or in iCloud Drive."
                )
            case .iPadDock:
                BookletLocalization.string(
                    "Any app that can show PDFs in the Files app can be dragged from."
                )
            case .missingFromShareSheet:
                BookletLocalization.string(
                    "Once added, BookletMaker stays on the first row of the share sheet."
                )
            case .cannotOpenPDF:
                BookletLocalization.string(
                    "Encrypted or damaged PDFs cannot be imported. Unlock or re-export the file, then share it again."
                )
            }
        }
    }
}
