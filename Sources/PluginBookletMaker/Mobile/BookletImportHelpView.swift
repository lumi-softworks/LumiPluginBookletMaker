#if os(iOS)
import SwiftUI

/// 首页「使用帮助」：按场景列出把 PDF 导入 App 的做法。
///
/// 列表只回答「有哪些场景」，步骤留在详情页，避免一屏塞进说明书。
struct BookletImportHelpView: View {
    let onOpenPDF: () -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(BookletImportHelp.Section.allCases) { section in
                    Section(section.title) {
                        ForEach(section.topics) { topic in
                            NavigationLink {
                                BookletImportHelpDetailView(
                                    topic: topic,
                                    onOpenPDF: onOpenPDF,
                                    onClose: onClose
                                )
                            } label: {
                                Label(topic.title, systemImage: topic.systemImage)
                            }
                            .accessibilityIdentifier("importHelp.\(topic.id)")
                        }
                    }
                }
            }
            .navigationTitle(BookletLocalization.string("Import Help"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(BookletLocalization.string("Close"), action: onClose)
                        .accessibilityIdentifier("importHelp.close")
                }
            }
        }
        .tint(BookletMobileStyle.accent)
    }
}

/// 单个场景的详情：最多三步 + 一条提示。
struct BookletImportHelpDetailView: View {
    let topic: BookletImportHelp.Topic
    let onOpenPDF: () -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(topic.title)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)

                stepsCard
                tipCard
            }
            .padding(16)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(BookletMobileStyle.canvas)
        .navigationTitle(BookletLocalization.string("Import Help"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { actionBar }
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(BookletMobileStyle.accent)
                        .frame(width: 23, height: 23)
                        .background(BookletMobileStyle.softAccent, in: Circle())
                    Text(step)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BookletMobileStyle.card, in: RoundedRectangle(cornerRadius: 14))
    }

    private var tipCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lightbulb")
                .foregroundStyle(BookletMobileStyle.accent)
            Text(topic.tip)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BookletMobileStyle.softAccent, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var actionBar: some View {
        HStack(spacing: 10) {
            if topic.offersOpenPDF {
                Button(action: onOpenPDF) {
                    Label(BookletLocalization.string("Open PDF"), systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("importHelp.openPDF")

                Button(BookletLocalization.string("Done"), action: onClose)
                    .buttonStyle(.bordered)
            } else {
                Button(BookletLocalization.string("Got It"), action: onClose)
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}
#endif
